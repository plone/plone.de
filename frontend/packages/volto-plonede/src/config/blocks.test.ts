import { describe, expect, it } from 'vitest';
import { addLogoCaption, registerRetiredBlocks } from './blocks';

const intl = { formatMessage: (m: any) => m.defaultMessage } as any;

describe('registerRetiredBlocks', () => {
  it('registers the retired types without offering them in the editor', () => {
    const config: any = { blocks: { blocksConfig: {} } };
    registerRetiredBlocks(config);
    expect(Object.keys(config.blocks.blocksConfig)).toEqual([
      '__grid',
      'hero',
      'imagesGrid',
      'quote',
      'teaserGrid',
    ]);
    expect(config.blocks.blocksConfig.hero.restricted).toBe(true);
  });

  it('keeps a type that an add-on provides', () => {
    const quote = { id: 'quote', title: 'Quote' };
    const config: any = { blocks: { blocksConfig: { quote } } };
    registerRetiredBlocks(config);
    expect(config.blocks.blocksConfig.quote).toBe(quote);
  });
});

describe('addLogoCaption', () => {
  it('adds the caption field once', () => {
    const schema = {
      properties: {
        logos: {
          schema: { fieldsets: [{ fields: ['logo'] }], properties: {} },
        },
      },
    };
    addLogoCaption({ schema, intl });
    const result = addLogoCaption({ schema, intl });
    const logo = result.properties.logos.schema;
    expect(logo.fieldsets[0].fields).toEqual(['logo', 'heading']);
    expect(logo.properties.heading.title).toBe('Caption');
  });
});
