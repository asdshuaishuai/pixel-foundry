import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from '../pkg/index.js';

const pf = await loadPixelFoundry();
assert.deepEqual(Object.keys(pf).sort(), ['dsl', 'version']);
const allowedDsl = [
  'destroy', 'destroyLibrary', 'describe', 'error', 'imageData', 'indices',
  'load', 'loadLibrary', 'palette', 'paletteCount', 'pixels', 'render',
  'sceneCount', 'setParams', 'size', 'uniqueColors',
].sort();
assert.deepEqual(Object.keys(pf.dsl).sort(), allowedDsl);
const declarations = await readFile(new URL('../pkg/index.d.ts', import.meta.url), 'utf8');
assert.equal(declarations.includes('// <raw-abi:start>'), false);
assert.equal(declarations.includes('PixelFoundryRaw'), false);

// A failed batch must not apply an earlier valid update. The scene uses x for
// sprite placement so the retained value is observable through rendered pixels.
const paramScene = `
palette p { k #101020 w #ffffff }
sprite dot palette=p { "w" }
scene s 16x16 space=2d {
  params {
    number x = 2 min=0 max=12 step=1
    number y = 2 min=0 max=10 step=1
  }
  entity hero sprite=dot x=x y=y outline=false
}
`;
const handle = pf.dsl.load(paramScene);
assert.ok(handle, pf.dsl.error());
try {
  assert.equal(pf.dsl.render(handle, 0), true);
  const initial = Buffer.from(pf.dsl.pixels(handle));
  pf.dsl.setParams(handle, { x: 6, y: 2 });
  assert.equal(pf.dsl.render(handle, 0), true);
  const before = Buffer.from(pf.dsl.pixels(handle));
  assert.equal(before.equals(initial), false, 'x update did not affect the rendered scene');
  assert.throws(() => pf.dsl.setParams(handle, { x: 8, y: 999 }), /above max/);
  assert.equal(pf.dsl.render(handle, 0), true);
  assert.equal(Buffer.from(pf.dsl.pixels(handle)).equals(before), true, 'failed setParams batch changed the first parameter');
} finally {
  pf.dsl.destroy(handle);
}
console.log('PUBLIC API OK: loader + version + pf.dsl only; setParams batches are atomic');
