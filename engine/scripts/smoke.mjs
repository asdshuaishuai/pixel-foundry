// Node smoke entry point for the DSL-only public package and internal raw WASM
// package. Focused modules preserve the original check order and share one raw
// instance so scratch-buffer and lifecycle behavior remain unchanged.
import { loadPixelFoundry } from '../pkg/index.js';
import { loadRaw } from './raw-test-utils.mjs';
import { runNativeSmoke } from './smoke-native.mjs';
import { runFoundrySmoke } from './smoke-foundry.mjs';
import { runHandleSmoke } from './smoke-handles.mjs';
import { runDslSmoke } from './smoke-dsl.mjs';

const pf = await loadPixelFoundry(new URL('../pkg/pixel_foundry.wasm', import.meta.url));
const instance = await loadRaw(new URL('../wasm-pkg/pixel_foundry.wasm', import.meta.url));
console.log('pixel-foundry-wasm', pf.version);
runNativeSmoke(instance, pf);
runFoundrySmoke(instance);
runHandleSmoke(instance);
await runDslSmoke(pf, instance);
