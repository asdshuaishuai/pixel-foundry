export type PixelFoundrySource = string | URL | ArrayBuffer | ArrayBufferView;

export interface SurfaceSize {
  width: number;
  height: number;
}

export type DslParamValue = number | boolean | string;
export type DslParamType = 'number' | 'boolean' | 'enum' | 'string';

export interface DslParamDescriptor {
  name: string;
  type: DslParamType;
  defaultValue: DslParamValue;
  min?: number;
  max?: number;
  step?: number;
  values?: string[];
}

export interface DslSceneDescription {
  name: string;
  size: SurfaceSize;
  params: DslParamDescriptor[];
}

export interface DslLoadOptions {
  library?: number;
  libraries?: number[];
  sceneIndex?: number;
  width?: number;
  height?: number;
}

export interface DslLibraryOptions {
  libraries?: number[];
}

export interface DslSdk {
  loadLibrary(source: PixelFoundrySource, options?: DslLibraryOptions): number;
  destroyLibrary(handle: number): void;
  load(source: PixelFoundrySource, options?: DslLoadOptions): number;
  sceneCount(source: PixelFoundrySource): number;
  describe(handle: number): DslSceneDescription;
  setParams(handle: number, params: Record<string, DslParamValue>): void;
  render(handle: number, timeMs: number): boolean;
  pixels(handle: number): Uint8ClampedArray;
  indices(handle: number): Uint8Array;
  palette(handle: number): Uint32Array;
  paletteCount(handle: number): number;
  uniqueColors(handle: number): number;
  size(handle: number): SurfaceSize;
  imageData(handle: number): ImageData;
  destroy(handle: number): void;
  error(): string;
}

export interface PixelFoundry {
  version: string;
  dsl: DslSdk;
}

export function loadPixelFoundry(source?: PixelFoundrySource): Promise<PixelFoundry>;
export default loadPixelFoundry;
