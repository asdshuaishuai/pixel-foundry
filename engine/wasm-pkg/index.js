// Raw Pixel Foundry WebAssembly loader. This package intentionally exposes no
// high-level rendering facades; use the pixel-foundry package for the .pxs DSL.
const isLocalPath = (source) => {
  if (source instanceof URL) return source.protocol === 'file:';
  if (typeof source !== 'string') return false;
  if (/^file:/i.test(source)) return true;
  if (/^[A-Za-z]:[\\/]/.test(source)) return true;
  return !/^[A-Za-z][A-Za-z0-9+.-]*:/.test(source);
};

const readLocalBytes = async (source) => {
  const { readFile } = await import('node:fs/promises');
  const { fileURLToPath } = await import('node:url');
  let path = source;
  if (source instanceof URL || /^file:/i.test(source)) path = fileURLToPath(source instanceof URL ? source : new URL(source));
  const bytes = await readFile(path);
  return bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
};

const fetchBytes = async (source) => {
  if (source instanceof ArrayBuffer) return source;
  if (ArrayBuffer.isView(source)) return source.buffer.slice(source.byteOffset, source.byteOffset + source.byteLength);
  if (isLocalPath(source)) return readLocalBytes(source);
  if (typeof fetch === 'function') {
    const response = await fetch(source);
    if (!response.ok) throw new Error(`WASM HTTP ${response.status}`);
    return response.arrayBuffer();
  }
  throw new Error('pass an ArrayBuffer to loadRawPixelFoundry in this environment');
};

export async function loadRawPixelFoundry(source = new URL('./pixel_foundry.wasm', import.meta.url)) {
  const bytes = await fetchBytes(source);
  const { instance } = await WebAssembly.instantiate(bytes, {});
  if (!(instance.exports.memory instanceof WebAssembly.Memory)) {
    throw new Error('incompatible wasm: missing WebAssembly.Memory export "memory"');
  }
  return {
    raw: instance.exports,
    memory: instance.exports.memory,
    version: '0.2.0',
  };
}

export default loadRawPixelFoundry;
