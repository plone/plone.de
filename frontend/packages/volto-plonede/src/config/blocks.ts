import type { ConfigType } from '@plone/registry';
import { defineMessages } from 'react-intl';
import type { IntlShape } from 'react-intl';

const messages = defineMessages({
  caption: {
    id: 'Caption',
    defaultMessage: 'Caption',
  },
});

// Retired block types that are still stored in a few pages.
const RETIRED_BLOCKS = ['__grid', 'hero', 'imagesGrid', 'quote', 'teaserGrid'];

/**
 * Volto 19 validates all blocks of a page when it is saved, and crashes if a
 * block type is not registered. Register the retired types, so these pages can
 * be edited. They are still shown as unknown blocks and can't be added.
 */
export function registerRetiredBlocks(config: ConfigType) {
  const blocksConfig = config.blocks.blocksConfig as Record<string, any>;
  for (const id of RETIRED_BLOCKS) {
    blocksConfig[id] ??= {
      id,
      title: id,
      group: 'common',
      restricted: true,
      mostUsed: false,
      sidebarTab: 1,
    };
  }
}

/** Adds the caption below a logo, LogosContainer shows it. */
export function addLogoCaption({
  schema,
  intl,
}: {
  schema: any;
  intl: IntlShape;
}) {
  const logo = schema.properties.logos.schema;
  if (!logo.fieldsets[0].fields.includes('heading')) {
    logo.fieldsets[0].fields.push('heading');
  }
  logo.properties.heading = { title: intl.formatMessage(messages.caption) };
  return schema;
}

export default function install(config: ConfigType) {
  registerRetiredBlocks(config);
  (config.blocks.blocksConfig as Record<string, any>).logos.schemaEnhancer =
    addLogoCaption;
  return config;
}
