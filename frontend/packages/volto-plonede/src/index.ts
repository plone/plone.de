import type { ConfigType } from '@plone/registry';
import installBlocks from './config/blocks';
import installSettings from './config/settings';
import { migrateLogosBlocks } from './transforms/logos';

function applyConfig(config: ConfigType) {
  installSettings(config);
  installBlocks(config);

  config.registerUtility({
    name: 'migrateLogosBlocks',
    type: 'transform',
    dependencies: { reducer: 'content' },
    method: migrateLogosBlocks,
  });

  return config;
}

export default applyConfig;
