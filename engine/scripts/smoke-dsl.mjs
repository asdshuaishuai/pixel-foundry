// Public and raw .pxs DSL smoke checks: goldens, libraries and lifecycle.
import { readFile } from 'node:fs/promises';
import { hashBytes } from './smoke-utils.mjs';

export async function runDslSmoke(pf, instance) {
  const { raw, memory } = instance;
  // ===== .pxs DSL: parsed/compiled/rendered entirely inside wasm =====
  const dslBufferPtr = raw.pf_dsl_buffer();
  const dslBufferCap = raw.pf_dsl_buffer_cap();

  function writeDslSource(src) {
    if (!Number.isInteger(dslBufferCap) || dslBufferCap <= 0) throw new Error(`invalid .pxs scratch capacity ${dslBufferCap}`);
    if (src.length > dslBufferCap) throw new Error(`pxs source too large: ${src.length} > ${dslBufferCap}`);
    if (dslBufferPtr <= 0 || dslBufferPtr + src.length > memory.buffer.byteLength) {
      throw new Error('.pxs scratch buffer is outside wasm memory');
    }
    new Uint8Array(memory.buffer, dslBufferPtr, src.length).set(src);
    return src.length;
  }

  function dslErrorMessage() {
    const ep = raw.pf_dsl_error_ptr();
    const el = raw.pf_dsl_error_len();
    return new TextDecoder().decode(new Uint8Array(memory.buffer, ep, el));
  }

  async function loadPxs(relPath, w = 0, h = 0) {
    const src = await readFile(new URL(relPath, import.meta.url));
    writeDslSource(src);
    const handle = raw.pf_dsl_load(src.length, w, h);
    if (!handle) throw new Error(`${relPath}: ${dslErrorMessage()}`);
    return handle;
  }

  let capRejected = false;
  try { writeDslSource(new Uint8Array(dslBufferCap + 1)); } catch (err) { capRejected = err instanceof Error; }
  if (!capRejected) throw new Error('raw DSL capacity guard did not reject oversized input');
  if (raw.pf_dsl_load(dslBufferCap + 1, 0, 0) !== 0 || !dslErrorMessage().includes('source length out of range')) {
    throw new Error('raw DSL backend length guard failed');
  }
  console.log('DSL BUFFER OK: raw writes and backend reject oversized sources');

  const dslGolden = {
    '2d_garden': ['f1db69cf', '259f2d00', '02b3be7c'],
    '2.5d_harbor': ['7d3b64a8', '1ca87fa0', '8ab82ea5'],
    '3d_studio': ['4d646990', 'ad4ae8b4', '15a3b48c'],
    '3d_bouncer': ['73f9ac2b', '54940909', '6c9e6e3f'],
    '3d_rig': ['2044641f', '162fe8be', 'b40b9bcc'],
    '3d_orrery': ['80251e0d', '84ea1926', '7bb8a64e'],
    '3d_gallery': ['607c4b8f', '05b12053', '2aafdcb1'],
    '3d_material_matrix': ['49bc3c60', 'ff69b73e', '5709f1c7'],
    '3d_solar': ['fdbd0377', '74aa0433', 'db5ab586'],
    '3d_atmosphere': ['4709e45e', '246bffb7', 'a20620a7'],
    '3d_city': ['bff873ec', '820d2b18', 'd4635b16'],
    '3d_rotunda': ['d2e8d288', 'e41040eb', '21656911'],
  };
  for (const [scene, expectedHashes] of Object.entries(dslGolden)) {
    const handle = await loadPxs(`../../demo/scenes/${scene}.pxs`);
    for (let frame = 0; frame < expectedHashes.length; frame++) {
      raw.pf_dsl_render(handle, frame * 1000);
      const view = new Uint8ClampedArray(memory.buffer, raw.pf_dsl_pixels(handle), 320 * 180 * 4);
      const actual = hashBytes(view);
      if (actual !== expectedHashes[frame]) {
        throw new Error(`DSL golden ${scene}@${frame * 1000}: ${actual} != ${expectedHashes[frame]}`);
      }
    }
    raw.pf_dsl_destroy(handle);
  }
  console.log('GOLDEN OK: 12 DSL scenes at 0/1000/2000 ms');

  // Indexed profiles: legacy stays RGBA; indexed scenes enforce palette budgets.
  {
    const source = await readFile(new URL('../../demo/scenes/indexed_profile.pxs', import.meta.url));
    writeDslSource(source);
    const count = raw.pf_dsl_scene_count(source.length);
    if (count !== 4) throw new Error(`indexed_profile.pxs: expected 4 scenes, got ${count}`);
    const expected = [
      ['09915451', '09915451', '09915451'],
      ['296d8fea', '296d8fea', '296d8fea'],
      ['705a17c0', '705a17c0', '705a17c0'],
      ['10876458', '10876458', '10876458'],
    ];
    for (let sceneIndex = 0; sceneIndex < count; sceneIndex++) {
      const handle = raw.pf_dsl_load_at(source.length, sceneIndex, 0, 0) | 0;
      if (!handle) throw new Error(`indexed_profile.pxs[${sceneIndex}]: ${dslErrorMessage()}`);
      try {
        const width = raw.pf_dsl_size(handle) | 0;
        const height = raw.pf_dsl_height(handle) | 0;
        for (let frame = 0; frame < 3; frame++) {
          raw.pf_dsl_render(handle, frame * 1000);
          const view = new Uint8ClampedArray(memory.buffer, raw.pf_dsl_pixels(handle), width * height * 4);
          const actual = hashBytes(view);
          if (actual !== expected[sceneIndex][frame]) {
            throw new Error(`indexed_profile[${sceneIndex}]@${frame * 1000}: ${actual} != ${expected[sceneIndex][frame]}`);
          }
          const unique = raw.pf_dsl_unique_colors(handle) | 0;
          if (sceneIndex === 1 && unique > 16) throw new Error(`indexed16 color budget exceeded: ${unique}`);
          if (sceneIndex === 2 && unique > 32) throw new Error(`indexed32 color budget exceeded: ${unique}`);
          if (sceneIndex === 1 || sceneIndex === 2) {
            const paletteCount = raw.pf_dsl_palette_count(handle) | 0;
            const palettePointer = raw.pf_dsl_palette(handle) | 0;
            const palette = new Uint32Array(memory.buffer, palettePointer, paletteCount);
            const allowed = new Set();
            for (const color of palette) allowed.add(((color & 255) << 16) | (((color >>> 8) & 255) << 8) | ((color >>> 16) & 255));
            for (let i = 0; i < view.length; i += 4) {
              const key = (view[i] << 16) | (view[i + 1] << 8) | view[i + 2];
              if (!allowed.has(key)) throw new Error(`indexed_profile[${sceneIndex}] off-palette pixel at ${i / 4}`);
            }
          }
        }
      } finally {
        raw.pf_dsl_destroy(handle);
      }
    }
  }
  console.log('INDEXED DSL OK: legacy/indexed16/indexed32/rgb565, palette membership and budgets');

  // Cross-file asset library: one compiled library, two imported scenes.
  {
    const librarySource = await readFile(new URL('../../demo/scenes/assets/common.pxs', import.meta.url));
    writeDslSource(librarySource);
    const libraryHandle = raw.pf_dsl_library_load(librarySource.length);
    if (!libraryHandle) throw new Error(`common.pxs: ${dslErrorMessage()}`);
    const sceneSource = await readFile(new URL('../../demo/scenes/3d_library.pxs', import.meta.url));
    const expected = [
      ['22e70950', '35a6b581', '5d9d3129'],
      ['9f30450a', '78c6477f', '61c6178f'],
    ];
    for (let sceneIndex = 0; sceneIndex < expected.length; sceneIndex++) {
      writeDslSource(sceneSource);
      const handle = raw.pf_dsl_load_at_with_library(sceneSource.length, libraryHandle, sceneIndex, 0, 0);
      if (!handle) throw new Error(`3d_library[${sceneIndex}]: ${dslErrorMessage()}`);
      for (let frame = 0; frame < expected[sceneIndex].length; frame++) {
        raw.pf_dsl_render(handle, frame * 1000);
        const view = new Uint8ClampedArray(memory.buffer, raw.pf_dsl_pixels(handle), 160 * 120 * 4);
        const actual = hashBytes(view);
        if (actual !== expected[sceneIndex][frame]) {
          throw new Error(`library golden ${sceneIndex}@${frame * 1000}: ${actual} != ${expected[sceneIndex][frame]}`);
        }
      }
      raw.pf_dsl_destroy(handle);
    }
    if (raw.pf_dsl_library_destroy(libraryHandle) !== 1) throw new Error('library destroy failed');
    console.log('DSL LIBRARY OK: shared assets imported into 2 scenes');
  }

  // High-level JS DSL SDK: strings in, framebuffer views out, no pointer juggling.
  {
    const libraryText = await readFile(new URL('../../demo/scenes/assets/common.pxs', import.meta.url), 'utf8');
    const sceneText = await readFile(new URL('../../demo/scenes/3d_library.pxs', import.meta.url), 'utf8');
    const library = pf.dsl.loadLibrary(libraryText);
    if (!library) throw new Error(`dsl.loadLibrary: ${pf.dsl.error()}`);
    if (pf.dsl.sceneCount(sceneText) !== 2) throw new Error('dsl.sceneCount failed');
    const handle = pf.dsl.load(sceneText, { library, sceneIndex: 1 });
    if (!handle) throw new Error(`dsl.load: ${pf.dsl.error()}`);
    if (pf.dsl.render(handle, 1000) !== true) throw new Error('dsl.render failed');
    const size = pf.dsl.size(handle);
    if (size.width !== 160 || size.height !== 120) throw new Error('dsl.size failed');
    if (pf.dsl.pixels(handle).length !== 160 * 120 * 4) throw new Error('dsl.pixels failed');
    pf.dsl.destroy(handle);
    pf.dsl.destroyLibrary(library);
    console.log('DSL SDK OK: loadLibrary/load/sceneCount/render/pixels/size/destroy');
  }

  // Nested libraries flatten at compile time; independent compiler errors aggregate.
  {
    const commonText = await readFile(new URL('../../demo/scenes/assets/common.pxs', import.meta.url), 'utf8');
    const leafText = await readFile(new URL('../../demo/scenes/assets/leaf.pxs', import.meta.url), 'utf8');
    const sceneText = await readFile(new URL('../../demo/scenes/3d_nested_library.pxs', import.meta.url), 'utf8');
    const common = pf.dsl.loadLibrary(commonText);
    const leaf = pf.dsl.loadLibrary(leafText, { libraries: [common] });
    if (!common || !leaf) throw new Error(`nested library load: ${pf.dsl.error()}`);
    const handle = pf.dsl.load(sceneText, { libraries: [leaf] });
    if (!handle) throw new Error(`nested scene load: ${pf.dsl.error()}`);
    const expected = ['8069dd24', '69f68b7a', '05a519dc'];
    for (let frame = 0; frame < expected.length; frame++) {
      pf.dsl.render(handle, frame * 1000);
      const actual = hashBytes(pf.dsl.pixels(handle));
      if (actual !== expected[frame]) throw new Error(`nested library golden @${frame * 1000}: ${actual} != ${expected[frame]}`);
    }
    pf.dsl.destroy(handle);
    pf.dsl.destroyLibrary(leaf);
    pf.dsl.destroyLibrary(common);
    const bad = pf.dsl.load('palette p { k #1a1c2c }\npalette p { r #b13e53 }\nmodel orb { sphere size=3 slices=3 colors=(k,k,k,k) }\nmodel orb { sphere size=3 slices=3 colors=(k,k,k,k) }\nscene s 16x12 space=3d { backdrop gradient from=k to=k }\n');
    const diagnostic = pf.dsl.error();
    if (bad || !diagnostic.includes("duplicate palette 'p'") || !diagnostic.includes("duplicate model 'orb'") || !diagnostic.includes('\n')) throw new Error(`multi-error diagnostics failed: ${diagnostic}`);
    console.log('DSL NESTED/MULTI-ERROR OK: common → leaf → scene, aggregated diagnostics');
  }

  // Loaded handles invalidate on destroy; scene pixels are golden-checked above.
  {
    const h = await loadPxs('../../demo/scenes/2d_garden.pxs');
    if (raw.pf_dsl_size(h) !== 320 || raw.pf_dsl_height(h) !== 180) throw new Error('2d_garden: wrong size');
    if (raw.pf_dsl_render(h, 1234) !== 1) throw new Error('2d_garden: render failed');
    if (raw.pf_dsl_destroy(h) !== 1) throw new Error('2d_garden: destroy failed');
    if (raw.pf_dsl_render(h, 1234) !== 0) throw new Error('2d_garden: destroyed handle still renders');
    console.log('DSL LIFECYCLE OK: render/destroy invalidates handle');
  }

  // multi-scene source: one asset table, two scenes via pf_dsl_load_at
  {
    const src = await readFile(new URL('../../demo/scenes/reuse_duo.pxs', import.meta.url));
    writeDslSource(src);
    const count = raw.pf_dsl_scene_count(src.length);
    if (count !== 2) throw new Error(`reuse_duo.pxs scene count ${count}`);
    const golden = [
      ['59e5fa7c', 'd245639f', '502dac68'],
      ['751f7b70', 'e8915f52', 'b78fc8aa'],
    ];
    for (let idx = 0; idx < 2; idx++) {
      const h = raw.pf_dsl_load_at(src.length, idx, 0, 0);
      if (!h) throw new Error(`reuse_duo[${idx}]: ${dslErrorMessage()}`);
      if (raw.pf_dsl_size(h) !== 160 || raw.pf_dsl_height(h) !== 120) throw new Error(`reuse_duo[${idx}]: wrong size`);
      for (let frame = 0; frame < 3; frame++) {
        if (raw.pf_dsl_render(h, frame * 1000) !== 1) throw new Error(`reuse_duo[${idx}]@${frame * 1000}: render failed`);
        const view = new Uint8ClampedArray(memory.buffer, raw.pf_dsl_pixels(h), 160 * 120 * 4);
        const actual = hashBytes(view);
        if (actual !== golden[idx][frame]) {
          throw new Error(`reuse_duo[${idx}] golden @${frame * 1000}: ${actual} != ${golden[idx][frame]}`);
        }
        if (frame === 0) {
          let opaque = 0;
          const colors = new Set();
          for (let i = 0; i < view.length; i += 4) {
            if (view[i + 3] === 255) opaque++;
            colors.add((view[i] << 16) | (view[i + 1] << 8) | view[i + 2]);
          }
          if (opaque !== 160 * 120) throw new Error(`reuse_duo[${idx}]: not fully opaque (${opaque})`);
          if (colors.size < 32) throw new Error(`reuse_duo[${idx}]: too few colours (${colors.size})`);
        }
      }
      if (raw.pf_dsl_render(h, 1000) !== 1) throw new Error(`reuse_duo[${idx}]: repeat render failed`);
      if (raw.pf_dsl_destroy(h) !== 1) throw new Error(`reuse_duo[${idx}]: destroy failed`);
      if (raw.pf_dsl_render(h, 1000) !== 0) throw new Error(`reuse_duo[${idx}]: destroyed handle still renders`);
    }
    if (golden[0][0] === golden[1][0]) throw new Error('reuse_duo scenes unexpectedly identical');
    const bad = raw.pf_dsl_load_at(src.length, 2, 0, 0);
    if (bad !== 0 || !dslErrorMessage().includes('out of range')) throw new Error('scene index diagnostic failed');
    console.log('DSL REUSE OK: 2 scenes x 3 frames golden, shared assets, lifecycle and diagnostics');
  }

  // invalid .pxs must return 0 and leave a line:col diagnostic in the wasm buffer
  {
    const bad = new TextEncoder().encode('scene bad 16x12 space=2d {\n  bogus here\n}\n');
    writeDslSource(bad);
    const h = raw.pf_dsl_load(bad.length, 0, 0);
    if (h !== 0) throw new Error('invalid .pxs unexpectedly loaded');
    const msg = dslErrorMessage();
    if (!msg.startsWith('2:') || !msg.includes('unknown scene statement')) {
      throw new Error(`bad DSL diagnostic: ${msg}`);
    }
    console.log('DSL ERROR OK:', msg);
  }
  console.log('SMOKE DSL OK: 2d / 2.5d / 3d / physics / rig / orrery / gallery / material matrix / solar / atmosphere / city / rotunda / library import / multi-scene reuse .pxs scenes');
}
