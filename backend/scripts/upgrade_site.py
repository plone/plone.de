"""Upgrade a Plone site and its add-ons to the installed versions.

Usage:

    bin/zconsole run etc/zope.conf scripts/upgrade_site.py [--check]

Everything runs in a single transaction. If any step fails, the database stays
as it was. It is safe to run the script again, it only runs pending steps.

--check  Show what is pending and change nothing.
         Exits with 3 if an upgrade is pending.

Set SITE_ID if the site is not called "Plone".
"""

from AccessControl.SecurityManagement import newSecurityManager
from AccessControl.SpecialUsers import system
from Testing.makerequest import makerequest
from zope.component.hooks import setSite

import logging
import os
import sys
import transaction


logger = logging.getLogger("upgrade_site")

PENDING = 3
POLICY_PROFILE = "plonede:default"


def addon_upgrades(setup):
    """Return installed profiles with pending steps, the policy package last."""
    installed = [
        info["id"]
        for info in setup.listProfileInfo()
        if setup.getLastVersionForProfile(info["id"]) != "unknown"
    ]
    pending = [profile for profile in installed if setup.listUpgrades(profile)]
    return sorted(pending, key=lambda profile: (profile == POLICY_PROFILE, profile))


def version(setup, profile):
    return ".".join(setup.getLastVersionForProfile(profile))


def report(site):
    """Print the pending upgrades, and return whether there are any."""
    migration = site.portal_migration
    current, target = migration.getInstanceVersion(), migration.getFileSystemVersion()
    addons = addon_upgrades(site.portal_setup)
    logger.info(f"Plone database: {current}, installed: {target}")
    for profile in addons:
        logger.info(f"Pending add-on upgrade: {profile}")
    return migration.needUpgrading() or bool(addons)


def upgrade(site):
    migration, setup = site.portal_migration, site.portal_setup
    if migration.needUpgrading():
        # Raise errors, by default Plone logs them and goes on.
        migration.upgrade(swallow_errors=False)
        logger.info(f"Upgraded Plone to {migration.getInstanceVersion()}")
    for profile in addon_upgrades(setup):
        setup.upgradeProfile(profile)
        logger.info(f"Upgraded {profile} to {version(setup, profile)}")


def main(app, args):
    logging.basicConfig()
    logging.getLogger().setLevel(logging.INFO)
    app = makerequest(app)
    newSecurityManager(None, system.__of__(app.acl_users))
    site_id = os.getenv("SITE_ID", "Plone")
    if site_id not in app.objectIds():
        sys.exit(f"There is no site {site_id!r} in this database.")
    site = app[site_id]
    setSite(site)

    pending = report(site)
    if not pending:
        logger.info("Nothing to do, the site is up to date.")
        return
    if "--check" in args:
        sys.exit(PENDING)

    before = len(site.portal_catalog)
    try:
        upgrade(site)
        if report(site):
            raise RuntimeError("Some upgrades are still pending.")
        if len(site.portal_catalog) != before:
            raise RuntimeError(
                f"The catalog had {before} items, now {len(site.portal_catalog)}."
            )
    except Exception:  # noqa: B902
        transaction.abort()
        logger.error("The upgrade failed, the database was not changed.")
        raise
    transaction.get().note("Upgrade with scripts/upgrade_site.py")
    transaction.commit()
    logger.info(f"Done, the site is up to date. Content items: {before}")


main(app, sys.argv[1:])  # noQA
