// Generate or verify the explicit raw WebAssembly ABI in wasm-pkg/raw.d.ts.
// Also verifies the build SHA sidecar. Run with --write after an intentional
// MoonBit ABI change; the default mode only reads source/interface/WASM artifacts
// and never invokes a build.
import { createHash } from 'node:crypto';
import { readFile, readdir, rename, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repoRoot = resolve(root, '..');
const declarationsPath = join(root, 'wasm-pkg', 'raw.d.ts');
const startMarker = '// <raw-abi:start>';
const endMarker = '// <raw-abi:end>';
const args = process.argv.slice(2);
const write = args.includes('--write');
if (args.some((arg) => arg !== '--write')) throw new Error('usage: node engine/scripts/check-raw-abi.mjs [--write]');

const typeScriptType = (moonbitType, label) => {
  if (moonbitType === 'Int32' || moonbitType === 'Double') return 'number';
  if (moonbitType === 'Unit') return 'void';
  if (/^FixedArray\[(?:Byte|Int32|Double)\]$/.test(moonbitType)) return 'number';
  throw new Error(`${label}: unsupported raw ABI type ${moonbitType}`);
};

const parseParameters = (parameters, label) => parameters
  .split(',')
  .map((parameter) => parameter.trim())
  .filter(Boolean)
  .map((parameter, index) => {
    const colon = parameter.indexOf(':');
    const name = colon < 0 ? `arg${index}` : parameter.slice(0, colon).trim();
    const moonbitType = colon < 0 ? parameter : parameter.slice(colon + 1).trim();
    if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name)) throw new Error(`${label}: invalid parameter name ${name}`);
    return { name, moonbitType, type: typeScriptType(moonbitType, label) };
  });

const sourceFiles = (await readdir(root)).filter((name) => name.endsWith('.mbt')).sort();
const sourceExports = new Map();
for (const file of sourceFiles) {
  const source = await readFile(join(root, file), 'utf8');
  if (source.trimEnd().split(/\r?\n/).length > 500) throw new Error(`${file}: exceeds the 500-line module budget`);
  const pattern = /^[ \t]*#export_name\("([^"]+)"\)\s*pub\s+fn\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(([\s\S]*?)\)\s*->\s*([^\{]+?)\s*\{/gm;
  let match;
  while ((match = pattern.exec(source))) {
    const [, name, moonbitName, parameterText, returnText] = match;
    if (!name.startsWith('pf_')) throw new Error(`${file}: unexpected raw export name ${name}`);
    if (sourceExports.has(name)) throw new Error(`${file}: duplicate raw export ${name}`);
    const returnMoonbitType = returnText.trim();
    sourceExports.set(name, {
      file,
      moonbitName,
      parameters: parseParameters(parameterText, `${file}:${name}`),
      returnMoonbitType,
      returnType: typeScriptType(returnMoonbitType, `${file}:${name}`),
    });
  }
}
if (!sourceExports.size) throw new Error('no #export_name raw functions found');

const interfacePath = join(root, 'pkg.generated.mbti');
const mbti = await readFile(interfacePath, 'utf8');
let mbtiCount = 0;
for (const line of mbti.split(/\r?\n/)) {
  const match = /^pub fn (pf_[A-Za-z0-9_]+)\(([^)]*)\) -> (.+)$/.exec(line);
  if (!match) continue;
  mbtiCount += 1;
  const [, name, parameterText, returnType] = match;
  const source = sourceExports.get(name);
  if (!source) throw new Error(`${interfacePath}: ${name} has no matching #export_name`);
  const parameters = parseParameters(parameterText, `${interfacePath}:${name}`).map((parameter) => parameter.moonbitType);
  const sourceParameters = source.parameters.map((parameter) => parameter.moonbitType);
  if (JSON.stringify(parameters) !== JSON.stringify(sourceParameters) || returnType !== source.returnMoonbitType) {
    throw new Error(`${interfacePath}: ${name} signature differs from #export_name source`);
  }
}

const rawNamesInText = (text) => new Set(text.match(/\bpf_[A-Za-z0-9_]*[A-Za-z0-9]\b/g) || []);
const walkTextFiles = async (dir) => {
  const output = [];
  for (const entry of await readdir(dir, { withFileTypes: true })) {
    if (['.git', '_build', 'node_modules'].includes(entry.name)) continue;
    const path = join(dir, entry.name);
    if (entry.isDirectory()) output.push(...await walkTextFiles(path));
    else if (entry.isFile() && /\.(?:md|js|mjs|html)$/.test(entry.name)) output.push(path);
  }
  return output;
};
const documentedNames = new Set();
for (const file of await walkTextFiles(repoRoot)) {
  for (const name of rawNamesInText(await readFile(file, 'utf8'))) documentedNames.add(name);
}
for (const name of documentedNames) {
  if (!sourceExports.has(name)) throw new Error(`documented/JS raw export ${name} has no matching #export_name`);
}

const wasmPath = join(root, 'wasm-pkg', 'pixel_foundry.wasm');
const publicWasmPath = join(root, 'pkg', 'pixel_foundry.wasm');
const wasmBytes = await readFile(wasmPath);
const publicWasmBytes = await readFile(publicWasmPath);
if (!publicWasmBytes.equals(wasmBytes)) throw new Error(`${publicWasmPath}: public package WASM differs from the raw artifact`);
const wasmSha256 = createHash('sha256').update(wasmBytes).digest('hex');
const shaSidecarPath = join(root, 'wasm-pkg', 'pixel_foundry.wasm.sha256');
const wasmModule = await WebAssembly.compile(wasmBytes);
const wasmImports = WebAssembly.Module.imports(wasmModule);
if (wasmImports.length) throw new Error(`${wasmPath}: expected zero imports, got ${wasmImports.map((entry) => `${entry.module}.${entry.name}`).join(', ')}`);
const actualExports = WebAssembly.Module.exports(wasmModule);
const expectedExports = new Map([['memory', 'memory'], ...Array.from(sourceExports.keys(), (name) => [name, 'function'])]);
for (const entry of actualExports) {
  const expectedKind = expectedExports.get(entry.name);
  if (!expectedKind) throw new Error(`${wasmPath}: unexpected wasm export ${entry.name}`);
  if (entry.kind !== expectedKind) throw new Error(`${wasmPath}: ${entry.name} kind ${entry.kind} != ${expectedKind}`);
  expectedExports.delete(entry.name);
}
if (expectedExports.size) throw new Error(`${wasmPath}: missing wasm exports: ${Array.from(expectedExports.keys()).join(', ')}`);

const sidecarText = `${wasmSha256}  pixel_foundry.wasm\n`;
if (write) {
  const temporary = `${shaSidecarPath}.tmp-${process.pid}-${Date.now()}`;
  await writeFile(temporary, sidecarText, { flag: 'wx' });
  await rename(temporary, shaSidecarPath);
} else {
  const shaSidecar = (await readFile(shaSidecarPath, 'utf8')).trim();
  const sidecarMatch = /^([a-f0-9]{64})\s+\*?pixel_foundry\.wasm$/.exec(shaSidecar);
  if (!sidecarMatch || sidecarMatch[1] !== wasmSha256) {
    throw new Error(`${shaSidecarPath}: artifact SHA sidecar is missing or does not match ${wasmPath}`);
  }
}

const renderBlock = () => {
  const lines = [
    startMarker,
    '/**',
    ' * Raw WebAssembly ABI generated by engine/scripts/check-raw-abi.mjs.',
    ' * FixedArray exports are byte addresses into PixelFoundry.memory, represented as numbers.',
    ' */',
    'export interface PixelFoundryRaw {',
    '  readonly memory: WebAssembly.Memory;',
  ];
  for (const name of Array.from(sourceExports.keys()).sort()) {
    const entry = sourceExports.get(name);
    const parameters = entry.parameters.map((parameter) => `${parameter.name}: ${parameter.type}`).join(', ');
    lines.push(`  ${name}(${parameters}): ${entry.returnType};`);
  }
  lines.push('}', endMarker);
  return lines.join('\n');
};

const generatedBlock = renderBlock();
let declarations = await readFile(declarationsPath, 'utf8');
const start = declarations.indexOf(startMarker);
const end = declarations.indexOf(endMarker);
if (write) {
  if (start >= 0 && end >= 0) {
    declarations = declarations.slice(0, start) + generatedBlock + declarations.slice(end + endMarker.length);
  } else {
    throw new Error(`${declarationsPath}: raw ABI markers missing; cannot safely regenerate the dedicated raw declaration file`);
  }
  await writeFile(declarationsPath, declarations);
} else {
  if (start < 0 || end < 0) throw new Error(`${declarationsPath}: raw ABI markers missing; run with --write`);
  const currentBlock = declarations.slice(start, end + endMarker.length);
  if (currentBlock !== generatedBlock) throw new Error(`${declarationsPath}: raw ABI is stale; run node engine/scripts/check-raw-abi.mjs --write`);
}

console.log(`raw ABI OK: ${sourceExports.size} functions, 1 memory export, ${mbtiCount} .mbti signatures, ${documentedNames.size} documented/JS names, artifact SHA ${wasmSha256}`);
