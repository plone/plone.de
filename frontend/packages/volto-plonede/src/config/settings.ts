import type { ConfigType } from '@plone/registry';

export default function install(config: ConfigType) {
  // The default language comes from the backend since Volto 19.
  // This only limits which locales are part of the build.
  config.settings.supportedLanguages = ['de', 'en'];
  config.settings.navDepth = 2;

  config.settings.matomoSiteId = '11';
  config.settings.matomoUrlBase = 'https://stats.plone.de/';

  config.settings.DSGVOBanner.modules = ['youtube', 'google'];
  // Matomo is loaded by @eeacms/volto-matomo. Without this line the banner
  // would load Google Analytics with a placeholder ID.
  config.settings.DSGVOBanner.tracker = { type: '' };

  return config;
}
