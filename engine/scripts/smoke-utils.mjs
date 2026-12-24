// Shared assertions and hashing for the focused smoke modules.
export function hashBytes(bytes) {
  let hash = 2166136261 >>> 0;
  for (let i = 0; i < bytes.length; i++) {
    hash ^= bytes[i];
    hash = Math.imul(hash, 16777619) >>> 0;
  }
  return hash.toString(16).padStart(8, '0');
}

export function expectRangeError(label, fn) {
  let error = null;
  try { fn(); } catch (err) { error = err; }
  if (!(error instanceof RangeError)) throw new Error(`${label}: expected RangeError, got ${error}`);
}
