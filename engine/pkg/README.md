# pixel-foundry-wasm

[中文](#) · [English](README.en.md)

Pixel Foundry 的 npm 包：一个自包含的 `pixel_foundry.wasm`（零 import，导出 `memory`），加上可选的 ESM 门面 `index.js` 与 TypeScript 声明 `index.d.ts`。`.pxs` 的解析、编译和正常渲染都在 WASM 中完成；JS 门面只负责加载、字节搬运、句柄和类型化数组视图。

包内含 `index.js`、`pixel_foundry.wasm`、`index.d.ts`、`README.md`、`README.en.md`、`LICENSE` 和 `package.json`。`docs/`、`demo/`、`engine/scripts/`、`build.sh`、回归黄金与基准脚本**不在 npm 包内**。

> 源码仓库中的任务导向主入口是 [docs/USAGE.md](../../docs/USAGE.md)，项目总览见 [README.md](../../README.md)。这两个相对链接只在源码检出处可用；installed package 不包含它们。

## 安装与导入

```bash
npm install pixel-foundry-wasm
```

包是 ESM；命名导入和默认导入等价：

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';
// import loadPixelFoundry from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
console.log(pf.version, pf.size('scene'));
```

`loadPixelFoundry(source?)` 支持 `string | URL | ArrayBuffer | ArrayBufferView`。不传参数时，它加载的是**包目录内**的 `new URL('./pixel_foundry.wasm', import.meta.url)`，不是相对当前页面的 `./pixel_foundry.wasm`。

### 自定义 URL、本地路径或字节

浏览器可传 URL 字符串或 `URL`：

```js
const pf = await loadPixelFoundry('/assets/pixel_foundry.wasm');
// 或：await loadPixelFoundry(new URL('/assets/pixel_foundry.wasm', location.href))
```

Node 可传本地路径或 `file:` URL；也可以直接传字节，适用于自托管 WASM、无 `fetch` 环境或需要自己控制读取的环境：

```js
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const bytes = await readFile('./pixel_foundry.wasm'); // 你存放的 WASM 文件
const pf = await loadPixelFoundry(bytes);             // Buffer 是 ArrayBufferView
```

`ArrayBufferView` 会按自身的 `byteOffset` / `byteLength` 读取，不会把整个底层 ArrayBuffer 都当作 WASM。浏览器字节输入同样可用：

```js
const response = await fetch('/assets/pixel_foundry.wasm');
if (!response.ok) throw new Error(`WASM HTTP ${response.status}`);
const pf = await loadPixelFoundry(await response.arrayBuffer());
```

浏览器不支持从 `file://` 页面读取 WASM；请通过本地 HTTP 服务打开页面。Node 支持本地路径和 `file:` URL。每次加载创建独立实例、内存和 SDK 状态；需要互不干扰的引擎时应分别调用 `loadPixelFoundry`。

## `.pxs` DSL：高层入口

`pf.dsl` 接受字符串、`ArrayBuffer` 或 `ArrayBufferView`，自动处理 UTF-8、64 KiB 输入缓冲和指针。下面是一个可在 Node 直接运行的最小场景：

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const source = `palette basic {
  ink #101426
  sky #41a6f6
}
scene hello 160x120 space=2d {
  backdrop gradient colors=(sky,ink)
}`;

const handle = pf.dsl.load(source);
if (handle === 0) throw new Error(pf.dsl.error());

try {
  if (pf.dsl.render(handle, 0) === 0) throw new Error('DSL render failed');
  const { width, height } = pf.dsl.size(handle);
  const rgba = pf.dsl.pixels(handle); // WASM 内存视图，不是副本
  console.log({ width, height, bytes: rgba.length });

  // 仅浏览器：ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
} finally {
  pf.dsl.destroy(handle);
}
```

常用入口：

- `sceneCount(source)`：多场景源文件中的场景数。
- `load(source, { sceneIndex, width, height, library, libraries })`：`sceneIndex` 为 0-based；正数 `width` / `height` 覆盖场景尺寸。`library` 传单个库句柄，`libraries` 传多个库句柄。
- `loadLibrary(source, { libraries })`：编译资产库；`libraries` 用于已经加载的嵌套依赖。
- `render(handle, timeMs)`：按毫秒绝对时间渲染，返回状态值。
- `pixels(handle)` / `imageData(handle)` / `size(handle)`：读取场景帧；`imageData` 仅浏览器。
- `destroy(handle)` / `destroyLibrary(handle)`：释放句柄。
- `error()`：读取 WASM 诊断缓冲；加载失败时通常是 `line:col: message`，也可能包含多行诊断。

`load` 和 `loadLibrary` 的编译失败用返回 `0` 表示，不会替你把语法错误抛成异常。应先检查句柄，再调用 `pf.dsl.error()`。源超过缓冲容量时，高层入口会抛 `Error`。

销毁场景必须早于其依赖的资产库；库句柄在场景编译时提供资产快照，但不要在任何场景仍使用它时提前销毁。

## `.pxs` DSL：raw 入口

需要直接控制 ABI 时使用 `pf.raw` 与 `pf.memory`。以下片段独立包含加载、raw/memory 初始化、错误读取和销毁：

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const raw = pf.raw;
const source = new TextEncoder().encode(`palette basic {
  ink #101426
  sky #41a6f6
}
scene hello 160x120 space=2d {
  backdrop gradient colors=(sky,ink)
}`);

if (source.length > raw.pf_dsl_buffer_cap()) {
  throw new Error(`.pxs source too large: ${source.length} > ${raw.pf_dsl_buffer_cap()}`);
}
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), source.length).set(source);

const handle = raw.pf_dsl_load(source.length, 0, 0); // width/height 为 0 时保留场景尺寸
if (handle === 0) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
}

try {
  if (raw.pf_dsl_render(handle, 0) === 0) throw new Error('DSL render failed');
  const width = raw.pf_dsl_size(handle);
  const height = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(
    pf.memory.buffer,
    raw.pf_dsl_pixels(handle),
    width * height * 4,
  );
  console.log({ width, height, bytes: rgba.length });
} finally {
  raw.pf_dsl_destroy(handle);
}
```

raw DSL 还包括 `pf_dsl_scene_count`、`pf_dsl_load_at`、`pf_dsl_library_load`、`pf_dsl_library_load_with_libraries`、`pf_dsl_load_with_library`、`pf_dsl_load_at_with_library`、`pf_dsl_load_with_libraries`、`pf_dsl_library_destroy`，以及 indexed 场景的 `pf_dsl_indices` / `pf_dsl_palette` / `pf_dsl_palette_count` / `pf_dsl_unique_colors`。完整签名见 `index.d.ts` 的 `PixelFoundryRaw`。

## 共享 scratch 与复制规则

Creature 的循环帧、动作帧、特效帧、DSL 场景帧和 VFX 的 getter 都返回指向 WASM linear memory 的类型化数组视图。门面不会为每次读取复制像素、索引、调色板、emission 或 coverage。

- 下一次相关渲染会覆盖、原位更新或替换共享 scratch。需要跨帧保存时，立即用 `.slice()` 复制，例如 `const saved = pf.vfx.displayPixels().slice()`。
- VFX 同尺寸成功 store 会**原位更新** `fieldDisplay`；因此保留旧 `Uint32Array` 视图并不能冻结上一帧。复制 `fieldDisplay` 同样要用 `.slice()`。
- `ImageData` 构造也是视图，不复制底层字节。Node 通常没有全局 `ImageData`，应使用 `pixels()` / `displayPixels()`。
- 渲染后重新获取视图，不要长期缓存旧的 `memory.buffer` 视图；WASM memory 增长会使旧视图失效。
- Scratch 不是需要显式销毁的句柄，也没有 `pf.destroy()`。停止引用并等待 GC，或在 Worker 中终止 Worker，才会释放整个实例。

## Creature Foundry 最小示例

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const size = pf.creature.frame({
  creature: 0,
  clip: 1,
  phase: 0.25,
  yaw: 90,
  scale: 1,
  style: 7,
  tones: 5,
});

const frame = {
  pixels: pf.creature.pixels().slice(),
  indices: pf.creature.indices().slice(),
  palette: pf.creature.palette().slice(),
};
console.log(pf.creature.name(0), size, frame.indices.length);

// 仅浏览器：ctx.putImageData(new ImageData(pf.creature.pixels(), size.width, size.height), 0, 0);
```

语义与查询：

- `count()`、`name(id)`、`clipCount(id)`、`clipName(id, clip)`、`clipMs(id, clip)` 查询内置 roster 与循环 clip。
- `frame({ creature, clip, phase, yaw, scale, style, tones })` 渲染到共享 scratch。`phase` 是 `0..1` 循环相位；`yaw` 是角度（0 朝右、90 面向观察者、180 朝左）；`scale` 为 `1..6` 的重渲染倍率，不是事后放大。raw ABI 使用 `yaw_milli`，门面负责换算。
- `style` 位：`1` 选择性描边、`2` 抗锯齿环、`4` 孤立色阶清理；帧入口默认 `7`。`tones` 是逐材质色数预算（`2..5`），默认 `5`。
- `indices()[i]` 为 `material * 5 + stop`，`255` 表示空；每个不透明像素满足 `pixel == palette[indices[i]]`。`palette` 是 `0xAABBGGRR` 的 `Uint32Array`。
- `actionCount / actionCreature / actionMs / actionName` 查询独立特写动作；`actionFrame(...)` 使用固定 12 fps 时钟。`status` 为 `0` 无、`1` 燃烧、`2` 冰冻、`3` 中毒、`4` 电击，`statusIntensity` 为 `0..1`。`actionPixels / actionIndices / actionPalette / actionLight / actionDebug / actionSize` 读取攻击者，`actionTarget*` 读取独立草靶。
- `effectCount / effectName / effectDurationMs / effectFps / effectEvent*` 查询独立纯函数特效与命名事件；`effectFrame({ effect, timeMs, seed })` 使用固定 30 fps 时钟。`effectPixels / effectIndices / effectPalette / effectLight / effectDebug / effectSize` 读取颜色、索引、emission 与度量；同一 `(effect, tick, seed)` 可乱序复现。
- `renderLab(...)`、`renderSheets(...)`、`renderActionLab(...)`、`renderEffectLab(...)` 重绘卡片，然后用 `pf.size('creatureStage')`、`pf.imageData('creatureStage')` 等读取；其他 surface 名为 `creaturePipeline`、`creatureMotion`、`creaturePalette`、`creatureAction`、`creatureEffect`。

## VFX Foundry 最小示例

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const effect = 12;
const timeMs = pf.vfx.eventTimeMs(effect, 1); // 命名事件活动采样点
const size = pf.vfx.frame({ effect, timeMs, seed: 17 });
const generation = pf.vfx.generation();

// 需要跨帧保留时立即复制；直接读取的视图会随后续渲染失效或原位更新。
const channels = {
  pixels: pf.vfx.pixels().slice(),
  displayPixels: pf.vfx.displayPixels().slice(),
  indices: pf.vfx.indices().slice(),
  palette: pf.vfx.palette().slice(),
  light: pf.vfx.light().slice(),
  coverage: pf.vfx.coverage().slice(),
  fieldDisplay: pf.vfx.fieldDisplay().slice(),
};
console.log(pf.vfx.name(effect), size, generation, channels.coverage.length);

// 仅浏览器：ctx.putImageData(new ImageData(pf.vfx.displayPixels(), size.width, size.height), 0, 0);
```

VFX 通道与时钟：

- `count / name / category / kind / variant / durationMs / fps / loop / sourceWidth / sourceHeight` 查询注册表元数据。
- `eventCount / eventName / eventTimeMs` 查询规范事件采样点；`active` / `mid` 是采样标记，不承诺是实测视觉峰值。
- `frame(...)` 固定渲染规范 1× 帧；`frameAt({ effect, timeMs, seed, scale })` 接受 `scale: 1 | 2` 并返回**实际**尺寸。支持目标感知的效果在 2× 下为 320×240，部分 sprite 家族会回退到 160×120，因此应使用返回的尺寸。
- `pixels()` 是 RGBA QA 通道；`displayPixels()` 是最终颜色、alpha 与 additive light 在 VFX 舞台背景上的 source-over 合成结果。`indices()` 为 `material * 5 + stop`（`255` 为空），`palette()` 为 6 条 5 阶 ramp，`light()` 是独立 `0..255` emission。
- `coverage()` 是当前 scratch 帧逐像素的 `0..255` **显示覆盖率**，不是索引或 RGBA alpha 的别名。
- `fieldDisplay()` 是合成前 raw `CreatureField.display` 的 `Uint32Array` 视图，保持到下一次成功 scratch-frame store。同尺寸 store 会原位更新它；跨帧保存必须复制。
- `generation()` 是成功 scratch-frame store 的单调代际，只在成功写入后递增；失败渲染不推进。它不是独立的时间参数，也不替代 `timeMs`。

### 清晰度（clarity）、画廊与检查器

**清晰度（clarity）**是画廊布局与画廊渲染目标模式；**`scale`**是 `frameAt` 的单帧渲染参数，两者独立。`setClarity(mode)` 切换画廊清晰度并返回画廊高度：

- `0`：参考原生 1×，5×3，每页最多 15 个效果。
- `1`：放大 2×，3×3，每页最多 9 个效果。

```js
pf.vfx.setClarity(1);
pf.vfx.renderGallery({ ids: [0, 1, 2], selected: 1, timeMs: 0, seed: 17 });
const { width, height } = pf.size('vfxGallery');
// 仅浏览器：ctx.putImageData(pf.imageData('vfxGallery'), 0, 0);
```

`renderGallery` 忽略超过当前页容量的 id。`setClarity()` 不会改变 `frame()` / `frameAt()` 的尺寸规则；直接读取帧时仍由 `frameAt({ scale: 1 | 2 })` 决定。`renderLab(...)` 重绘 `vfxStage` 检查器；高层 `pf.vfx.renderLab` **始终非缓存**。浏览器若要用 raw 缓存入口，可调用 `pf.raw.pf_vfx_render_lab_cached(effect, timeMs, seed)`：它只复用规范 effect field，命中后仍按精确 `timeMs` 重绘检查器卡片。

## 错误与销毁生命周期

| 情况 | 行为 |
|---|---|
| WASM 获取或读取失败 | `loadPixelFoundry` 拒绝 Promise。多数 fetch/read 错误会包装 `Error` 并保留 `cause`（HTTP 错误的 `cause` 带 `status` / `statusText`）；Node 有 fetch 时的本地路径回退可能直接透传文件系统错误 |
| 浏览器 `file://` WASM | 明确抛 `Error`，提示使用 HTTP 服务 |
| WASM 实例化失败或缺少必需的 `memory` / ABI 导出 | `loadPixelFoundry` 拒绝；自定义 WASM 必须与包 ABI 匹配 |
| DSL 编译失败 | 高层 `load` / `loadLibrary` 返回 `0`，诊断从 `pf.dsl.error()` 读取；raw 从 `pf_dsl_error_ptr()` / `pf_dsl_error_len()` 读取 |
| DSL 源超过 64 KiB | 高层抛 `Error`；raw 调用者必须先检查 `pf_dsl_buffer_cap()` |
| Creature / VFX 非法帧参数 | 门面帧入口抛 `RangeError`，例如非法 creature、effect、clip 或 `frameAt` 的非 `1 | 2` scale |
| 旧 WASM 缺少 `pf_vfx_field_display` / `pf_vfx_generation` | 对应高层 getter 抛 `Error`，提示该 WASM 早于这些导出 |
| 无效或已销毁句柄 | `0` 不是有效句柄；读取无效 surface / sprite / stack / DSL scene 的尺寸或像素会抛 `Error`。不要重复销毁或继续使用已销毁句柄 |

推荐生命周期：

1. 加载一个 `pf`，检查所有 `create` / `load` 结果，失败时立即处理。
2. 在 `finally` 中销毁场景，再销毁资产库；场景必须先于库释放。
3. `pf.surface / sprite / anim / stack / clip` 使用对应的 `destroy(handle)`。`pf.sdf` 的 field 与 atlas、`pf.grammar`、`pf.grid` 也有各自的 `destroy` / `destroyAtlas`。
4. `pf.flame.render(...)` 返回可复用 Surface handle；`pf.hq.scale(...)` 返回新的 Surface handle。两者都由调用者负责最终 `pf.surface.destroy(handle)`。
5. Creature / VFX scratch 无需逐帧销毁；停止引用并释放 `pf` 实例即可。不要在销毁句柄后继续读取其内存视图。

## TypeScript

类型由 `package.json` 的 `"types": "./index.d.ts"` 自动加载，不需要额外安装 `@types` 包。主要类型包括 `PixelFoundry`、`PixelFoundryRaw`、`DslSdk`、`CreatureApi`、`VfxApi`、`VfxFrameOptions` 和 `SurfaceName`。

```ts
import {
  loadPixelFoundry,
  type PixelFoundry,
  type VfxFrameOptions,
} from 'pixel-foundry-wasm';

const pf: PixelFoundry = await loadPixelFoundry();
const options: VfxFrameOptions = { effect: 0, timeMs: 0, seed: 17, scale: 2 };
const size = pf.vfx.frameAt(options);
const generation: number = pf.raw.pf_vfx_generation();
console.log(size, generation, pf.creature.count());
```

`pf.raw` 的完整 WASM 函数签名在 `index.d.ts` 的 `PixelFoundryRaw`（raw-abi 标记区）。`imageData()` 的返回类型使用 DOM `ImageData`；只面向 Node 的项目可以使用 `pixels()` / `displayPixels()`，避免依赖 DOM 类型。

## 其他门面

- `pf.render(timeMs)` / `pf.renderShowcase(timeMs)` 渲染内置 demo surfaces；`pf.pixels(name)` / `pf.imageData(name)` / `pf.size(name)` 读取。全部 surface 名见 `SurfaceName`。
- `pf.art.render(profile, variant, timeMs)` 生成 256×224 indexed 关键帧。profile `0/1/2` 为 16/32/64 色；variant bit0 = palette A/B、bit1 = ramp4/8、bit2 = dither off/on、**bit3 = animated**。animated 使用 12 fps 量化 tick，支持确定性 seek；静态 variant 忽略时间。
- `pf.canvas` 提供固定 256×256 绘图门面；`pf.surface / sprite / anim / stack / clip` 是句柄 SDK。
- `pf.warp / curve / sdf / pbr / fourier / grammar / grid / geometry / flame / hq` 提供程序化素材、几何、渲染与放大工具；完整 options 与返回值以 `index.d.ts` 为准。

## 源码仓库专属内容

根 README 中的 `./build.sh`、`node engine/scripts/...`、preflight、acceptance、回归晋升和性能基准命令只适用于 Pixel Foundry 源码仓库。它们依赖未随 npm 包发布的脚本、场景、黄金与构建工具，不能在 installed package 中直接运行。源码仓库的任务导向主入口是 [docs/USAGE.md](../../docs/USAGE.md)；第三方署名见源码仓库的 `docs/THIRD-PARTY-NOTICES.md`，npm 包不包含 `docs/`。
