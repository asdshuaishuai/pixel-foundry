// Raw per-frame sidecar using the same versioned coverage policy and reviewed
// candidate -> diff/manifest -> promote lifecycle as vfx-regression.mjs.
// Usage:
//   node engine/scripts/vfx-raw-invariant.mjs --write-candidate /tmp/vfx-raw-candidate.json --baseline engine/scripts/vfx-golden.json
//   node engine/scripts/vfx-raw-invariant.mjs --init /tmp/vfx-raw-candidate.json --out /tmp/vfx-raw-init-manifest.json
//   node engine/scripts/vfx-raw-invariant.mjs --diff engine/scripts/vfx-raw-golden.json /tmp/vfx-raw-candidate.json --out /tmp/vfx-raw-manifest.json
//   node engine/scripts/vfx-raw-invariant.mjs --promote /tmp/vfx-raw-candidate.json engine/scripts/vfx-raw-golden.json --manifest /tmp/vfx-raw-manifest.json
//   node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest /tmp/vfx-raw-manifest.json
import { runVfxContractCli } from './vfx-contract.mjs';

runVfxContractCli('raw', process.argv.slice(2)).catch((error) => {
  console.error(`VFX RAW INVARIANT FAILED: ${error && error.message ? error.message : String(error)}`);
  process.exitCode = 1;
});
