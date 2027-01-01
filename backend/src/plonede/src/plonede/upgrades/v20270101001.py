"""Upgrade to Plone 6.2 and Volto Light Theme 8."""

from plone import api
from plonede.setuphandlers import set_site_links


THEME_PROFILE = "profile-kitconcept.voltolighttheme:default"
DEFAULT_PROFILE = "profile-plonede:default"


def install_theme(context):
    """Install the backend package of Volto Light Theme."""
    context.runAllImportStepsFromProfile(THEME_PROFILE)


def enable_theme_settings(context):
    """Let editors set header, colors, and footer on the site root."""
    context.runImportStepFromProfile(
        DEFAULT_PROFILE, "typeinfo", run_dependencies=False
    )


def show_login_link(context):
    """Show the login link, the theme hides it if the action is not visible."""
    api.portal.get_tool("portal_actions").user.login.visible = True


def add_site_links(context):
    """Keep the site actions in header and footer."""
    set_site_links(api.portal.get())


def forget_initial_profile(context):
    """The profile plonede:initial is gone, it never had any content."""
    context.unsetLastVersionForProfile("plonede:initial")
