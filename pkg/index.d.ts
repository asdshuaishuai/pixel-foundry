// Type declarations for pixel-foundry-wasm (pkg/index.js).

export type Color = number;

/** Pack RGBA (0..255) into the engine's 0xAABBGGRR word. */
export const rgba: (r: number, g: number, b: number, a?: number) => Color;

export type SurfaceName =
  | 'scene'
  | 'lab'
  | 'tokens'
  | 'forge'
  | 'rig'
  | 'blend'
  | 'pattern'
  | 'snapshot'
  | 'timeline'
  | 'studio'
  | 'gallery'
  | 'orrery'
  | 'physics'
  | 'atmosphere'
  | 'solar'
  | 'city'
  | 'blackhole'
  | 'canvas';

export interface SurfaceSize {
  width: number;
  height: number;
}

export interface StackSize {
  width: number;
  height: number;
  count: number;
}

export interface SpriteDrawOptions {
  scale?: number;
  flipX?: boolean;
  flipY?: boolean;
}

export interface StackDrawOptions {
  x?: number;
  y?: number;
  yaw?: number;
  squash?: number;
  spacing?: number;
  scale?: number;
  swayX?: number;
  swayPhase?: number;
}

export interface StackTiltOptions extends StackDrawOptions {
  pitch?: number;
  roll?: number;
}

export interface StackRevealOptions extends StackDrawOptions {
  reveal?: number;
  blend?: number;
}

export interface StackLitOptions extends StackDrawOptions {
  lightX?: number;
  lightY?: number;
  lightZ?: number;
  ambient?: number;
}

export interface StackOutlinedOptions extends StackTiltOptions {
  outlineColor?: Color;
}

export interface AnimState {
  frameCount: number;
  index: number;
  frameTime: number;
  totalDuration: number;
  playing: boolean;
  done: boolean;
  loopMode: number;
}

/** Fixed 256x256 canvas facade (legacy convenience API). */
export interface CanvasApi {
  clear(color?: Color): CanvasApi;
  setPixel(x: number, y: number, color: Color): CanvasApi;
  fillRect(x: number, y: number, w: number, h: number, color: Color): CanvasApi;
  line(x0: number, y0: number, x1: number, y1: number, color: Color, thickness?: number): CanvasApi;
  strokeRect(x: number, y: number, w: number, h: number, color: Color, thickness?: number): CanvasApi;
  circle(cx: number, cy: number, r: number, color: Color, fill?: boolean): CanvasApi;
  ellipse(cx: number, cy: number, rx: number, ry: number, color: Color, fill?: boolean): CanvasApi;
  ditherRect(x: number, y: number, w: number, h: number, color: Color, level?: number): CanvasApi;
  polygon(points: number[], color: Color, fill?: boolean): CanvasApi;
  floodFill(x: number, y: number, color: Color): CanvasApi;
  text(x: number, y: number, text: string, color: Color, scale?: number): CanvasApi;
  textWidth(text: string, scale?: number): number;
  blend(color: Color, dst: Color): Color;
}

export interface SurfaceSdk {
  create(width: number, height: number): number;
  destroy(handle: number): void;
  width(handle: number): number;
  height(handle: number): number;
  size(handle: number): SurfaceSize;
  pixels(handle: number): Uint8ClampedArray;
  imageData(handle: number): ImageData;
  setClip(handle: number, x: number, y: number, w: number, h: number): number;
  resetClip(handle: number): number;
  clear(handle: number, color: Color): number;
  getPixel(handle: number, x: number, y: number): Color;
  setPixel(handle: number, x: number, y: number, color: Color): number;
  setPixelMode(handle: number, x: number, y: number, color: Color, mode: number): number;
  fillRect(handle: number, x: number, y: number, w: number, h: number, color: Color): number;
  fillRectMode(handle: number, x: number, y: number, w: number, h: number, color: Color, mode: number): number;
  strokeRect(handle: number, x: number, y: number, w: number, h: number, color: Color, thickness?: number): number;
  line(handle: number, x0: number, y0: number, x1: number, y1: number, color: Color, thickness?: number): number;
  circle(handle: number, cx: number, cy: number, r: number, color: Color, fill?: boolean): number;
  ellipse(handle: number, cx: number, cy: number, rx: number, ry: number, color: Color, fill?: boolean): number;
  ditherRect(handle: number, x: number, y: number, w: number, h: number, color: Color, level?: number): number;
  floodFill(handle: number, x: number, y: number, color: Color): number;
  outline(handle: number, color: Color): number;
  blitMode(dstHandle: number, srcHandle: number, x: number, y: number, mode?: number): number;
  polygon(handle: number, points: number[], color: Color, fill?: boolean): number;
}

export interface SpriteSdk {
  create(width: number, height: number): number;
  fromSurface(surfaceHandle: number): number;
  destroy(handle: number): void;
  width(handle: number): number;
  height(handle: number): number;
  size(handle: number): SurfaceSize;
  pixels(handle: number): Int32Array;
  setPixel(handle: number, x: number, y: number, color: Color): number;
  getPixel(handle: number, x: number, y: number): Color;
  draw(surfaceHandle: number, spriteHandle: number, x: number, y: number, options?: SpriteDrawOptions): number;
  sheetFrame(sheetHandle: number, frameWidth: number, frameHeight: number, index?: number): number;
}

export interface AnimSdk {
  create(durations: number[], loopMode?: number): number;
  createEqual(frameCount: number, fps?: number, loopMode?: number): number;
  destroy(handle: number): void;
  frameCount(handle: number): number;
  totalDuration(handle: number): number;
  index(handle: number): number;
  frameTime(handle: number): number;
  playing(handle: number): boolean;
  done(handle: number): boolean;
  loopMode(handle: number): number;
  advance(handle: number, dt: number): number;
  play(handle: number): number;
  pause(handle: number): number;
  reset(handle: number): number;
  step(handle: number, delta?: number): number;
  setSpeed(handle: number, speed: number): number;
  setLoopMode(handle: number, mode: number): number;
  indexAt(handle: number, time: number): number;
  state(handle: number): AnimState;
}

export interface StackSdk {
  create(width: number, height: number, count: number): number;
  destroy(handle: number): void;
  width(handle: number): number;
  height(handle: number): number;
  count(handle: number): number;
  size(handle: number): StackSize;
  pixels(handle: number): Int32Array;
  set(handle: number, z: number, x: number, y: number, color: Color): number;
  get(handle: number, z: number, x: number, y: number): Color;
  sliceEllipse(handle: number, z: number, cx: number, cy: number, rx: number, ry: number, color: Color): number;
  buildNormals(handle: number): number;
  setEmissive(handle: number, z: number, x: number, y: number, strength: number): number;
  getEmissive(handle: number, z: number, x: number, y: number): number;
  getNormal(handle: number, z: number, x: number, y: number): Color;
  draw(surfaceHandle: number, stackHandle: number, options?: StackDrawOptions): number;
  drawTilt(surfaceHandle: number, stackHandle: number, options?: StackTiltOptions): number;
  drawReveal(surfaceHandle: number, stackHandle: number, options?: StackRevealOptions): number;
  drawLit(surfaceHandle: number, stackHandle: number, options?: StackLitOptions): number;
  drawOutlined(surfaceHandle: number, scratchHandle: number, stackHandle: number, options?: StackOutlinedOptions): number;
  drawTiltOutlined(surfaceHandle: number, scratchHandle: number, stackHandle: number, options?: StackOutlinedOptions): number;
  carveFourViews(topHandle: number, sideHandle: number, frontHandle: number, backHandle: number): number;
}

export interface ClipSdk {
  create(stackHandles: number[], durations: number[], loopMode?: number): number;
  destroy(handle: number): void;
  frameCount(handle: number): number;
  indexAt(handle: number, time: number): number;
  draw(surfaceHandle: number, clipHandle: number, time: number, options?: StackTiltOptions): number;
}

export interface PixelFoundry {
  raw: WebAssembly.Exports;
  memory: WebAssembly.Memory;
  version: string;
  /** Render the demo surfaces for a timestamp in milliseconds. */
  render(timeMs: number): PixelFoundry;
  /** Render all native pixel-3D capability sample surfaces (studio … blackhole). */
  renderShowcase(timeMs: number): PixelFoundry;
  /** RGBA byte view over wasm linear memory for a named surface. */
  pixels(name: SurfaceName): Uint8ClampedArray;
  /** ImageData view over a named surface (browser only). */
  imageData(name: SurfaceName): ImageData;
  size(name: SurfaceName): SurfaceSize;
  canvas: CanvasApi;
  surface: SurfaceSdk;
  sprite: SpriteSdk;
  anim: AnimSdk;
  stack: StackSdk;
  clip: ClipSdk;
}

export function loadPixelFoundry(source?: string | URL | ArrayBuffer | ArrayBufferView): Promise<PixelFoundry>;
export default loadPixelFoundry;
