// Optional .pxs preflight: recursively resolves library imports, compiles every
// requested scene, and prints all diagnostics without starting a browser.
import { readFile, readdir } from 'node:fs/promises';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadPixelFoundry } from '../pkg/index.js';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repoRoot = resolve(root, '..');
const sceneRoot = join(repoRoot, 'demo', 'scenes');

class UsageError extends Error {}

function parseArgs(args) {
  let all = false;
  let times = 1;
  const requested = [];
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === '--all') {
      all = true;
    } else if (arg === '--times') {
      const value = args[++i];
      if (!value) throw new UsageError('--times requires a positive integer');
      times = Number(value);
    } else if (arg.startsWith('--times=')) {
      times = Number(arg.slice('--times='.length));
    } else if (arg.startsWith('--')) {
      throw new UsageError(`unknown option: ${arg}`);
    } else {
      requested.push(resolve(repoRoot, arg));
    }
  }
  if (!Number.isInteger(times) || times <= 0) throw new UsageError('--times must be a positive integer');
  return { all, times, requested };
}

async function collectPxs(dir) {
  const output = [];
  for (const entry of await readdir(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) output.push(...await collectPxs(path));
    else if (entry.isFile() && entry.name.endsWith('.pxs')) output.push(path);
  }
  return output.sort();
}

function stripLineComment(line) {
  const comment = line.indexOf('//');
  return (comment >= 0 ? line.slice(0, comment) : line).trim();
}

function libraryName(source) {
  for (const line of source.split(/\r?\n/)) {
    const match = /^library\s+([A-Za-z_][A-Za-z0-9_]*)$/.exec(stripLineComment(line));
    if (match) return match[1];
  }
  return '';
}

function importNames(source) {
  const names = [];
  for (const line of source.split(/\r?\n/)) {
    const match = /^import\s+([A-Za-z_][A-Za-z0-9_]*)$/.exec(stripLineComment(line));
    if (match) names.push(match[1]);
  }
  return names;
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  const discovered = await collectPxs(sceneRoot);
  const files = options.all ? discovered : options.requested;
  if (!files.length) {
    throw new UsageError('usage: node engine/scripts/preflight.mjs [--all | file.pxs ...] [--times=N]');
  }

  const pf = await loadPixelFoundry(new URL('../pkg/pixel_foundry.wasm', import.meta.url));
  const libraryByName = new Map();
  const libraryByPath = new Map();
  const handles = new Map();
  const libraryOrder = [];
  let checked = 0;
  let checkedScenes = 0;
  let sceneRuns = 0;
  let elapsedMs = 0;

  const ensureLibrary = async (file, stack = []) => {
    if (handles.has(file)) return handles.get(file);
    if (stack.includes(file)) throw new Error(`cyclic library import: ${[...stack, file].join(' -> ')}`);
    const source = libraryByPath.get(file) ?? await readFile(file, 'utf8');
    const dependencies = [];
    for (const name of importNames(source)) {
      const dependency = libraryByName.get(name);
      if (!dependency) throw new Error(`unknown library '${name}' imported by ${relative(repoRoot, file)}`);
      dependencies.push(await ensureLibrary(dependency, [...stack, file]));
    }
    const handle = pf.dsl.loadLibrary(source, { libraries: dependencies });
    if (!handle) throw new Error(`${relative(repoRoot, file)}:\n${pf.dsl.error()}`);
    handles.set(file, handle);
    libraryOrder.push(handle);
    return handle;
  };

  const renderScene = (file, source, libraries, sceneIndex, timeMs) => {
    let handle = 0;
    try {
      handle = pf.dsl.load(source, { sceneIndex, libraries });
      if (!handle) throw new Error(`${relative(repoRoot, file)} scene ${sceneIndex}:\n${pf.dsl.error()}`);
      if (!pf.dsl.render(handle, timeMs)) {
        throw new Error(`${relative(repoRoot, file)} scene ${sceneIndex}: render failed`);
      }
    } finally {
      if (handle) pf.dsl.destroy(handle);
    }
  };

  try {
    for (const file of discovered) {
      const source = await readFile(file, 'utf8');
      const name = libraryName(source);
      if (name) {
        if (libraryByName.has(name) && libraryByName.get(name) !== file) {
          throw new Error(`duplicate library '${name}': ${libraryByName.get(name)} and ${file}`);
        }
        libraryByName.set(name, file);
        libraryByPath.set(file, source);
      }
    }

    for (const file of files) {
      const started = performance.now();
      const source = await readFile(file, 'utf8');
      if (libraryName(source)) {
        await ensureLibrary(file);
        console.log(`OK library ${relative(repoRoot, file)}`);
      } else {
        const libraries = [];
        for (const name of importNames(source)) {
          const dependency = libraryByName.get(name);
          if (!dependency) throw new Error(`unknown library '${name}' imported by ${relative(repoRoot, file)}`);
          libraries.push(await ensureLibrary(dependency, [file]));
        }
        const count = pf.dsl.sceneCount(source);
        if (count > 0) {
          for (let sceneIndex = 0; sceneIndex < count; sceneIndex++) {
            for (let repeat = 0; repeat < options.times; repeat++) {
              renderScene(file, source, libraries, sceneIndex, repeat * 1000);
              sceneRuns += 1;
            }
            checkedScenes += 1;
          }
          console.log(`OK scene   ${relative(repoRoot, file)} (${count} scene${count === 1 ? '' : 's'})`);
        } else {
          // sceneCount returns 0 on parse failure; load once to surface the
          // original line:col diagnostic from the compiler.
          for (let repeat = 0; repeat < options.times; repeat++) {
            renderScene(file, source, libraries, 0, repeat * 1000);
            sceneRuns += 1;
          }
          checkedScenes += 1;
          console.log(`OK scene   ${relative(repoRoot, file)} (1 scene)`);
        }
      }
      checked += 1;
      elapsedMs += performance.now() - started;
    }

    if (options.times === 1) {
      console.log(`preflight OK: ${checked} .pxs files, ${checkedScenes} scenes, ${handles.size} libraries`);
    } else {
      console.log(`preflight OK: ${checked} .pxs files, ${checkedScenes} scenes, ${sceneRuns} scene runs, ${handles.size} libraries (${options.times} repeats, ${elapsedMs.toFixed(1)} ms)`);
    }
  } finally {
    // Libraries are released dependents-first, including partially-built
    // dependency chains when a later file fails.
    for (let i = libraryOrder.length - 1; i >= 0; i--) {
      pf.dsl.destroyLibrary(libraryOrder[i]);
    }
  }
}

main().catch((err) => {
  if (err instanceof UsageError) {
    console.error(err.message);
    process.exitCode = 2;
  } else {
    console.error(err && err.stack ? err.stack : String(err));
    process.exitCode = 1;
  }
});
