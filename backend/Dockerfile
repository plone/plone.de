# syntax=docker/dockerfile:1
# Keep in sync with version.txt; CI and `make build-image` pass it as build arg.
# The plone/server-* images for Plone 6.0.x ship Python 3.11.
ARG PLONE_VERSION=6.0.17.1
FROM plone/server-builder:${PLONE_VERSION} AS builder
ARG PLONE_VERSION

WORKDIR /app

# Add local code
COPY . .

# Install local requirements and pre-compile mo files
RUN <<EOT
    set -e
    sed "s/PLONE_VERSION/${PLONE_VERSION}/g" constraints-template.txt > constraints.txt
    bin/pip install -c constraints.txt mxdev
    mv requirements-docker.txt requirements.txt
    bin/mxdev -c mx.ini
    bin/pip install -r requirements-mxdev.txt
    bin/python /compile_mo.py
    rm -Rf src/
EOT

FROM plone/server-prod-config:${PLONE_VERSION}

LABEL maintainer="kitconcept GmbH <info@kitconcept.com>" \
      org.label-schema.name="kitconcept.com-backend" \
      org.label-schema.description="kitconcept website backend image." \
      org.label-schema.vendor="kitconcept GmbH"

# Copy /app from builder
COPY --from=builder /app /app

RUN <<EOT
    set -e
    ln -s /data /app/var
EOT
