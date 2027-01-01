type Block = Record<string, any>;

function* visitBlocks(blocks: Record<string, Block> = {}): Generator<Block> {
  for (const block of Object.values(blocks)) {
    yield block;
    if (block?.blocks) yield* visitBlocks(block.blocks);
  }
}

/**
 * Converts logos blocks stored by @kitconcept/volto-logos-block < 3 when they
 * are loaded. Old: nested `blocks`/`blocks_layout` with a `link` field.
 * New: a `logos` list with an `href` field.
 * The `heading` below a logo is kept, LogosContainer shows it as a caption.
 */
export function migrateLogosBlocks(data: {
  blocks?: Record<string, Block>;
}): void {
  for (const block of visitBlocks(data?.blocks)) {
    if (block?.['@type'] !== 'logos' || block.logos || !block.blocks) continue;

    const ids: string[] = block.blocks_layout?.items ?? [];
    block.logos = ids
      .filter((id) => block.blocks[id])
      .map((id) => {
        const { '@type': _type, link, ...logo } = block.blocks[id];
        return {
          ...logo,
          '@id': id,
          href: logo.href ?? link ?? [],
          alt: logo.alt ?? link?.[0]?.title ?? '',
        };
      });
    delete block.blocks;
    delete block.blocks_layout;
  }
}
