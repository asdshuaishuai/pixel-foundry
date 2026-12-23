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
  | 'math'
  | 'field'
  | 'warp'
  | 'curve'
  | 'sdf'
  | 'pbr'
  | 'transmittance'
  | 'fourier'
  | 'grammar'
  | 'grid'
  | 'geometry'
  | 'flame'
  | 'hq'
  | 'studio'
  | 'gallery'
  | 'orrery'
  | 'physics'
  | 'atmosphere'
  | 'solar'
  | 'city'
  | 'blackhole'
  | 'canvas'
  | 'creatureStage'
  | 'creaturePipeline'
  | 'creatureMotion'
  | 'creaturePalette'
  | 'creatureAction'
  | 'creatureEffect'
  | 'vfxStage'
  | 'vfxGallery';

export type ArtProfile = 0 | 1 | 2;

/** Static or animated 256x224 indexed keyframe. Variant bits: 0=A/B, 1=ramp4/8, 2=dither off/on, 3=animated. */
export interface ArtApi {
  render(profile?: ArtProfile, variant?: number, timeMs?: number): ArtApi;
  pixels(): Uint8ClampedArray;
  indices(): Uint8Array;
  palette(): Uint32Array;
  size(): SurfaceSize;
  imageData(): ImageData;
}

/** Style bits: 1 = selective outline, 2 = anti-alias ring, 4 = orphan-tone cleanup. */
export type CreatureStyle = number;

/** Options shared by the creature lab entry points. */
export interface CreatureLabOptions {
  creature?: number;
  clip?: number;
  style?: CreatureStyle;
  tones?: number;
}

/** One-shot action options; `timeMs` uses the action's fixed 12 fps clock. */
export interface CreatureActionOptions extends CreatureLabOptions {
  action?: number;
  yaw?: number;
  timeMs?: number;
  scale?: number;
  /** 0 none, 1 burn, 2 frost, 3 poison, 4 shock. */
  status?: number;
  statusIntensity?: number;
}

/** Pure named-event effect options; `timeMs` uses the effect's fixed 30 fps clock. */
export interface CreatureEffectOptions {
  effect?: number;
  timeMs?: number;
  seed?: number;
}

/** Procedural creature: skeleton of tapered capsules -> SDF fields -> 2.5D light -> pixel-art post. */
export interface CreatureApi {
  /** Number of creatures in the built-in roster. */
  count(): number;
  clipCount(creature?: number): number;
  clipMs(creature?: number, clip?: number): number;
  name(creature?: number): string;
  clipName(creature?: number, clip?: number): string;
  /** Render one frame into the shared scratch; `phase` 0..1, `yaw` the turn in degrees (0 faces right, 90 faces the viewer, 180 faces left), `scale` 1..6. */
  frame(options?: CreatureLabOptions & { phase?: number; yaw?: number; scale?: number }): SurfaceSize;
  /** RGBA bytes of the last frame; every opaque pixel equals `palette()[indices()[i]]`. */
  pixels(): Uint8ClampedArray;
  /** Palette index per pixel: `material * 5 + stop`, 255 for empty. */
  indices(): Uint8Array;
  /** Material ramps flattened; index = material * 5 + stop. `tones` is an exact per-material colour budget. */
  palette(): Uint32Array;
  size(): SurfaceSize;
  /** Repaint the stage and pipeline cards; `yaw` in degrees, `timeMs` wall-clock loop time. */
  renderLab(options?: CreatureLabOptions & { yaw?: number; timeMs?: number }): CreatureApi;
  renderSheets(options?: CreatureLabOptions): CreatureApi;
  /** Authored one-shot actions, separate from looping clips. */
  actionCount(): number;
  actionCreature(action?: number): number;
  actionMs(action?: number): number;
  actionName(action?: number): string;
  actionFrame(options?: CreatureActionOptions): SurfaceSize;
  actionPixels(): Uint8ClampedArray;
  actionIndices(): Uint8Array;
  actionPalette(): Uint32Array;
  /** Independent scalar emission buffer, 0..255 per pixel. */
  actionLight(): Uint8Array;
  /** rawTick, poseTick, fxTick, freeze, phase, fxPixels, lightSum, lightPeak, bodyPixels, colors, targetAge, targetPushMilli, targetAngleMilli, targetFlashMilli, targetShiver, targetFxPixels, targetBodyPixels, targetColors. */
  actionDebug(): Int32Array;
  actionSize(): SurfaceSize;
  actionTargetPixels(): Uint8ClampedArray;
  actionTargetIndices(): Uint8Array;
  actionTargetPalette(): Uint32Array;
  actionTargetLight(): Uint8Array;
  actionTargetSize(): SurfaceSize;
  renderActionLab(options?: CreatureActionOptions): CreatureApi;
  /** Authored pure effects, independent of the action and pose clocks. */
  effectCount(): number;
  effectName(effect?: number): string;
  effectDurationMs(effect?: number): number;
  effectFps(effect?: number): number;
  effectEventCount(effect?: number): number;
  effectEventName(effect?: number, event?: number): string;
  effectEventTimeMs(effect?: number, event?: number): number;
  effectFrame(options?: CreatureEffectOptions): SurfaceSize;
  effectPixels(): Uint8ClampedArray;
  effectIndices(): Uint8Array;
  effectPalette(): Uint32Array;
  /** Independent scalar emission buffer, 0..255 per pixel. */
  effectLight(): Uint8Array;
  /** tick, fxPixels, lightSum, lightPeak, uniqueColors, seed. */
  effectDebug(): Int32Array;
  effectSize(): SurfaceSize;
  renderEffectLab(options?: CreatureEffectOptions): CreatureApi;
}

/** Pure procedural VFX frame options. */
export interface VfxOptions {
  effect?: number;
  timeMs?: number;
  seed?: number;
}

/** Native-scale VFX frame options; unsupported 2x families keep the canonical field. */
export interface VfxFrameOptions extends VfxOptions {
  /** 1 = canonical 160x120, 2 = native 320x240 for target-aware effects. */
  scale?: 1 | 2;
}

/** Compiled 244-effect registry with indexed colour, emission and event metadata. */
export interface VfxApi {
  count(): number;
  name(effect?: number): string;
  category(effect?: number): string;
  kind(effect?: number): number;
  variant(effect?: number): number;
  durationMs(effect?: number): number;
  fps(effect?: number): number;
  loop(effect?: number): boolean;
  sourceWidth(effect?: number): number;
  sourceHeight(effect?: number): number;
  eventCount(effect?: number): number;
  eventName(effect?: number, event?: number): string;
  eventTimeMs(effect?: number, event?: number): number;
  /** Render the canonical 1x frame into the shared scratch. */
  frame(options?: VfxOptions): SurfaceSize;
  /** Render a deterministic native-scale frame; 2x may fall back for sprite families. */
  frameAt(options?: VfxFrameOptions): SurfaceSize;
  pixels(): Uint8ClampedArray;
  /** Final colour + alpha + additive-light composite over the VFX stage background. */
  displayPixels(): Uint8ClampedArray;
  /** Raw pre-composite CreatureField.display words; stable until the next successful scratch-frame store. */
  fieldDisplay(): Uint32Array;
  /** Monotonic successful scratch-frame generation; failed renders do not advance it. */
  generation(): number;
  indices(): Uint8Array;
  /** Raw display coverage for the current scratch frame, 0..255 per pixel. */
  coverage(): Uint8Array;
  palette(): Uint32Array;
  /** Independent scalar emission buffer, 0..255 per pixel. */
  light(): Uint8Array;
  /** tick, fxPixels, lightSum, lightPeak, colors, seed, kind, variant, loop, sourceWidth, sourceHeight. */
  debug(): Int32Array;
  size(): SurfaceSize;
  /** 0 = reference-native 5x3 gallery, 1 = magnified 3x3 gallery. Returns gallery height. */
  setClarity(mode?: number): number;
  renderLab(options?: VfxOptions): VfxApi;
  /** Render up to fifteen gallery cards; ids beyond the page capacity are ignored. */
  renderGallery(options?: { ids?: number[]; selected?: number; timeMs?: number; seed?: number }): VfxApi;
}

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

export interface StackOutlinedOptions extends StackDrawOptions {
  outlineColor?: Color;
}

export interface StackTiltOutlinedOptions extends StackTiltOptions {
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
  size(): SurfaceSize;
  pixels(): Uint8ClampedArray;
  imageData(): ImageData;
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
  lineAA(x0: number, y0: number, x1: number, y1: number, color: Color, thickness?: number): CanvasApi;
  polygonAA(points: number[], color: Color, fill?: boolean): CanvasApi;
  bezierAA(points: number[], color: Color, thickness?: number, tolerance?: number): CanvasApi;
  bezierAdaptive(points: number[], color: Color, thickness?: number, tolerance?: number): CanvasApi;
  perlinRect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  simplexRect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  polynomialRect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  polynomialTerrain(x: number, y: number, w: number, h: number, scale: number, seed: number, low: Color, mid: Color, high: Color, peak: Color): CanvasApi;
  marbleRect(x: number, y: number, w: number, h: number, scale: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  woodRect(x: number, y: number, w: number, h: number, scale: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  stoneRect(x: number, y: number, w: number, h: number, scale: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  warpRect(x: number, y: number, w: number, h: number, preset: number, scale: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  dashedPolyline(points: number[], closed: boolean, dash: number, gap: number, phase: number, color: Color, thickness?: number): CanvasApi;
  parabola(a: number, b: number, c: number, x0: number, x1: number, color: Color, thickness?: number): CanvasApi;
  cardioid(cx: number, cy: number, size: number, color: Color, thickness?: number, rotation?: number): CanvasApi;
  rose(cx: number, cy: number, radius: number, petals: number, color: Color, thickness?: number, rotation?: number): CanvasApi;
  bezier(points: number[], color: Color, thickness?: number, steps?: number): CanvasApi;
  bspline(points: number[], color: Color, thickness?: number, steps?: number): CanvasApi;
  fourier(points: number[], terms: number, color: Color, thickness?: number): CanvasApi;
  koch(cx: number, cy: number, size: number, depth: number, color: Color, thickness?: number): CanvasApi;
  mandelbrot(x: number, y: number, w: number, h: number, maxIterations: number, insideColor: Color, outsideColor: Color): CanvasApi;
  lsystem(iterations: number, angle: number, step: number, color: Color, thickness?: number): CanvasApi;
  noiseRect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, colorA: Color, colorB: Color): CanvasApi;
  cloudRect(x: number, y: number, w: number, h: number, scale: number, seed: number, threshold: number, skyColor: Color, cloudColor: Color): CanvasApi;
  terrainRect(x: number, y: number, w: number, h: number, scale: number, seed: number, low: Color, mid: Color, high: Color, peak: Color): CanvasApi;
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
  drawTiltOutlined(surfaceHandle: number, scratchHandle: number, stackHandle: number, options?: StackTiltOutlinedOptions): number;
  drawPbr(surfaceHandle: number, stackHandle: number, options?: StackPbrOptions): number;
  drawPbrOutlined(surfaceHandle: number, scratchHandle: number, stackHandle: number, options?: StackPbrOptions): number;
  drawTransmittance(surfaceHandle: number, stackHandle: number, options?: StackTransmittanceOptions): number;
  drawTransmittanceOutlined(surfaceHandle: number, scratchHandle: number, stackHandle: number, options?: StackTransmittanceOptions): number;
  carveFourViews(topHandle: number, sideHandle: number, frontHandle: number, backHandle: number): number;
}

export interface StackPbrOptions extends StackDrawOptions {
  pitch?: number;
  roll?: number;
  lightX?: number;
  lightY?: number;
  lightZ?: number;
  ambient?: number;
  metallic?: number;
  roughness?: number;
  coat?: number;
  coatRoughness?: number;
  ibl?: number;
  outlineColor?: Color;
}

export interface StackTransmittanceOptions extends StackPbrOptions {
  atlasSize?: number;
  areaSamples?: number;
  areaRadius?: number;
  absorption?: number;
  softShadow?: number;
}

export interface ClipSdk {
  create(stackHandles: number[], durations: number[], loopMode?: number): number;
  destroy(handle: number): void;
  frameCount(handle: number): number;
  indexAt(handle: number, time: number): number;
  draw(surfaceHandle: number, clipHandle: number, time: number, options?: StackTiltOptions): number;
}

export type DslSource = string | ArrayBuffer | ArrayBufferView;

export interface DslLoadOptions {
  width?: number;
  height?: number;
  sceneIndex?: number;
  library?: number;
  libraries?: number[];
}

export interface DslSdk {
  loadLibrary(source: DslSource, options?: { libraries?: number[] }): number;
  destroyLibrary(handle: number): number;
  load(source: DslSource, options?: DslLoadOptions): number;
  sceneCount(source: DslSource): number;
  render(handle: number, timeMs: number): number;
  pixels(handle: number): Uint8ClampedArray;
  imageData(handle: number): ImageData;
  size(handle: number): SurfaceSize;
  destroy(handle: number): number;
  error(): string;
}

export interface WarpSample {
  x: number;
  y: number;
  jacobian: [[number, number], [number, number]];
  normal: { x: number; y: number; z: number };
}

export interface WarpSdk {
  sample(preset: number, x: number, y: number, seed?: number, strength?: number): WarpSample;
}

export interface CurveSdk {
  length(points: number[], closed?: boolean): number;
  resample(points: number[], spacing: number, closed?: boolean): number[];
  simplify(points: number[], tolerance: number, closed?: boolean): number[];
  offset(points: number[], distance: number, closed?: boolean): number[];
  frechet(a: number[], b: number[]): number;
}

export interface SdfAtlasEntry {
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface SdfSdk {
  bake(points: number[], width: number, height: number, padding?: number): number;
  destroy(handle: number): void;
  width(handle: number): number;
  height(handle: number): number;
  data(handle: number): Int32Array;
  sample(handle: number, x: number, y: number): number;
  draw(surfaceHandle: number, handle: number, x: number, y: number, scale?: number, color?: Color, edge?: number, glow?: number): number;
  atlas(handles: number[], padding?: number, maxWidth?: number): number;
  destroyAtlas(handle: number): void;
  atlasWidth(handle: number): number;
  atlasHeight(handle: number): number;
  atlasData(handle: number): Int32Array;
  atlasEntryCount(handle: number): number;
  atlasEntry(handle: number, index: number): SdfAtlasEntry;
  sampleAtlas(handle: number, entryIndex: number, x: number, y: number): number;
}

export interface PbrMaterial {
  metallic?: number;
  roughness?: number;
  coat?: number;
  coatRoughness?: number;
  ibl?: number;
}

export interface PbrSdk {
  shade(base: Color, normal: { x: number; y: number; z: number }, light: { x: number; y: number; z: number }, view: { x: number; y: number; z: number }, material: PbrMaterial, ambient?: number): Color;
}

export interface FourierSdk {
  fft(real: number[], imag?: number[]): { real: number[]; imag: number[] };
  contour(points: number[], terms?: number, samples?: number): number[];
  morph(a: number[], b: number[], t: number, terms?: number, samples?: number): number[];
}

export interface GrammarSdk {
  presetCount(): number;
  generate(preset: number, derivationStep: number, angle?: number, stepLength?: number, seed?: number): number;
  segmentCount(handle: number): number;
  segments(handle: number): number[];
  leafCount(handle: number): number;
  leaves(handle: number): number[];
  destroy(handle: number): void;
}

export interface GridSdk {
  create(width: number, height: number): number;
  fromPolynomial(width: number, height: number, scale?: number, seed?: number): number;
  fromSlice(stackHandle: number, z: number): number;
  destroy(handle: number): void;
  set(handle: number, x: number, y: number, value: number): void;
  remove(handle: number, x: number, y: number): void;
  get(handle: number, x: number, y: number): number;
  valid(handle: number, x: number, y: number): boolean;
  smooth(handle: number, iterations?: number, strength?: number): void;
  cleanup(handle: number): number;
  laplacian(handle: number, x: number, y: number): number;
  curvature(handle: number, x: number, y: number): number;
  data(handle: number): number[];
}

export interface GeometrySdk {
  planeFromPoints(a: number[], b: number[], c: number[]): number[] | null;
  joinPoints(a: number[], b: number[]): number[] | null;
  meetPlanes(a: number[], b: number[]): number[] | null;
  pointPlaneDistance(point: number[], plane: number[]): number;
  frustumContains(eye: number[], target: number[], up: number[], fov: number, aspect: number, near: number, far: number, point: number[]): boolean;
}

export interface FlameSdk {
  render(width: number, height: number, seed?: number, preset?: number, samples?: number): number;
  preview(surfaceHandle: number, x: number, y: number, scale: number, seed?: number, preset?: number, samples?: number): void;
}

export interface HqSdk {
  /** Return a new surface handle scaled 2x/3x/4x with deterministic HQ corner cuts; 0 on invalid input. */
  scale(surfaceHandle: number, factor?: 2 | 3 | 4): number;
}

// <raw-abi:start>
/**
 * Raw WebAssembly ABI generated by engine/scripts/check-raw-abi.mjs.
 * FixedArray exports are byte addresses into PixelFoundry.memory, represented as numbers.
 */
export interface PixelFoundryRaw {
  readonly memory: WebAssembly.Memory;
  pf_anim_advance(handle: number, dt: number): void;
  pf_anim_destroy(handle: number): void;
  pf_anim_done(handle: number): number;
  pf_anim_durations(): number;
  pf_anim_frame_count(handle: number): number;
  pf_anim_frame_time(handle: number): number;
  pf_anim_index(handle: number): number;
  pf_anim_index_at(handle: number, time: number): number;
  pf_anim_loop_mode(handle: number): number;
  pf_anim_new(count: number, loop_mode: number): number;
  pf_anim_new_equal(frame_count: number, fps: number, loop_mode: number): number;
  pf_anim_pause(handle: number): void;
  pf_anim_play(handle: number): void;
  pf_anim_playing(handle: number): number;
  pf_anim_reset(handle: number): void;
  pf_anim_set_loop_mode(handle: number, mode: number): void;
  pf_anim_set_speed(handle: number, speed: number): void;
  pf_anim_step(handle: number, delta: number): void;
  pf_anim_total_duration(handle: number): number;
  pf_art_height(): number;
  pf_art_indices(): number;
  pf_art_palette(): number;
  pf_art_pixels(): number;
  pf_art_render(profile: number, variant: number, time_ms: number): number;
  pf_art_size(): number;
  pf_atmosphere_height(): number;
  pf_atmosphere_pixels(): number;
  pf_atmosphere_size(): number;
  pf_blackhole_height(): number;
  pf_blackhole_pixels(): number;
  pf_blackhole_size(): number;
  pf_blend_height(): number;
  pf_blend_pixels(): number;
  pf_blend_size(): number;
  pf_canvas_bezier(count: number, color: number, thickness: number, steps: number): void;
  pf_canvas_bezier_aa(count: number, color: number, thickness: number, tolerance: number): void;
  pf_canvas_bezier_adaptive(count: number, color: number, thickness: number, tolerance: number): void;
  pf_canvas_blend(color: number, dst: number): number;
  pf_canvas_bspline(count: number, color: number, thickness: number, steps: number): void;
  pf_canvas_cardioid(cx: number, cy: number, size: number, rotation: number, color: number, thickness: number): void;
  pf_canvas_char(x: number, y: number, code: number, color: number, scale: number): number;
  pf_canvas_circle(cx: number, cy: number, r: number, color: number, fill: number): void;
  pf_canvas_clear(color: number): void;
  pf_canvas_cloud_rect(x: number, y: number, w: number, h: number, scale: number, seed: number, threshold: number, sky_color: number, cloud_color: number): void;
  pf_canvas_dashed_polyline(count: number, closed: number, dash: number, gap: number, phase: number, color: number, thickness: number): void;
  pf_canvas_dither_rect(x: number, y: number, w: number, h: number, color: number, level: number): void;
  pf_canvas_ellipse(cx: number, cy: number, rx: number, ry: number, color: number, fill: number): void;
  pf_canvas_fill_rect(x: number, y: number, w: number, h: number, color: number): void;
  pf_canvas_flood_fill(x: number, y: number, color: number): void;
  pf_canvas_fourier(count: number, terms: number, color: number, thickness: number): void;
  pf_canvas_height(): number;
  pf_canvas_koch(cx: number, cy: number, size: number, depth: number, color: number, thickness: number): void;
  pf_canvas_line(x0: number, y0: number, x1: number, y1: number, color: number, thickness: number): void;
  pf_canvas_line_aa(x0: number, y0: number, x1: number, y1: number, color: number, thickness: number): void;
  pf_canvas_lsystem(iterations: number, angle: number, step: number, color: number, thickness: number): void;
  pf_canvas_mandelbrot(x: number, y: number, w: number, h: number, max_iterations: number, inside_color: number, outside_color: number): void;
  pf_canvas_marble_rect(x: number, y: number, w: number, h: number, scale: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_noise_rect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_parabola(a: number, b: number, c: number, x0: number, x1: number, color: number, thickness: number): void;
  pf_canvas_perlin_rect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_pixels(): number;
  pf_canvas_points(): number;
  pf_canvas_polygon(count: number, color: number, fill: number): void;
  pf_canvas_polygon_aa(count: number, color: number, fill: number): void;
  pf_canvas_polynomial_rect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_polynomial_terrain(x: number, y: number, w: number, h: number, scale: number, seed: number, low: number, mid: number, high: number, peak: number): void;
  pf_canvas_rose(cx: number, cy: number, radius: number, petals: number, rotation: number, color: number, thickness: number): void;
  pf_canvas_set_pixel(x: number, y: number, color: number): void;
  pf_canvas_simplex_rect(x: number, y: number, w: number, h: number, scale: number, octaves: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_stone_rect(x: number, y: number, w: number, h: number, scale: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_stroke_rect(x: number, y: number, w: number, h: number, color: number, thickness: number): void;
  pf_canvas_terrain_rect(x: number, y: number, w: number, h: number, scale: number, seed: number, low: number, mid: number, high: number, peak: number): void;
  pf_canvas_warp_rect(x: number, y: number, w: number, h: number, preset: number, scale: number, seed: number, color_a: number, color_b: number): void;
  pf_canvas_width(): number;
  pf_canvas_wood_rect(x: number, y: number, w: number, h: number, scale: number, seed: number, color_a: number, color_b: number): void;
  pf_city_height(): number;
  pf_city_pixels(): number;
  pf_city_size(): number;
  pf_clip_destroy(handle: number): void;
  pf_clip_draw(surface_handle: number, clip_handle: number, time: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number): void;
  pf_clip_frame_count(handle: number): number;
  pf_clip_index_at(handle: number, time: number): number;
  pf_clip_new(count: number, loop_mode: number): number;
  pf_clip_scratch(): number;
  pf_color_rgba(r: number, g: number, b: number, a: number): number;
  pf_creature_action_card_height(): number;
  pf_creature_action_card_pixels(): number;
  pf_creature_action_card_size(): number;
  pf_creature_action_count(): number;
  pf_creature_action_creature(action: number): number;
  pf_creature_action_debug(): number;
  pf_creature_action_frame(creature: number, action: number, time_ms: number, yaw_milli: number, scale: number, style_bits: number, tones: number, status: number, status_intensity_milli: number): number;
  pf_creature_action_height(): number;
  pf_creature_action_indices(): number;
  pf_creature_action_light(): number;
  pf_creature_action_materials(): number;
  pf_creature_action_ms(action: number): number;
  pf_creature_action_name_len(): number;
  pf_creature_action_name_ptr(action: number): number;
  pf_creature_action_palette(): number;
  pf_creature_action_pixels(): number;
  pf_creature_action_render_lab(creature: number, action: number, style_bits: number, tones: number, yaw_milli: number, time_ms: number, status: number, status_intensity_milli: number): number;
  pf_creature_action_target_height(): number;
  pf_creature_action_target_indices(): number;
  pf_creature_action_target_light(): number;
  pf_creature_action_target_materials(): number;
  pf_creature_action_target_palette(): number;
  pf_creature_action_target_pixels(): number;
  pf_creature_action_target_width(): number;
  pf_creature_action_width(): number;
  pf_creature_clip_count(creature: number): number;
  pf_creature_clip_ms(creature: number, clip: number): number;
  pf_creature_clip_name_ptr(creature: number, clip: number): number;
  pf_creature_count(): number;
  pf_creature_effect_card_height(): number;
  pf_creature_effect_card_pixels(): number;
  pf_creature_effect_card_size(): number;
  pf_creature_effect_count(): number;
  pf_creature_effect_debug(): number;
  pf_creature_effect_duration_ms(effect: number): number;
  pf_creature_effect_event_count(effect: number): number;
  pf_creature_effect_event_name_ptr(effect: number, event: number): number;
  pf_creature_effect_event_time_ms(effect: number, event: number): number;
  pf_creature_effect_fps(effect: number): number;
  pf_creature_effect_frame(effect: number, time_ms: number, seed: number): number;
  pf_creature_effect_height(): number;
  pf_creature_effect_indices(): number;
  pf_creature_effect_light(): number;
  pf_creature_effect_materials(): number;
  pf_creature_effect_name_len(): number;
  pf_creature_effect_name_ptr(effect: number): number;
  pf_creature_effect_palette(): number;
  pf_creature_effect_pixels(): number;
  pf_creature_effect_render_lab(effect: number, time_ms: number, seed: number): number;
  pf_creature_effect_width(): number;
  pf_creature_frame(creature: number, clip: number, phase_milli: number, yaw_milli: number, scale: number, style_bits: number, tones: number): number;
  pf_creature_height(): number;
  pf_creature_indices(): number;
  pf_creature_materials(creature: number): number;
  pf_creature_motion_height(): number;
  pf_creature_motion_pixels(): number;
  pf_creature_motion_size(): number;
  pf_creature_name_len(): number;
  pf_creature_name_ptr(creature: number): number;
  pf_creature_palette(): number;
  pf_creature_palette_height(): number;
  pf_creature_palette_pixels(): number;
  pf_creature_palette_size(): number;
  pf_creature_pipeline_height(): number;
  pf_creature_pipeline_pixels(): number;
  pf_creature_pipeline_size(): number;
  pf_creature_pixels(): number;
  pf_creature_render_lab(creature: number, clip: number, style_bits: number, tones: number, yaw_milli: number, time_ms: number): number;
  pf_creature_render_sheets(creature: number, clip: number, style_bits: number, tones: number): number;
  pf_creature_stage_height(): number;
  pf_creature_stage_pixels(): number;
  pf_creature_stage_size(): number;
  pf_creature_width(): number;
  pf_curve_frechet(count_a: number, count_b: number): number;
  pf_curve_height(): number;
  pf_curve_in_ptr(): number;
  pf_curve_length(count: number, closed: number): number;
  pf_curve_offset(count: number, closed: number, distance: number): number;
  pf_curve_out_count(): number;
  pf_curve_out_ptr(): number;
  pf_curve_pixels(): number;
  pf_curve_resample(count: number, closed: number, spacing: number): number;
  pf_curve_simplify(count: number, closed: number, tolerance: number): number;
  pf_curve_size(): number;
  pf_dsl_buffer(): number;
  pf_dsl_buffer_cap(): number;
  pf_dsl_destroy(handle: number): number;
  pf_dsl_error_len(): number;
  pf_dsl_error_ptr(): number;
  pf_dsl_height(handle: number): number;
  pf_dsl_indices(handle: number): number;
  pf_dsl_library_destroy(handle: number): number;
  pf_dsl_library_load(len: number): number;
  pf_dsl_library_load_with_libraries(len: number, count: number): number;
  pf_dsl_library_scratch(): number;
  pf_dsl_load(len: number, width: number, height: number): number;
  pf_dsl_load_at(len: number, scene_index: number, width: number, height: number): number;
  pf_dsl_load_at_with_library(len: number, library_handle: number, scene_index: number, width: number, height: number): number;
  pf_dsl_load_with_libraries(len: number, count: number, scene_index: number, width: number, height: number): number;
  pf_dsl_load_with_library(len: number, library_handle: number, width: number, height: number): number;
  pf_dsl_palette(handle: number): number;
  pf_dsl_palette_count(handle: number): number;
  pf_dsl_pixels(handle: number): number;
  pf_dsl_render(handle: number, time_ms: number): number;
  pf_dsl_scene_count(len: number): number;
  pf_dsl_size(handle: number): number;
  pf_dsl_unique_colors(handle: number): number;
  pf_field_height(): number;
  pf_field_pixels(): number;
  pf_field_size(): number;
  pf_flame_preview(surface_handle: number, x: number, y: number, scale: number, seed: number, preset: number, samples: number): void;
  pf_flame_render(width: number, height: number, seed: number, preset: number, samples: number): number;
  pf_flame_surface_height(): number;
  pf_flame_surface_pixels(): number;
  pf_flame_surface_size(): number;
  pf_forge_height(): number;
  pf_forge_pixels(): number;
  pf_forge_size(): number;
  pf_fourier_contour(count: number, terms: number, samples: number): number;
  pf_fourier_fft(count: number): number;
  pf_fourier_input_ptr(): number;
  pf_fourier_morph(count_a: number, count_b: number, t: number, terms: number, samples: number): number;
  pf_fourier_output_ptr(): number;
  pf_fourier_surface_height(): number;
  pf_fourier_surface_pixels(): number;
  pf_fourier_surface_size(): number;
  pf_gallery_height(): number;
  pf_gallery_pixels(): number;
  pf_gallery_size(): number;
  pf_geometry_frustum_contains(eye_x: number, eye_y: number, eye_z: number, target_x: number, target_y: number, target_z: number, up_x: number, up_y: number, up_z: number, fov: number, aspect: number, near: number, far: number, point_x: number, point_y: number, point_z: number, point_w: number): number;
  pf_geometry_join_points(ax: number, ay: number, az: number, aw: number, bx: number, by: number, bz: number, bw: number): number;
  pf_geometry_meet_planes(ax: number, ay: number, az: number, aw: number, bx: number, by: number, bz: number, bw: number): number;
  pf_geometry_output_ptr(): number;
  pf_geometry_plane_from_points(ax: number, ay: number, az: number, aw: number, bx: number, by: number, bz: number, bw: number, cx: number, cy: number, cz: number, cw: number): number;
  pf_geometry_point_plane_distance(px: number, py: number, pz: number, pw: number, ax: number, ay: number, az: number, aw: number): number;
  pf_geometry_surface_height(): number;
  pf_geometry_surface_pixels(): number;
  pf_geometry_surface_size(): number;
  pf_grammar_destroy(handle: number): void;
  pf_grammar_generate(preset: number, derivation_step: number, angle_degrees: number, step_length: number, seed: number): number;
  pf_grammar_leaf_count(handle: number): number;
  pf_grammar_leaf_ptr(handle: number): number;
  pf_grammar_preset_count(): number;
  pf_grammar_segment_count(handle: number): number;
  pf_grammar_segment_ptr(handle: number): number;
  pf_grammar_surface_height(): number;
  pf_grammar_surface_pixels(): number;
  pf_grammar_surface_size(): number;
  pf_grid_cleanup(handle: number): number;
  pf_grid_curvature(handle: number, x: number, y: number): number;
  pf_grid_data_ptr(handle: number): number;
  pf_grid_destroy(handle: number): void;
  pf_grid_from_polynomial(width: number, height: number, scale: number, seed: number): number;
  pf_grid_from_slice(stack_handle: number, z: number): number;
  pf_grid_get(handle: number, x: number, y: number): number;
  pf_grid_height(handle: number): number;
  pf_grid_laplacian(handle: number, x: number, y: number): number;
  pf_grid_new(width: number, height: number): number;
  pf_grid_remove(handle: number, x: number, y: number): void;
  pf_grid_set(handle: number, x: number, y: number, value: number): void;
  pf_grid_smooth(handle: number, iterations: number, strength: number): void;
  pf_grid_surface_height(): number;
  pf_grid_surface_pixels(): number;
  pf_grid_surface_size(): number;
  pf_grid_valid(handle: number, x: number, y: number): number;
  pf_grid_width(handle: number): number;
  pf_hq_scale(surface_handle: number, factor: number): number;
  pf_hq_surface_height(): number;
  pf_hq_surface_pixels(): number;
  pf_hq_surface_size(): number;
  pf_lab_height(): number;
  pf_lab_pixels(): number;
  pf_lab_size(): number;
  pf_math_height(): number;
  pf_math_pixels(): number;
  pf_math_size(): number;
  pf_orrery_height(): number;
  pf_orrery_pixels(): number;
  pf_orrery_size(): number;
  pf_pattern_height(): number;
  pf_pattern_pixels(): number;
  pf_pattern_size(): number;
  pf_pbr_shade(base: number, nx: number, ny: number, nz: number, light_x: number, light_y: number, light_z: number, view_x: number, view_y: number, view_z: number, metallic: number, roughness: number, coat: number, coat_roughness: number, ibl: number, ambient: number): number;
  pf_pbr_surface_height(): number;
  pf_pbr_surface_pixels(): number;
  pf_pbr_surface_size(): number;
  pf_physics_height(): number;
  pf_physics_pixels(): number;
  pf_physics_size(): number;
  pf_render_all(time_ms: number): void;
  pf_render_flame(time_ms: number): void;
  pf_render_fourier(time_ms: number): void;
  pf_render_geometry(time_ms: number): void;
  pf_render_grammar(time_ms: number): void;
  pf_render_grid(time_ms: number): void;
  pf_render_hq(time_ms: number): void;
  pf_render_pbr(time_ms: number): void;
  pf_render_showcase(time_ms: number): void;
  pf_render_transmittance(time_ms: number): void;
  pf_rig_height(): number;
  pf_rig_pixels(): number;
  pf_rig_size(): number;
  pf_scene_height(): number;
  pf_scene_pixels(): number;
  pf_scene_size(): number;
  pf_sdf_atlas_build(count: number, padding: number, max_width: number): number;
  pf_sdf_atlas_data_ptr(handle: number): number;
  pf_sdf_atlas_destroy(handle: number): void;
  pf_sdf_atlas_entry_count(handle: number): number;
  pf_sdf_atlas_entry_ptr(handle: number, index: number): number;
  pf_sdf_atlas_handles_ptr(): number;
  pf_sdf_atlas_height(handle: number): number;
  pf_sdf_atlas_sample(handle: number, entry_index: number, x: number, y: number): number;
  pf_sdf_atlas_width(handle: number): number;
  pf_sdf_bake(count: number, width: number, height: number, padding: number): number;
  pf_sdf_data_ptr(handle: number): number;
  pf_sdf_destroy(handle: number): void;
  pf_sdf_draw(surface_handle: number, sdf_handle: number, x: number, y: number, scale: number, color: number, edge: number, glow: number): void;
  pf_sdf_height(handle: number): number;
  pf_sdf_sample(handle: number, x: number, y: number): number;
  pf_sdf_surface_height(): number;
  pf_sdf_surface_pixels(): number;
  pf_sdf_surface_size(): number;
  pf_sdf_width(handle: number): number;
  pf_snapshot_height(): number;
  pf_snapshot_pixels(): number;
  pf_snapshot_size(): number;
  pf_solar_height(): number;
  pf_solar_pixels(): number;
  pf_solar_size(): number;
  pf_sprite_destroy(handle: number): void;
  pf_sprite_draw(surface_handle: number, sprite_handle: number, x: number, y: number, scale: number, flip_x: number, flip_y: number): void;
  pf_sprite_from_surface(surface_handle: number): number;
  pf_sprite_get_pixel(handle: number, x: number, y: number): number;
  pf_sprite_height(handle: number): number;
  pf_sprite_new(width: number, height: number): number;
  pf_sprite_pixels(handle: number): number;
  pf_sprite_set_pixel(handle: number, x: number, y: number, color: number): void;
  pf_sprite_sheet_frame(sheet_handle: number, index: number, frame_width: number, frame_height: number): number;
  pf_sprite_width(handle: number): number;
  pf_stack_build_normals(handle: number): void;
  pf_stack_carve_four_views(top_handle: number, side_handle: number, front_handle: number, back_handle: number): number;
  pf_stack_count(handle: number): number;
  pf_stack_destroy(handle: number): void;
  pf_stack_draw(surface_handle: number, stack_handle: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number): void;
  pf_stack_draw_lit(surface_handle: number, stack_handle: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, light_x: number, light_y: number, light_z: number, ambient: number): void;
  pf_stack_draw_outlined(surface_handle: number, scratch_handle: number, stack_handle: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, outline_color: number): void;
  pf_stack_draw_pbr(surface_handle: number, stack_handle: number, x: number, y: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number, light_x: number, light_y: number, light_z: number, ambient: number, metallic: number, roughness: number, coat: number, coat_roughness: number, ibl: number): void;
  pf_stack_draw_pbr_outlined(surface_handle: number, scratch_handle: number, stack_handle: number, x: number, y: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number, light_x: number, light_y: number, light_z: number, ambient: number, metallic: number, roughness: number, coat: number, coat_roughness: number, ibl: number, outline_color: number): void;
  pf_stack_draw_reveal(surface_handle: number, stack_handle: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, reveal: number, blend: number): void;
  pf_stack_draw_tilt(surface_handle: number, stack_handle: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number): void;
  pf_stack_draw_tilt_outlined(surface_handle: number, scratch_handle: number, stack_handle: number, cx: number, cy: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number, outline_color: number): void;
  pf_stack_draw_transmittance(surface_handle: number, stack_handle: number, x: number, y: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number, light_x: number, light_y: number, light_z: number, ambient: number, metallic: number, roughness: number, coat: number, coat_roughness: number, ibl: number, atlas_size: number, area_samples: number, area_radius: number, absorption: number, soft_shadow: number): void;
  pf_stack_draw_transmittance_outlined(surface_handle: number, scratch_handle: number, stack_handle: number, x: number, y: number, yaw: number, squash: number, spacing: number, scale: number, sway_x: number, sway_phase: number, pitch: number, roll: number, light_x: number, light_y: number, light_z: number, ambient: number, metallic: number, roughness: number, coat: number, coat_roughness: number, ibl: number, atlas_size: number, area_samples: number, area_radius: number, absorption: number, soft_shadow: number, outline_color: number): void;
  pf_stack_get(handle: number, z: number, x: number, y: number): number;
  pf_stack_get_emissive(handle: number, z: number, x: number, y: number): number;
  pf_stack_get_normal(handle: number, z: number, x: number, y: number): number;
  pf_stack_height(handle: number): number;
  pf_stack_new(width: number, height: number, count: number): number;
  pf_stack_pixels(handle: number): number;
  pf_stack_set(handle: number, z: number, x: number, y: number, color: number): void;
  pf_stack_set_emissive(handle: number, z: number, x: number, y: number, strength: number): void;
  pf_stack_slice_ellipse(handle: number, z: number, cx: number, cy: number, rx: number, ry: number, color: number): void;
  pf_stack_width(handle: number): number;
  pf_studio_height(): number;
  pf_studio_pixels(): number;
  pf_studio_size(): number;
  pf_surface_blit_mode(dst: number, src: number, x: number, y: number, mode: number): void;
  pf_surface_circle(handle: number, cx: number, cy: number, r: number, color: number, fill: number): void;
  pf_surface_clear(handle: number, color: number): void;
  pf_surface_destroy(handle: number): void;
  pf_surface_dither_rect(handle: number, x: number, y: number, w: number, h: number, color: number, level: number): void;
  pf_surface_ellipse(handle: number, cx: number, cy: number, rx: number, ry: number, color: number, fill: number): void;
  pf_surface_fill_rect(handle: number, x: number, y: number, w: number, h: number, color: number): void;
  pf_surface_fill_rect_mode(handle: number, x: number, y: number, w: number, h: number, color: number, mode: number): void;
  pf_surface_flood_fill(handle: number, x: number, y: number, color: number): void;
  pf_surface_get_pixel(handle: number, x: number, y: number): number;
  pf_surface_height(handle: number): number;
  pf_surface_line(handle: number, x0: number, y0: number, x1: number, y1: number, color: number, thickness: number): void;
  pf_surface_new(width: number, height: number): number;
  pf_surface_outline(handle: number, color: number): void;
  pf_surface_pixels(handle: number): number;
  pf_surface_points(): number;
  pf_surface_polygon(handle: number, count: number, color: number, fill: number): void;
  pf_surface_reset_clip(handle: number): void;
  pf_surface_set_clip(handle: number, x: number, y: number, w: number, h: number): void;
  pf_surface_set_pixel(handle: number, x: number, y: number, color: number): void;
  pf_surface_set_pixel_mode(handle: number, x: number, y: number, color: number, mode: number): void;
  pf_surface_stroke_rect(handle: number, x: number, y: number, w: number, h: number, color: number, thickness: number): void;
  pf_surface_width(handle: number): number;
  pf_timeline_height(): number;
  pf_timeline_pixels(): number;
  pf_timeline_size(): number;
  pf_tokens_height(): number;
  pf_tokens_pixels(): number;
  pf_tokens_size(): number;
  pf_transmittance_surface_height(): number;
  pf_transmittance_surface_pixels(): number;
  pf_transmittance_surface_size(): number;
  pf_vfx_card_height(): number;
  pf_vfx_card_pixels(): number;
  pf_vfx_card_size(): number;
  pf_vfx_category_len(): number;
  pf_vfx_category_ptr(effect: number): number;
  pf_vfx_count(): number;
  pf_vfx_coverage(): number;
  pf_vfx_debug(): number;
  pf_vfx_display_pixels(): number;
  pf_vfx_duration_ms(effect: number): number;
  pf_vfx_event_count(effect: number): number;
  pf_vfx_event_name_ptr(effect: number, event: number): number;
  pf_vfx_event_time_ms(effect: number, event: number): number;
  pf_vfx_field_display(): number;
  pf_vfx_fps(effect: number): number;
  pf_vfx_frame(effect: number, time_ms: number, seed: number): number;
  pf_vfx_frame_at(effect: number, time_ms: number, seed: number, scale: number): number;
  pf_vfx_gallery_height(): number;
  pf_vfx_gallery_ids(): number;
  pf_vfx_gallery_pixels(): number;
  pf_vfx_gallery_size(): number;
  pf_vfx_generation(): number;
  pf_vfx_height(): number;
  pf_vfx_indices(): number;
  pf_vfx_kind(effect: number): number;
  pf_vfx_light(): number;
  pf_vfx_loop(effect: number): number;
  pf_vfx_materials(): number;
  pf_vfx_name_len(): number;
  pf_vfx_name_ptr(effect: number): number;
  pf_vfx_palette(): number;
  pf_vfx_pixels(): number;
  pf_vfx_render_gallery(count: number, selected: number, time_ms: number, seed: number): number;
  pf_vfx_render_lab(effect: number, time_ms: number, seed: number): number;
  pf_vfx_render_lab_cached(effect: number, time_ms: number, seed: number): number;
  pf_vfx_set_clarity(mode: number): number;
  pf_vfx_source_height(effect: number): number;
  pf_vfx_source_width(effect: number): number;
  pf_vfx_variant(effect: number): number;
  pf_vfx_width(): number;
  pf_warp_height(): number;
  pf_warp_pixels(): number;
  pf_warp_sample(preset: number, x: number, y: number, seed: number, strength: number): void;
  pf_warp_sample_ptr(): number;
  pf_warp_size(): number;
}
// <raw-abi:end>

export interface PixelFoundry {
  raw: PixelFoundryRaw;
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
  art: ArtApi;
  creature: CreatureApi;
  vfx: VfxApi;
  canvas: CanvasApi;
  surface: SurfaceSdk;
  sprite: SpriteSdk;
  anim: AnimSdk;
  stack: StackSdk;
  clip: ClipSdk;
  dsl: DslSdk;
  warp: WarpSdk;
  curve: CurveSdk;
  sdf: SdfSdk;
  pbr: PbrSdk;
  fourier: FourierSdk;
  grammar: GrammarSdk;
  grid: GridSdk;
  geometry: GeometrySdk;
  flame: FlameSdk;
  hq: HqSdk;
}

export function loadPixelFoundry(source?: string | URL | ArrayBuffer | ArrayBufferView): Promise<PixelFoundry>;
export default loadPixelFoundry;
