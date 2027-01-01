# Upgrade plone.de to Plone 6.2 and Volto 19

This guide shows you how to upgrade the deployed site to release 1.0.18.
The release moves the backend from Plone 6.0 to 6.2 and the frontend from Volto 18 to Volto 19.
The steps work for later releases, too.

## What happens automatically

Each deploy ends with the step **Upgrade the database**.
It runs [`devops/upgrade-site.sh`](devops/upgrade-site.sh) with the command `upgrade`:

1. It checks whether upgrades are pending.
   If nothing is pending, it stops here and the site stays online.
2. It stops the backend.
3. It backs up the database, including all files and images.
4. It upgrades Plone and all add-ons in one transaction.
5. It starts the backend again.

If a step fails, the database stays as it was and the backend starts again.

Visitors see errors while the backend is down.
In a rehearsal with 100 content items, this took about 50 seconds.
A larger database takes longer.

You do not need to click through the upgrade steps in Plone.

## Before you start

You need:

- permission to run GitHub Actions and to push tags in this repository
- a user with the role Manager that can log in without GitHub
- free disk space on the Swarm node for one backup, about as much as the database uses

Ask the editors to stop editing until the upgrade is done.

## Rehearse on testing.plone.de

Merge the pull request into `main`.
The workflows **Backend testing.plone.de CI and Deploy** and **Frontend testing.plone.de CI and deploy** deploy to https://testing.plone.de.
The backend workflow also upgrades the database.

Then repeat the upgrade with a copy of the live database.
Every run uses the workflow [**Upgrade the database of a site**](https://github.com/plone/plone.de/actions/workflows/upgrade-site.yml), started from `main`:

1. Run it with the site `plone.de` and the command `backup`.
   The live site stays online.
2. Open the log and copy the address of the backup.
   It looks like `plone-de_backups/NODE/20270101-120000.dump`.
3. Run it with the site `testing.plone.de`, the command `restore`, and this address.
4. Run it with the site `testing.plone.de` and the command `upgrade`.
5. [Check the site](#check-the-site).

> [!WARNING]
> The restore replaces everything on testing.plone.de, including users and settings.
> The copy also contains the mail server and the GitHub login of the live site.
> The contact form on testing.plone.de then sends real mail.

## Upgrade plone.de

1. Release the version as usual and push the tag.
   The workflow **Release and deploy tag to live website plone.de** builds the images, deploys them, and upgrades the database.
2. Open the log of the step **Upgrade the database**.
   It ends with `==> Done`.
3. Copy the address of the backup from this log.
   You need it to roll back.
4. [Check the site](#check-the-site).

If the upgrade step fails, the site runs the new release with the old database.
Fix the cause and run the workflow **Upgrade the database of a site** with the command `upgrade`.
You can also deploy the previous release again.
This does not need a restore, because the database has not changed.

## Check the site

- [ ] The front page shows the header, the navigation with its menus, and the footer.
- [ ] You can log in with GitHub.
- [ ] You can log in with a user name and password at `/fallback_login`.
- [ ] You can edit and save a page.
- [ ] The pages with logos show all logos, for example `/services/plone-agenturen`.
- [ ] The contact form sends a mail.
- [ ] The cookie banner appears in a private window, and the page works after you answer it.

Header, footer, and navigation are now settings of the site.
Edit the front page and select the tab **Website** to change them.

## Roll back

Start both workflows from `main`:

1. Run the workflow **Redeploy a released version to live plone.de** with the previous version, for example `1.0.17`.
2. Run the workflow **Upgrade the database of a site** with the site `plone.de`, the command `restore`, and the address of the backup.

> [!WARNING]
> The restore removes all changes that were made after the backup.

Do both steps.
Plone 6.0 does not support an upgraded database.
Volto 18 shows an error on pages with logos that were saved with Volto 19.

## Run the script without GitHub

You can run the same script on a Swarm manager or through SSH:

```shell
export DOCKER_HOST=ssh://USER@HOST
devops/upgrade-site.sh plone-de check
devops/upgrade-site.sh plone-de backup
devops/upgrade-site.sh plone-de upgrade
devops/upgrade-site.sh plone-de restore plone-de_backups/NODE/20270101-120000.dump
```

The stack is `plone-de` for the live site and `testing-plone-de` for the testing site.
The comment at the top of the script lists all settings.

## Delete old backups

The backups stay in the Docker volume `plone-de_backups` or `testing-plone-de_backups` until you delete them.
They contain personal data such as user accounts.
Log in to the node that is part of the address, then list and delete them:

```shell
docker run --rm --volume plone-de_backups:/backups alpine ls -lh /backups
docker run --rm --volume plone-de_backups:/backups alpine rm /backups/20270101-120000.dump
```

## Upgrade a local database

Stop the backend, then run the upgrade in the directory `backend`:

```shell
bin/zconsole run instance/etc/zope.conf scripts/upgrade_site.py --check
bin/zconsole run instance/etc/zope.conf scripts/upgrade_site.py
```
