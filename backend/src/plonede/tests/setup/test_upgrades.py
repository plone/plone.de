"""Upgrade step tests."""
from plone import api

import pytest


PROFILE = "plonede:default"
BEHAVIORS = (
    "voltolighttheme.header",
    "voltolighttheme.theme",
    "voltolighttheme.footer",
)


def titles(links):
    return [link["title"] for link in links]


class TestUpgradeTo20270101001:
    """Upgrade a site as it was on Plone 6.0."""

    @pytest.fixture(autouse=True)
    def old_site(self, portal, installer):
        self.portal = portal
        self.setup = api.portal.get_tool("portal_setup")
        self.fti = api.portal.get_tool("portal_types")["Plone Site"]
        self.login = api.portal.get_tool("portal_actions").user.login
        portal.header_actions = portal.footer_links = None
        self.fti.behaviors = tuple(
            name for name in self.fti.behaviors if name not in BEHAVIORS
        )
        self.login.visible = False
        installer.uninstall_product("kitconcept.voltolighttheme")
        self.installer = installer
        self.setup.setLastVersionForProfile("plonede:initial", "20220922001")
        self.setup.setLastVersionForProfile(PROFILE, "20220922001")

    def upgrade(self):
        self.setup.upgradeProfile(PROFILE)

    def test_upgrade(self):
        self.upgrade()
        assert self.setup.getLastVersionForProfile(PROFILE) == ("20270101001",)
        assert self.installer.is_product_installed("kitconcept.voltolighttheme")
        assert set(BEHAVIORS) <= set(self.fti.behaviors)
        assert self.login.visible is True
        assert self.setup.getLastVersionForProfile("plonede:initial") == "unknown"

    def test_keeps_other_behaviors(self):
        before = self.fti.behaviors
        self.upgrade()
        assert set(before) < set(self.fti.behaviors)

    def test_site_actions_become_links(self):
        actions = api.portal.get_tool("portal_actions").site_actions
        visible = [a.getId() for a in actions.objectValues() if a.visible]
        self.upgrade()
        assert visible
        assert [link["@id"] for link in self.portal.header_actions] == visible
        assert [link["@id"] for link in self.portal.footer_links] == visible
        hrefs = [link["href"][0]["@id"] for link in self.portal.footer_links]
        assert hrefs == ["/sitemap", "/contact-form"]

    def test_existing_links_are_kept(self):
        mine = [{"@id": "x", "title": "Mine", "href": [{"@id": "/mine"}]}]
        self.portal.header_actions = mine
        self.upgrade()
        assert titles(self.portal.header_actions) == ["Mine"]
