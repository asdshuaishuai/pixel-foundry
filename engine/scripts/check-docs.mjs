import { readFile, readdir } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const repoRoot = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const skipped = new Set(['.git', '_build', '_site', 'node_modules', '.commandcode']);
const files = [];

async function walk(dir) {
  for (const entry of await readdir(dir, { withFileTypes: true })) {
    if (skipped.has(entry.name)) continue;
    const path = join(dir, entry.name);
    if (entry.isDirectory()) await walk(path);
    else if (entry.isFile() && entry.name.endsWith('.md')) files.push(path);
  }
}

await walk(repoRoot);
const errors = [];
for (const file of files) {
  const text = await readFile(file, 'utf8');
  if ((text.match(/^```/gm) || []).length % 2 !== 0) errors.push(`${file}: unbalanced code fences`);
  for (const match of text.matchAll(/\[[^\]]*\]\(([^)]+)\)/g)) {
    let target = match[1].trim();
    if (!target || target.startsWith('#') || /^[a-z]+:\/\//i.test(target) || target.startsWith('mailto:')) continue;
    target = target.split('#')[0].split('?')[0];
    if (!target) continue;
    if (!(await exists(resolve(dirname(file), target)))) errors.push(`${file}: missing link ${match[1]}`);
  }
}

if (errors.length) {
  for (const error of errors) console.error(error);
  process.exit(1);
}
console.log(`DOCS OK: ${files.length} Markdown files, balanced fences and local links`);

async function exists(path) {
  try {
    await readFile(path);
    return true;
  } catch (error) {
    if (error && error.code === 'EISDIR') return true;
    if (error && error.code === 'ENOENT') return false;
    throw error;
  }
}
