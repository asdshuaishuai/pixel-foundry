import type { PixelFoundryRaw } from './raw.d.ts';

export * from './raw.d.ts';

export interface RawPixelFoundry {
  raw: PixelFoundryRaw;
  memory: WebAssembly.Memory;
  version: string;
}

export function loadRawPixelFoundry(source?: string | URL | ArrayBuffer | ArrayBufferView): Promise<RawPixelFoundry>;
export default loadRawPixelFoundry;
