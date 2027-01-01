from plone import api
from Products.CMFPlone.interfaces import INonInstallable
from zope.i18n import translate
from zope.interface import implementer


@implementer(INonInstallable)
class HiddenProfiles(object):
    def getNonInstallableProfiles(self):
        """Hide uninstall profile from site-creation and quickinstaller."""
        return [
            "plonede:uninstall",
        ]


def site_action_links(portal):
    """Return the visible site actions as links for Volto Light Theme."""
    portal_url = portal.absolute_url()
    actions = api.portal.get_tool("portal_actions").listFilteredActionsFor(portal)
    language = api.portal.get_default_language()
    links = []
    for action in actions.get("site_actions", []):
        title = translate(action["title"], target_language=language)
        # Relative links work on every host the database is used with.
        path = action["url"].removeprefix(portal_url)
        links.append(
            {
                "@id": action["id"],
                "title": title,
                "href": [{"@id": path, "title": title}],
                "openLinkInNewTab": False,
            }
        )
    return links


def set_site_links(portal):
    """Show the site actions in header and footer, unless links are set."""
    for field in ("header_actions", "footer_links"):
        if not getattr(portal, field, None):
            setattr(portal, field, site_action_links(portal))


def post_install(context):
    """Post install script of the default profile."""
    set_site_links(api.portal.get())
