#!/usr/bin/env bash
# shellcheck disable=SC2016  # Containers expand the variables in their commands.
# Upgrade the database of a deployed plone.de stack. See UPGRADE.md.
#
# Usage: devops/upgrade-site.sh STACK COMMAND
#
#   check          Show pending upgrades and change nothing
#   backup         Dump the database, including all files and images
#   upgrade        Stop the backend, back up, upgrade, and start it again
#   restore BACKUP Replace the database with a backup, also of another stack
#
# STACK is plone-de or testing-plone-de. Run this on a Swarm manager, or set
# DOCKER_HOST=ssh://user@host to run it from somewhere else.
#
# Each step is a one-off Swarm job. It uses the image, the networks, and the
# database settings of the deployed backend, so there is nothing to configure.
#
# BACKUP is VOLUME/NODE/FILE, as shown after a backup.
#
# Optional settings:
#   BACKUP_NODE    Node that stores the backups, default: the first one that
#                  runs the backend
#   BACKUP_VOLUME  Docker volume for the backups, default: STACK_backups
#   PG_IMAGE       Image with pg_dump and pg_restore, default: the official
#                  image in the version of the database server
#   SKIP_BACKUP=1  Upgrade without a backup, if you have made one yourself
set -euo pipefail

usage() { sed -n '5,10p' "$0" | cut -c3-; exit 2; }
say() { echo "==> $*" >&2; }
die() { echo "ERROR: $*" >&2; exit 1; }

[[ $# -ge 2 ]] || usage
STACK=$1 COMMAND=$2
SERVICE=${STACK}_backend
BACKUP_VOLUME=${BACKUP_VOLUME:-${STACK}_backups}
PENDING=3 # Exit code of scripts/upgrade_site.py --check
JOB='' REPLICAS=''

inspect() { docker service inspect --format "$1" "$SERVICE"; }

inspect '{{.ID}}' >/dev/null || die "There is no service $SERVICE."
IMAGE=$(inspect '{{.Spec.TaskTemplate.ContainerSpec.Image}}')
DSN=$(inspect '{{range .Spec.TaskTemplate.ContainerSpec.Env}}{{println .}}{{end}}' |
  sed -n 's/^RELSTORAGE_DSN=//p')
[[ -n $DSN ]] || die "$SERVICE has no RELSTORAGE_DSN."
# Logs of GitHub Actions are public, never show the password there.
[[ -z ${GITHUB_ACTIONS:-} ]] || echo "::add-mask::$(sed -n "s/.*password='\([^']*\)'.*/\1/p" <<<"$DSN")"

PLACEMENT=()
while read -r network; do
  [[ -z $network ]] || PLACEMENT+=(--network "$network")
done < <(inspect '{{range .Spec.TaskTemplate.Networks}}{{println .Target}}{{end}}')
while read -r constraint; do
  [[ -z $constraint ]] || PLACEMENT+=(--constraint "$constraint")
done < <(inspect '{{with .Spec.TaskTemplate.Placement}}{{range .Constraints}}{{println .}}{{end}}{{end}}')

# Clean up on exit, also after an error or Ctrl+C: stop a job that still runs,
# and start the backend again if it was stopped.
cleanup() {
  trap - EXIT
  [[ -z $JOB ]] || docker service rm "$JOB" >/dev/null || true
  [[ -z $REPLICAS ]] || start_backend
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# Run a one-off job, print its output, and return its exit code. All jobs of a
# stack have the same name, so that two upgrades cannot run at the same time.
# Usage: job [docker service create options] IMAGE [arguments]
job() {
  local state='' last='' task code=0
  JOB=${STACK}_upgrade-site
  docker service create --quiet --detach --name "$JOB" --mode replicated-job \
    --restart-condition none --with-registry-auth "${PLACEMENT[@]}" \
    "$@" >/dev/null || { JOB=''; return 1; }
  until [[ $state =~ ^(Complete|Failed|Rejected|Orphaned|Shutdown) ]]; do
    sleep 2
    state=$(docker service ps --no-trunc --format '{{.CurrentState}} {{.Error}}' "$JOB" | head -1)
    # Show when a job waits, for example because no node matches.
    [[ $state != Pending* || $last == Pending* ]] || say "Waiting: $state"
    last=$state
  done
  docker service logs --raw "$JOB" || true
  if [[ $state != Complete* ]]; then
    task=$(docker service ps --quiet "$JOB" | head -1)
    code=$(docker inspect --format '{{.Status.ContainerStatus.ExitCode}}' "$task") || code=1
    [[ $code =~ ^[1-9][0-9]*$ ]] || code=1
    [[ $code == "$PENDING" ]] || say "$state"
  fi
  docker service rm "$JOB" >/dev/null
  JOB=''
  return "$code"
}

# The health check of the image waits for Plone to answer requests. Without
# --no-healthcheck, Swarm would kill an upgrade that takes longer.
site_job() {
  job --no-healthcheck --env "RELSTORAGE_DSN=$DSN" \
    "$IMAGE" run scripts/upgrade_site.py "$@"
}

# Returns whether an upgrade is pending.
pending() {
  local code=0
  say "Checking $STACK with $IMAGE"
  site_job --check || code=$?
  [[ $code == 0 || $code == "$PENDING" ]] || die "The check failed, nothing was changed."
  [[ $code == "$PENDING" ]]
}

backup_node() {
  [[ -n ${BACKUP_NODE:-} ]] || BACKUP_NODE=$(
    docker service ps --filter desired-state=running --format '{{.Node}}' "$SERVICE" | sort | head -1)
  [[ -n $BACKUP_NODE ]] || die "No node runs $SERVICE, set BACKUP_NODE."
}

# Usage: pg_job FILE COMMANDS
pg_job() {
  job --env "DSN=$DSN" --env "FILE=/backups/$1" \
    --constraint "node.hostname==$BACKUP_NODE" \
    --mount "type=volume,source=$BACKUP_VOLUME,target=/backups" \
    "$PG_IMAGE" sh -euc "$2"
}

# pg_dump and pg_restore must have the version of the server.
prepare_backup() {
  local version
  backup_node
  [[ -z ${PG_IMAGE:-} ]] || return 0
  PG_IMAGE=postgres:17-alpine
  version=$(pg_job '' 'psql --tuples-only --no-align --command "SHOW server_version_num" "$DSN"') ||
    die "Cannot connect to the database: $version"
  PG_IMAGE=postgres:$((version / 10000))-alpine
}

backup() {
  local file
  file=$(date -u +%Y%m%d-%H%M%S).dump
  say "Backing up the database"
  # pg_restore reads the whole dump, to make sure that it is complete.
  pg_job "$file" 'pg_dump --format=custom --file="$FILE" "$DSN"
    pg_restore --file=/dev/null "$FILE"; ls -lh "$FILE"' || die "The backup failed."
  say "To go back to this state: $0 $STACK restore $BACKUP_VOLUME/$BACKUP_NODE/$file"
}

stop_backend() {
  local replicas
  replicas=$(inspect '{{.Spec.Mode.Replicated.Replicas}}')
  [[ $replicas -gt 0 ]] || die "$SERVICE is scaled to 0. Is another upgrade running?"
  REPLICAS=$replicas
  say "Stopping the backend, the site is down from now on"
  docker service scale --detach "$SERVICE=0" >/dev/null
  # Wait until every container has ended, so that nobody can write.
  while docker service ps --format '{{.CurrentState}}' "$SERVICE" |
    grep -qE '^(New|Pending|Assigned|Accepted|Preparing|Ready|Starting|Running)'; do sleep 2; done
}

start_backend() {
  say "Starting the backend with $REPLICAS replicas"
  docker service scale "$SERVICE=$REPLICAS" >/dev/null
  REPLICAS=''
}

case $COMMAND in
  check)
    if pending; then say "An upgrade is pending"; fi
    ;;
  backup)
    prepare_backup
    backup
    ;;
  upgrade)
    pending || exit 0
    [[ ${SKIP_BACKUP:-} == 1 ]] || prepare_backup
    stop_backend
    [[ ${SKIP_BACKUP:-} == 1 ]] || backup
    say "Upgrading"
    site_job || die "The upgrade failed, the database was not changed."
    start_backend
    say "Done"
    ;;
  restore)
    [[ ${3:-} =~ ^([^/]+)/([^/]+)/([^/]+)$ ]] || usage
    BACKUP_VOLUME=${BASH_REMATCH[1]} BACKUP_NODE=${BASH_REMATCH[2]} FILE=${BASH_REMATCH[3]}
    prepare_backup
    pg_job "$FILE" 'pg_restore --file=/dev/null "$FILE"' || die "There is no complete backup $3."
    stop_backend
    say "Restoring $3"
    pg_job "$FILE" 'pg_restore --clean --if-exists --no-owner --exit-on-error --dbname="$DSN" "$FILE"' ||
      die "The restore failed, the database is incomplete. Run the restore again."
    start_backend
    say "Done"
    ;;
  *) usage ;;
esac
