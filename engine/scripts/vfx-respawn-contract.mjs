// Independent Respawn beam contract. The reviewed target columns and tail
// budgets are fixtures from the allocator audit, not copied production strand
// constants or centre formulas. Run after the unique build owner produces WASM.
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from '../pkg/index.js';

const args = process.argv.slice(2);
if (args.some((arg) => arg !== '--static')) throw new Error('usage: node engine/scripts/vfx-respawn-contract.mjs [--static]');
const staticOnly = args.includes('--static');
const root = new URL('../', import.meta.url);
const source = await readFile(new URL('vfx_fx_spawn_b.mbt', root), 'utf8');
const failures = [];

const fillGuard = source.match(/if\s+width\s*>\s*0\.2\s*\{([\s\S]*?)\n\s{4}\}/)?.[0] || '';
const hasTailGuard = /if\s+width\s*>\s*0\.2\s*&&\s*time\s*<\s*lift/.test(source) ||
  /vfx_respawn_[a-z_]*(?:feasible|fallback)[a-z_]*/.test(source) ||
  /(?:feasible|fallback)/i.test(fillGuard);
if (!hasTailGuard) failures.push('width>0.2 fill has no time<lift, feasibility, or fallback guard');

const respawnBody = source.slice(source.indexOf('fn vfx_spawn_respawn'), source.indexOf('fn vfx_spawn_shatter'));
const hasReservation = /(?:reserve|reserved|allocation|allocated|single[- ]pass|skip[^\n]*backdrop)/i.test(respawnBody);
if (!hasReservation) failures.push('Respawn fill has no mechanical target-column reservation/single-pass evidence');

if (!staticOnly) {
  const bytes = await readFile(new URL('pkg/pixel_foundry.wasm', root));
  const wasmSha256 = createHash('sha256').update(bytes).digest('hex');
  const arrayBuffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
  const pf = await loadPixelFoundry(arrayBuffer);
  const api = pf.vfx;
  if (api.count() !== 244 || api.name(122) !== 'Respawn beam') throw new Error('effect 122 registry contract changed');
  const strandIndex = 4 * 5 + 2;
  const render = (timeMs) => {
    api.frameAt({ effect: 122, timeMs, seed: 17, scale: 1 });
    return {
      indices: api.indices(), rgba: api.pixels(), display: api.fieldDisplay(),
      coverage: api.coverage(), palette: api.palette(), width: api.size().width, height: api.size().height,
    };
  };
  const columnState = (frame, x, color) => {
    let indexed = false;
    let singleComposite = false;
    for (let y = 0; y < frame.height; y++) {
      const offset = y * frame.width + x;
      if (frame.indices[offset] === strandIndex && frame.rgba[offset] === color) indexed = true;
      if (frame.indices[offset] === strandIndex && frame.rgba[offset] === color &&
          frame.display[offset] === color && frame.coverage[offset] === 76) singleComposite = true;
    }
    return { indexed, singleComposite };
  };
  const expected1100 = [81, 74, 82, 73, 80, 84];
  const first = render(1100);
  const color = first.palette[strandIndex];
  for (const x of expected1100) {
    const state = columnState(first, x, color);
    if (!state.singleComposite) failures.push(`1100ms reviewed target column ${x} is not a single raw display/coverage composite`);
  }
  const later = render(1200);
  let allocated = 0;
  for (let x = 0; x < later.width; x++) {
    const state = columnState(later, x, color);
    if (state.singleComposite) allocated += 1;
  }
  if (allocated < 6) failures.push(`1200ms has ${allocated} single-composite allocated columns, expected at least 6`);
  const tailBudgets = [4, 2, 0];
  const tailTimes = [1600, 1633.3333333333333, 1666.6666666666667];
  for (let index = 0; index < tailTimes.length; index++) {
    if (tailBudgets[index] >= 6) throw new Error('invalid tail fixture');
    const frame = render(tailTimes[index]);
    let unique = 0;
    for (let x = 0; x < frame.width; x++) if (columnState(frame, x, color).indexed) unique += 1;
    if (unique >= 6) failures.push(`tail tick ${48 + index} still exposes six unique strand columns`);
  }
  console.log(`Respawn artifact: ${wasmSha256}`);
}

if (failures.length) {
  for (const failure of failures) console.error(`RESPAWN CONTRACT FAILED: ${failure}`);
  process.exitCode = 1;
} else {
  console.log(`RESPAWN CONTRACT OK: ${staticOnly ? 'static guard' : 'target columns, raw composite, tail fallback'}`);
}
