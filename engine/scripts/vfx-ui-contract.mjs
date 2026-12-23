// Source-level UI reuse contract: the VFX lab card contains an exact-time
// cursor/event label, so a canonical-tick-only early return is forbidden.
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../../demo/vfx-app.js', import.meta.url), 'utf8');
const start = source.indexOf('paint(now) {');
const end = source.indexOf('\n    },', start);
if (start < 0 || end < 0) throw new Error('cannot locate PFVfxApp.paint');
const paint = source.slice(start, end);
const failures = [];
if (/if\s*\([^)]*tick[^)]*===[^)]*lastTick[^)]*\)\s*return/.test(paint)) {
  failures.push('paint uses a tick-only lastTick early return; exact timeMs card updates are skipped');
}
if (!paint.includes('state.timeMs += delta')) failures.push('paint no longer advances exact timeMs');
if (!paint.includes('renderAll()')) failures.push('paint no longer repaints gallery and lab');
if (!source.includes('engine.vfx.renderLab({ effect: effect.id, timeMs, seed: state.seed })')) {
  failures.push('renderLab no longer receives the exact effectTime(effect) value');
}
if (failures.length) {
  for (const failure of failures) console.error(`VFX UI CONTRACT FAILED: ${failure}`);
  process.exitCode = 1;
} else {
  console.log('VFX UI CONTRACT OK: exact timeMs reaches lab repaint; no tick-only reuse');
}
