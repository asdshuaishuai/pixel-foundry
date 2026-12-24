// Snapshot/check source ownership without touching build outputs or the three
// orchestrator-owned golden/manifest files. Allow ids are repo-relative paths;
// a trailing slash allows a directory tree.
import { createHash } from 'node:crypto';
import { lstat, readdir, readFile, readlink, writeFile } from 'node:fs/promises';
import { dirname, isAbsolute, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const SCHEMA = 'pixel-foundry.vfx-file-guard.v1';
const EXCLUDED_FILES = new Set([
  'pkg/pixel_foundry.wasm',
  'pkg/pixel_foundry.wasm.sha256',
  'wasm-pkg/pixel_foundry.wasm',
  'wasm-pkg/pixel_foundry.wasm.sha256',
  'pkg.generated.mbti',
  'scripts/vfx-golden.json',
  'scripts/vfx-raw-golden.json',
  'scripts/vfx-change-manifest.json',
  'scripts/vfx-raw-manifest.json',
]);
const EXCLUDED_DIRS = new Set(['_build', '.git', 'node_modules']);
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

function parseArgs(args) {
  let snapshot = null;
  let check = null;
  let allow = [];
  for (let index = 0; index < args.length; index++) {
    const arg = args[index];
    const readOption = (name) => {
      if (arg === name) {
        const value = args[++index];
        if (!value || value.startsWith('--')) throw new Error(`${name} requires a value`);
        return value;
      }
      const prefix = `${name}=`;
      if (arg.startsWith(prefix)) {
        const value = arg.slice(prefix.length);
        if (!value) throw new Error(`${name} requires a value`);
        return value;
      }
      return null;
    };
    const snapshotValue = readOption('--snapshot');
    if (snapshotValue !== null) {
      if (snapshot !== null) throw new Error('--snapshot may only be supplied once');
      snapshot = snapshotValue;
      continue;
    }
    const checkValue = readOption('--check');
    if (checkValue !== null) {
      if (check !== null) throw new Error('--check may only be supplied once');
      check = checkValue;
      continue;
    }
    const allowValue = readOption('--allow');
    if (allowValue !== null) {
      allow = allowValue.split(',').map((part) => part.trim()).filter(Boolean);
      continue;
    }
    throw new Error(`unknown argument: ${arg}`);
  }
  if ((snapshot === null) === (check === null)) {
    throw new Error('usage: vfx-file-guard.mjs --snapshot <json> | --check <json> [--allow <ids>]');
  }
  if (snapshot !== null && allow.length) throw new Error('--allow is only valid with --check');
  for (const id of allow) {
    const normalized = id.replaceAll('\\', '/').replace(/^\.\//, '').replace(/\/+$/, '');
    if (!normalized || isAbsolute(id) || normalized.split('/').includes('..')) {
      throw new Error(`--allow ids must be safe repo-relative paths: ${id}`);
    }
  }
  return { snapshot, check, allow: allow.map((id) => id.replaceAll('\\', '/').replace(/^\.\//, '').replace(/\/+$/, '')) };
}

const isExcluded = (path, snapshotPath) => {
  const normalized = path.split(sep).join('/');
  if (normalized === snapshotPath) return true;
  if (EXCLUDED_FILES.has(normalized)) return true;
  return normalized.split('/').some((part) => EXCLUDED_DIRS.has(part));
};

async function walk(dir, snapshotPath, output = []) {
  const entries = await readdir(dir, { withFileTypes: true });
  entries.sort((left, right) => left.name.localeCompare(right.name));
  for (const entry of entries) {
    const path = join(dir, entry.name);
    const repoPath = relative(root, path).split(sep).join('/');
    if (isExcluded(repoPath, snapshotPath) || EXCLUDED_DIRS.has(entry.name)) continue;
    if (entry.isDirectory()) await walk(path, snapshotPath, output);
    else if (entry.isFile()) {
      const bytes = await readFile(path);
      output.push([repoPath, sha256(bytes)]);
    } else if (entry.isSymbolicLink()) {
      output.push([repoPath, sha256(`symlink:${await readlink(path)}`)]);
    }
  }
  return output;
}

async function snapshotFiles(snapshotPath) {
  const normalizedSnapshot = snapshotPath ? relative(root, resolve(snapshotPath)).split(sep).join('/') : '';
  const files = await walk(root, normalizedSnapshot);
  return {
    schema: SCHEMA,
    hashAlgorithm: 'sha256',
    root: '.',
    exclusions: {
      directories: [...EXCLUDED_DIRS].sort(),
      files: [...EXCLUDED_FILES].sort(),
      snapshotPath: normalizedSnapshot || null,
    },
    fileCount: files.length,
    files: Object.fromEntries(files),
  };
}

const allowed = (path, ids) => ids.some((id) => path === id || path.startsWith(`${id}/`));

async function main() {
  const options = parseArgs(process.argv.slice(2));
  if (options.snapshot) {
    const snapshot = await snapshotFiles(options.snapshot);
    await writeFile(options.snapshot, `${JSON.stringify(snapshot, null, 2)}\n`);
    console.log(`FILE GUARD SNAPSHOT: ${snapshot.fileCount} files, ${options.snapshot}`);
    return;
  }
  const snapshot = JSON.parse(await readFile(options.check, 'utf8'));
  if (snapshot?.schema !== SCHEMA || snapshot.hashAlgorithm !== 'sha256' || !snapshot.files ||
      typeof snapshot.files !== 'object' || Array.isArray(snapshot.files)) {
    throw new Error(`invalid file guard snapshot schema: ${SCHEMA}`);
  }
  const current = await snapshotFiles(options.check);
  const before = snapshot.files;
  const after = current.files;
  const paths = [...new Set([...Object.keys(before), ...Object.keys(after)])].sort();
  const unallowed = [];
  const permitted = [];
  for (const path of paths) {
    if (before[path] === after[path]) continue;
    const change = before[path] === undefined ? 'added' : after[path] === undefined ? 'deleted' : 'modified';
    const line = `${change} ${path}`;
    if (allowed(path, options.allow)) permitted.push(line);
    else unallowed.push(line);
  }
  for (const line of permitted) console.log(`FILE GUARD ALLOWED: ${line}`);
  if (unallowed.length) {
    for (const line of unallowed) console.error(`FILE GUARD UNALLOWED: ${line}`);
    throw new Error(`${unallowed.length} out-of-scope file changes; save a new snapshot only after explicit review`);
  }
  console.log(`FILE GUARD OK: ${current.fileCount} files, ${permitted.length} allowed changes`);
}

main().catch((error) => {
  console.error(`FILE GUARD FAILED: ${error && error.message ? error.message : String(error)}`);
  process.exitCode = 1;
});
