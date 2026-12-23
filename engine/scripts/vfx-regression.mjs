// Two-phase frame-level VFX regression contract. Check mode is read-only.
// Usage:
//   node engine/scripts/vfx-regression.mjs --write-candidate /tmp/vfx-candidate.json [--baseline engine/scripts/vfx-golden.json]
//   node engine/scripts/vfx-regression.mjs --init /tmp/vfx-candidate.json --out /tmp/vfx-init-manifest.json
//   node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json /tmp/vfx-candidate.json --out /tmp/vfx-change-manifest.json
//   node engine/scripts/vfx-regression.mjs --promote /tmp/vfx-candidate.json engine/scripts/vfx-golden.json --manifest /tmp/vfx-change-manifest.json
//   node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest /tmp/vfx-change-manifest.json
import { runVfxContractCli } from './vfx-contract.mjs';

runVfxContractCli('regression', process.argv.slice(2)).catch((error) => {
  console.error(`VFX REGRESSION FAILED: ${error && error.message ? error.message : String(error)}`);
  process.exitCode = 1;
});
