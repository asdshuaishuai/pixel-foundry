# pixel-foundry-wasm

Pixel Foundry 的 WASM 产物：包含像素建模/场景/动画引擎、`.pxs` DSL 解析/编译器/运行时、原生能力样例与渲染导出。**最终编译产物是单个自包含 `pixel_foundry.wasm`**（零 import、导出 `memory`）。`index.js` / `index.d.ts` 只是可选极薄 JS 封装，不含 DSL 解析或绘图逻辑。

## 快速使用 `.pxs` DSL（直接走 wasm 导出）

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();     // fetch ./pixel_foundry.wasm
const raw = pf.raw;
const src = new TextEncoder().encode(await (await fetch('./scene.pxs')).text());
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), src.length).set(src);

const handle = raw.pf_dsl_load(src.length, 0, 0); // width/height > 0 可覆盖场景尺寸
if (!handle) {
  const ep = raw.pf_dsl_error_ptr(), el = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ep, el)));
}
raw.pf_dsl_render(handle, performance.now());     // ms
const w = raw.pf_dsl_size(handle), h = raw.pf_dsl_height(handle);
const rgba = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), w * h * 4);
ctx.putImageData(new ImageData(rgba, w, h), 0, 0);
```

`.pxs` 语法与 2D/2.5D/3D 场景见 [`../docs/DSL.md`](../docs/DSL.md)；样例在 [`../demo/scenes`](../demo/scenes)。

## `.pxs` wasm 导出

- `pf_dsl_buffer() -> i32`（64 KiB 源输入缓冲指针）、`pf_dsl_buffer_cap()`
- `pf_dsl_load(len, width, height) -> handle`（1..16；失败 0 并写错误缓冲）
- `pf_dsl_render(handle, time_ms) -> i32`
- `pf_dsl_pixels(handle) -> i32`、`pf_dsl_size(handle)`、`pf_dsl_height(handle)`
- `pf_dsl_destroy(handle) -> i32`
- `pf_dsl_error_ptr() -> i32`、`pf_dsl_error_len() -> i32`（`line:col: message` UTF-8/ASCII）

## 原生能力样例 surfaces（编译进 wasm）

| name | size | purpose |
|---|---|---|
| `scene` | 320×180 | turntable showcase（切片水晶/树/蘑菇 + 2D 精灵） |
| `lab` | 240×144 | slice spacing lab |
| `tokens` | 240×72 | 2D 帧动画条 |
| `forge` | 320×132 | 四视图雕刻火箭 |
| `rig` | 320×132 | 6 部件层级 rig 像素车 |
| `blend` | 320×132 | PaletteMap + 混合模式 |
| `pattern` | 320×132 | PatternBrush 填充/图案线 |
| `snapshot` | 320×132 | 快照 RLE 往返 |
| `timeline` | 320×132 | 轨道/帧事件/精灵混合 |
| `studio` | 320×180 | 原生材质矩阵影棚 |
| `gallery` | 320×180 | 原生光廊多灯样例 |
| `orrery` | 320×180 | 原生确定性浑天仪样例 |
| `physics` | 320×180 | 原生固定步长物理样例 |
| `atmosphere` | 320×180 | 原生云海样例 |
| `solar` | 320×180 | 原生太阳系样例 |
| `city` | 320×180 | 原生暮光城市样例 |
| `blackhole` | 320×180 | 原生史瓦西黑洞样例 |
| `canvas` | 256×256 | 通用 2D 绘图画布 |

`pf.render(timeMs)` 渲染 labs surfaces；`pf.renderShowcase(timeMs)` 渲染原生 3D 样例 surfaces；`pf.pixels(name)` / `pf.imageData(name)` / `pf.size(name)` 读取。

## 可选 JS 封装（`pkg/index.js`）

- `loadPixelFoundry(source?)` 支持 URL / ArrayBuffer / Node 文件回退。
- `canvas.clear / setPixel / fillRect / line / strokeRect / circle / ellipse / ditherRect / polygon / floodFill / text / textWidth / blend`。
- 句柄 SDK `pf.surface / sprite / anim / stack / clip`（128 槽位、0 无效、destroy 复用；`index.d.ts` 完整类型）。
- 不含任何 `.pxs` 解析/绘图逻辑；DSL 必须经 wasm 导出。

## 构建

```bash
./build.sh   # moon build --target wasm --release → pkg/pixel_foundry.wasm
```
