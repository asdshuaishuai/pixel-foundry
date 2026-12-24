// Source-level contract for the consolidated gallery: cards and canvases are
// generated from the flat manifest, while controllers remain limited to the
// public pf.dsl API and PFPxsApp lifecycle.
import assert from 'node:assert/strict';
import { access, readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadPxsManifest, validatePxsManifest } from './pxs-manifest-contract.mjs';

const demoDir = resolve(dirname(fileURLToPath(import.meta.url)), '../../demo');
const readDemo = (name) => readFile(resolve(demoDir, name), 'utf8');
const removedGlobals = ['PFArtApp', 'PFCreatureApp', 'PFVfxApp', 'PFDslApp'];
const removedFiles = ['art-app.js', 'creature-app.js', 'vfx-app.js', 'dsl-app.js'];
const removedFacade = /\b(?:pf|__pfUnifiedEngine)\.(?!dsl\b)[A-Za-z_$][\w$]*/;
const rawPackageReference = /pixel-foundry-wasm|loadRawPixelFoundry/;
const legacyHtmlId = /\b(?:id|aria-controls|aria-labelledby)\s*=\s*["'](?:tab-|panel-)/;
const legacyDomLookup = /\b(?:getElementById|querySelector|querySelectorAll)\(\s*["'][^"']*(?:tab-|panel-)/;
const legacyIdLiteral = /["'#](?:tab-|panel-)/;

for (const file of removedFiles) {
  await assert.rejects(access(resolve(demoDir, file)), { code: 'ENOENT' }, `${file} must stay deleted`);
}

const html = await readDemo('index.html');
const manifest = await loadPxsManifest(demoDir);
const { scenes } = await validatePxsManifest(manifest, demoDir);
assert.equal(scenes.length, 73, 'demo gallery must expose exactly 73 cards');
assert.equal(/<canvas\b/i.test(html), false, 'demo/index.html must stay a minimal shell without hardcoded canvases');
assert.equal(legacyHtmlId.test(html), false, 'demo/index.html still contains legacy tab-*/panel-* IDs');

const scriptSources = [
  ...[...html.matchAll(/<script\b[^>]*\bsrc=["']([^"']+)["']/gi)].map((match) => match[1]),
  ...[...html.matchAll(/\bloadScript\(\s*['"]([^'"]+)['"]/g)].map((match) => match[1]),
  ...[...html.matchAll(/\bscript\.src\s*=\s*['"]([^'"]+)['"]/g)].map((match) => match[1]),
];
assert.ok(scriptSources.length > 0, 'demo/index.html must load the gallery scripts');
const scriptFiles = [];
for (const source of scriptSources) {
  if (/^(?:https?:)?\/\//.test(source)) continue;
  const path = source.split(/[?#]/, 1)[0].replace(/^\.\//, '');
  await access(resolve(demoDir, path));
  if (path.endsWith('.js') && !scriptFiles.includes(path)) scriptFiles.push(path);
}

const sources = new Map([['index.html', html]]);
for (const file of scriptFiles) sources.set(file, await readDemo(file));
for (const required of ['pf-boot.js', 'pxs-manifest.js', 'pxs-app.js', 'unified-app.js']) {
  assert.ok(sources.has(required), `demo/index.html must load ${required}`);
}

for (const [file, source] of sources) {
  assert.equal(rawPackageReference.test(source), false, `${file}: demo must use the public DSL package`);
  assert.equal(legacyIdLiteral.test(source), false, `${file}: legacy tab-*/panel-* ID reference remains`);
  assert.equal(legacyDomLookup.test(source), false, `${file}: legacy tab-*/panel-* DOM lookup remains`);
  for (const global of removedGlobals) {
    assert.equal(source.includes(global), false, `${file}: deleted controller ${global} is still referenced`);
  }
  for (const legacyFile of removedFiles) {
    assert.equal(source.includes(legacyFile), false, `${file}: deleted controller ${legacyFile} is still referenced`);
  }
  if (file.endsWith('.js') && !['pf-boot.js', 'pxs-manifest.js'].includes(file)) {
    assert.equal(removedFacade.test(source), false, `${file}: removed public facade reference`);
    assert.equal(source.includes('loadPixelFoundry'), false, `${file}: controllers receive pf from PFPxsApp/bootstrap`);
  }
}

const pxsApp = sources.get('pxs-app.js');
assert.match(pxsApp, /window\.PFPxsApp\s*=/);
assert.match(pxsApp, /pf\.dsl\.load\(/);
assert.match(pxsApp, /pf\.dsl\.render\(/);
assert.match(pxsApp, /pf\.dsl\.destroy\(/);
const unifiedApp = sources.get('unified-app.js');
assert.match(unifiedApp, /window\.PFPxsApp\.create\(/);
assert.match(unifiedApp, /controller\.destroy\(/);
assert.match(unifiedApp, /manifest\.scenes/);

const gallerySources = [...sources.entries()]
  .filter(([file, source]) => file.endsWith('.js') && file !== 'pxs-manifest.js' && source.includes('manifest.scenes'));
assert.ok(gallerySources.length > 0, 'gallery DOM generation must iterate manifest.scenes');
assert.ok(
  gallerySources.some(([, source]) => /(?:document\.createElement|element)\(\s*['"]canvas['"]\s*\)/.test(source)),
  'gallery must create card canvases from the flat manifest',
);
assert.ok(
  gallerySources.some(([, source]) => /canvas\.id\s*=\s*definition\.canvas/.test(source)),
  'gallery must bind each generated canvas to its manifest canvas ID',
);
assert.ok(
  gallerySources.some(([, source]) => /(?:appendChild|append)\s*\(/.test(source)),
  'gallery must attach generated cards to the DOM',
);

console.log('DEMO SOURCE CONTRACT OK: 73 manifest-generated cards; pf.dsl/PFPxsApp only; legacy tabs, panels, facades, and controllers are absent');
