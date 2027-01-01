import { describe, expect, it } from 'vitest';
import { migrateLogosBlocks } from './logos';

const logo = [{ '@id': '/bilder/a.svg', image_field: 'image' }];
const old = () => ({
  '@type': 'logos',
  blocks: {
    b: { '@type': 'logo', logo, link: [{ '@id': 'https://b.de', title: 'b' }] },
    a: { '@type': 'logo', logo, heading: 'Sponsor' },
  },
  blocks_layout: { items: ['a', 'b', 'gone'] },
});

describe('migrateLogosBlocks', () => {
  it('converts old data and keeps the order of the layout', () => {
    const data = { blocks: { x: old() as any } };
    migrateLogosBlocks(data);
    expect(data.blocks.x).toEqual({
      '@type': 'logos',
      logos: [
        { '@id': 'a', logo, heading: 'Sponsor', href: [], alt: '' },
        {
          '@id': 'b',
          logo,
          href: [{ '@id': 'https://b.de', title: 'b' }],
          alt: 'b',
        },
      ],
    });
  });

  it('converts logos blocks inside a grid', () => {
    const data = {
      blocks: { g: { '@type': 'gridBlock', blocks: { x: old() as any } } },
    };
    migrateLogosBlocks(data);
    expect(data.blocks.g.blocks.x.logos).toHaveLength(2);
  });

  it('leaves new data and content without blocks alone', () => {
    const data = { blocks: { x: { '@type': 'logos', logos: [{ logo }] } } };
    migrateLogosBlocks(data);
    expect(data.blocks.x).toEqual({ '@type': 'logos', logos: [{ logo }] });
    expect(() => migrateLogosBlocks({})).not.toThrow();
  });
});
