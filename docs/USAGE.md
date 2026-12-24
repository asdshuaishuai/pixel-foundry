# Pixel Foundry 使用指南（公共 `.pxs` API）

[English](USAGE.en.md) · [中文](#) · [在线 Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

Pixel Foundry 应用使用公共 npm 包 `pixel-foundry` 与 `.pxs` DSL。包只暴露
`loadPixelFoundry`、`pf.version` 与 `pf.dsl`。解析、校验、编译、表达式求值与正常渲染都在
自包含的 MoonBit/WASM 产物内完成；JS 只传递源码、管理句柄与 UI 状态，并读取帧缓冲。

> 除非特别说明，命令均在**源码仓库根目录**执行。npm 包只发布运行时文件，不包含
> `demo/`、`docs/`、`engine/scripts/`、黄金基准或 `build.sh`。

## 1. 安装并选择公共入口

```bash
npm install pixel-foundry
```

```js
import { loadPixelFoundry } from 'pixel-foundry';
// 默认导入等价：
// import loadPixelFoundry from 'pixel-foundry';

const pf = await loadPixelFoundry();
console.log(pf.version); // 包/引擎版本字符串
```

| 需求 | 入口 |
|---|---|
| 创作并渲染场景 | `.pxs` 源码 + `pf.dsl` |
| 检查场景参数 | `pf.dsl.describe(handle)` |
| 更新参数 | `pf.dsl.setParams(handle, values)` |
| 读取输出 | `pf.dsl.pixels/indices/palette/paletteCount/uniqueColors/size/imageData` |
| 复用资产或多场景 | `pf.dsl.loadLibrary/load/sceneCount` |
| 释放资源 | `pf.dsl.destroy` / `pf.dsl.destroyLibrary` |
| 查看加载失败原因 | `pf.dsl.error()` |

公共 API 没有 `pf.creature`、`pf.vfx`、`pf.art`、`pf.raw`、`pf.memory`，也没有针对单个引擎
Surface 的句柄 facade。当前演示中的 Indexed Art 通过 typed `art` 资产与普通 2D 实体创作，
Creature、VFX 与 Labs 通过 `.pxs` generator 创作。原始 WASM 访问是独立的内部事项，见
[内部 ABI](INTERNAL-ABI.md)。

### 1.1 WASM loader 输入

`loadPixelFoundry(source?)` 控制 **WASM 产物**的来源，与 `pf.dsl.load` 接受的
`.pxs` 源码不同。

| 来源形式 | 示例 |
|---|---|
| 包默认值 | `loadPixelFoundry()` 加载 loader 同目录的 `pixel_foundry.wasm` |
| 浏览器 URL | `loadPixelFoundry('/assets/pixel_foundry.wasm')` |
| Node 路径或 `file:` URL | `loadPixelFoundry('./pixel_foundry.wasm')` |
| 已读取字节 | `loadPixelFoundry(arrayBuffer)` 或 `ArrayBufferView` |

浏览器必须通过 HTTP 加载，`file://` 页面无法 fetch WASM。每次 loader 调用都会创建
独立的 WASM 实例、内存与句柄状态。

## 2. 运行浏览器演示

```bash
npm run demo
```

打开 <http://127.0.0.1:8898/demo/index.html>。本地服务器以仓库根目录为服务根目录，
因此 `demo/` 与 `engine/pkg/` 均可访问；可通过 `PORT` 和 `HOST` 覆盖默认值。

演示是一个最小化的、仅用于演示的单一画廊，不是公共 API 的一部分。69 张唯一卡片由扁平清单
[`demo/pxs-manifest.js`](../demo/pxs-manifest.js) 生成，全部通过通用控制器
[`demo/pxs-app.js`](../demo/pxs-app.js) 与 `.pxs` 驱动：

| 内容分类 | 卡片数 |
|---|---:|
| 角色、生物与机械 | 7 |
| 世界、建筑与空间 | 20 |
| 物件与材质研究 | 7 |
| 动画与物理 | 4 |
| 特效与动作 | 5 |
| 像素艺术与风格化 | 15 |
| 工具与技术 | 11 |
| **合计** | **69** |

画廊包含 `indexed_profile.pxs` 的 4 张卡片，并排除重复的独立
`3d_blackhole.pxs` 卡片。旧六标签 / 六面板与营销式面板介绍已移除。

页面共享一个 WASM 实例和一个渲染循环。懒加载最多同时保留 24 个活动场景；离屏或被
过滤的卡片会销毁场景 / 库句柄，重新进入视口或过滤结果时再加载。控制器读取
`describe(handle)` 生成数值、枚举与布尔控件，再调用 `setParams` 和 `render`；它不在
JS 中解析 `.pxs`，也不绘制场景像素。

画廊控件与链接行为：

- 内容分类与搜索框过滤卡片；当前状态通过 `replaceState` 写入
  `?category=<id>&q=<text>`。
- 每张卡片的标题都是 `#<card-id>` 深链接；打开后会显示、滚动并加载目标卡片。过滤
  操作会清除已失效的卡片 hash。
- 卡片控件来自 `.pxs` 的 `describe` 元数据，可播放 / 暂停、重启与定位，并调整场景参数。
- VFX 画廊与检查器仍通过选片联动；VFX `clarity` 只改变 VFX 画廊布局与 VFX 显示模式，
  不改变画廊中其它卡片的风格。

## 3. 加载、描述、参数化、渲染与销毁

下面的浏览器模块在通过 bundler 安装公共包后可独立使用，并用
`imageData(handle)` 直接显示到 canvas。

```html
<script type="module">
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
const canvas = document.querySelector('#output');
const ctx = canvas.getContext('2d', { alpha: false });

const source = `
palette p {
  ink #1a1c2c  sun #ffcd75  white #f4f4f4
}
sprite orb palette=p {
  "..kkk.."
  ".kyyuk."
  ".kywuk."
  ".kyyuk."
  "..kkk.."
}
scene demo 320x180 space=2d {
  params {
    number x = 160 min=0 max=320 step=1
    enum mode = calm values=(calm,storm)
    bool outlined = true
  }
  backdrop gradient from=ink to=sun
  entity orb sprite=orb at=(x,90) scale=2 outline=outlined
}
`;

const handle = pf.dsl.load(source);
if (!handle) throw new Error(pf.dsl.error());

try {
  const description = pf.dsl.describe(handle);
  canvas.width = description.size.width;
  canvas.height = description.size.height;
  ctx.imageSmoothingEnabled = false;

  pf.dsl.setParams(handle, { x: 220, mode: 'storm', outlined: false });
  if (!pf.dsl.render(handle, 1000)) throw new Error('dsl render failed');
  ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
} finally {
  pf.dsl.destroy(handle);
}
</script>

<canvas id="output"></canvas>
```

源码加载或校验失败时 `load` 返回 `0`，应立即读取 `pf.dsl.error()`。JS 类型错误与
源码缓冲区超限会抛出异常。成功加载的句柄必须在 `finally` 中销毁。

## 4. Node 最小示例

Node 通常没有 DOM `ImageData`，请改用 `pixels(handle)`。

```js
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
const source = `scene hello 160x120 space=2d {
  params {
    number seed = 17 min=0 max=9999 step=1
  }
  generator turntable {
    seed = seed
    speed = 1
  }
}`;

const handle = pf.dsl.load(source);
if (!handle) throw new Error(pf.dsl.error());

try {
  if (!pf.dsl.render(handle, 0)) throw new Error('dsl render failed');
  const { width, height } = pf.dsl.size(handle);
  const rgba = pf.dsl.pixels(handle);
  console.log({ width, height, bytes: rgba.length });
} finally {
  pf.dsl.destroy(handle);
}
```

## 5. 场景参数与 UI

### 5.1 声明的 schema

`.pxs` 支持 `number`、`enum` 与 `bool` 场景参数：

```text
params {
  number mass = 1.0 min=0.4 max=1.8 step=0.05
  enum mode = calm values=(calm,storm)
  bool enabled = true
}
```

`describe(handle)` 返回编译后的场景名、尺寸与按声明顺序排列的 typed parameter descriptor：

```js
const description = pf.dsl.describe(handle);
// {
//   name: 'demo',
//   size: { width, height },
//   params: [
//     { name: 'mass', type: 'number', defaultValue: 1,
//       min: 0.4, max: 1.8, step: 0.05 },
//     { name: 'mode', type: 'enum', defaultValue: 'calm',
//       values: ['calm', 'storm'] },
//     { name: 'enabled', type: 'boolean', defaultValue: true }
//   ]
// }
```

宿主根据 descriptor 构造控件。数值 `step` 是 UI 步进提示，不是自动取整规则。

### 5.2 原子更新与 JS 类型

```js
pf.dsl.setParams(handle, {
  mass: 1.25,
  mode: 'storm',     // 枚举成员字符串，不是数字索引
  enabled: false,    // 布尔值，不是 0/1 或字符串
});
```

`setParams` 在整批校验通过后原子提交。未知名称、JS 类型错误、非有限或越界数值、非法
枚举成员都会抛出异常，且不修改已提交参数。数值默认值可引用前面声明的参数；场景表达式
可引用任意已声明参数以及 `t`、`tick`、`pi`。

### 5.3 Generator 与 Art 演示路径

`generator` 是填充场景帧缓冲的闭集 typed 操作。当前契约包括 22 个 Labs 操作、7 个原生
Showcase 操作 `showcase_studio/gallery/orrery/physics/atmosphere/solar/city`、`blackhole`、
`creature_lab`、`vfx_gallery` 与 `vfx_inspector`；完整字段与枚举值见唯一规范
[DSL 文档](DSL.md#714-闭集生成器-generator)。

Indexed Art 不再是 generator。它由闭集 typed `art` 资产与普通 2D 实体组合；七个
stage 字段 `field/material/palette/ramp/animation/dither/output` 全部必填，未知或重复
字段会被拒绝：

```text
art sand_ruins {
  field = sand_ruins
  material = sand_ruins
  palette = sand_ruins
  ramp = sand_ruins
  animation = traveler
  dither = light_bayer4
  output = indexed
}

scene art_hero_16 256x224 space=2d profile=indexed color_budget=16 quantization=palette {
  params {
    number variant = 14 min=0 max=15 step=1
    number seed = 1337 min=0 max=9999 step=1
  }
  entity hero art=sand_ruins at=(0,0) size=(256,224) profile=16 variant=variant seed=seed
}

generator showcase_studio { speed=1 phase=0 }
generator blackhole { mass=mass spin=spin seed=seed }
generator creature_lab {
  view = action
  creature = traveler
  action = strike
  yaw = 0
  style = 7
  tones = 5
  status = 1
  status_intensity = 1
}
generator vfx_gallery {
  category = critters
  page = 0
  selected = 233
  seed = 17
  clarity = 0
}
```

Art 实体仅支持 `space=2d`，且不能同时引用 `model/sprite/clip/rig`。`output=indexed`
通过普通 `pf.dsl` getter 返回精确 indexed 帧；含 Art 的场景不得显式写 `palette=`，因为
Art 提供活动 palette。同一场景的多个 Art 实体必须共享相同 profile tier 与 palette-B
bit。raw `pf_art_*` 仅供内部回归 / benchmark oracle，公共 API 没有 `pf.art` facade。

原生 Showcase 的 `showcase_*` 操作接受 `speed` / `phase`，用于保留冻结原生像素与原生时间
语义；黑色黑洞场景复用 `blackhole { mass spin seed }`。已迁移的 `3d_*.pxs` 文件仍是 DSL
画廊示例，不是像素精确的原生替代。

VFX `clarity` 接受 `0`（参考 1×）或 `1`（放大 2×）。它只影响 VFX 画廊布局与 VFX
显示模式，不改变画廊中其它卡片的风格。

类型化 `art` 资产与 Stage entity dispatch 已完成；类型化 `creature/vfx` 资产声明仍为
后续计划。

## 6. 输出、资产库与句柄生命周期

### 6.1 输出 getter 与借用视图

| Getter | 结果 |
|---|---|
| `pixels(handle)` | RGBA `Uint8ClampedArray` |
| `indices(handle)` | indexed 输出的 packed 4/8bpp `Uint8Array` |
| `palette(handle)` | 活动 indexed 调色板 `Uint32Array`（`0xAABBGGRR`） |
| `paletteCount(handle)` | 活动 indexed 调色板颜色数 |
| `uniqueColors(handle)` | 最终唯一 RGBA 数 |
| `size(handle)` | `{ width, height }` |
| `imageData(handle)` | 浏览器 `ImageData`；Node 中使用 `pixels` |

所有视图都借用自 WASM 内存。下一次渲染可能覆盖或替换底层存储，memory 增长会使旧视图
失效。跨帧保留需先 `.slice()`；不要通过 getter 长期缓存 `memory.buffer`。

`legacy` 输出的 `paletteCount` 与 `uniqueColors` 为 0，`palette` 为空；`indices` 不是
legacy 帧数据。indexed profile 在不超过 16 色时返回 4bpp 索引，更大调色板返回 8bpp。

### 6.2 资产库与多场景

```js
const common = pf.dsl.loadLibrary(commonSource);
if (!common) throw new Error(pf.dsl.error());

let leaf = 0;
let scene = 0;
try {
  leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
  if (!leaf) throw new Error(pf.dsl.error());

  const count = pf.dsl.sceneCount(sceneSource);
  scene = pf.dsl.load(sceneSource, { libraries: [leaf], sceneIndex: 0 });
  if (!scene) throw new Error(pf.dsl.error());

  const description = pf.dsl.describe(scene);
  console.log({ count, size: description.size });
  pf.dsl.render(scene, 1000);
} finally {
  if (scene) pf.dsl.destroy(scene);
  if (leaf) pf.dsl.destroyLibrary(leaf);
  pf.dsl.destroyLibrary(common);
}
```

`sceneIndex` 为 0-based。`load` 也接受 `{ library, width, height }`，用于注入单个库并
覆盖尺寸。`import` 名必须与 `library <name>` 完全一致；依赖库先于使用它的库加载。场景与
库句柄池相互独立，各自最多同时存在 32 个句柄。`art` 资产可用于库文件，并随库快照导入；
导入与本地资产共用命名空间，重名会报错。

### 6.3 时间与 seed 确定性

`render(handle, timeMs)` 使用绝对毫秒时间。表达式看到 `t = timeMs / 1000` 与
`tick = floor(t * 60)`，没有隐藏墙钟。确定性按 generator 族定义：同一场景、参数、seed 与
相同渲染调用顺序得到相同结果。粒子、天气与 VFX/Creature 纯函数帧可按时间随机访问；DSL
`physics` 在 rewind 时从初始状态重放固定 1/60s 步；Labs `timeline` 保留顺序状态语义，向前
delta 上限 0.05s，rewind 重置。原生 Showcase 与 Labs 的时间语义按各自原生路径保留。

## 7. 源码验证与 VFX 黄金生命周期

以下命令需要源码仓库，属于维护者工作流，不是已安装公共包的一部分。

### 7.1 只读验收

```bash
npm run api:check
npm run docs:check
npm run demo:contract
npm run demo:check
npm run accept:pxs
npm run art:accept
node engine/scripts/check-raw-abi.mjs
node engine/scripts/preflight.mjs --all --times=3
node engine/scripts/smoke.mjs
node engine/scripts/art-acceptance.mjs --tick=0
node engine/scripts/creature-acceptance.mjs
node engine/scripts/creature-action-acceptance.mjs
node engine/scripts/creature-effect-acceptance.mjs
node engine/scripts/vfx-acceptance.mjs
node engine/scripts/vfx-ui-contract.mjs
node engine/scripts/vfx-respawn-contract.mjs --static
# node engine/scripts/vfx-respawn-contract.mjs
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
```

`demo:check` 紧随 `demo:contract`，校验单画廊 69 卡片清单、分类与源码结构。
`accept:pxs` 覆盖 69 张唯一画廊卡片与 235 次冻结黄金比较；`art:accept` 是紧随其后
运行的组合式 Art 回归门禁，验证 typed `art` 资产、普通 2D 实体、16/32/64 色 indexed
输出、palette/ramp/dither A/B 与确定性 seek。三个门禁都包含在 `verify` /
`verify:ci` 中。

2026-12-23 核对时 Respawn 静态 guard 通过，但运行时 fixture 失败；修复前不要把运行时
契约计为通过。导出 VFX PNG 时使用 `/tmp` 下的目录，例如
`node engine/scripts/vfx-acceptance.mjs --png=/tmp/pf-vfx-contact --zoom=2`。

### 7.2 黄金操作

| 操作 | 作用 |
|---|---|
| `--write-candidate <path> [--baseline <path>]` | 将当前 WASM 输出捕获为临时候选 |
| `--diff <baseline> <candidate> --out <manifest>` | 比较捕获结果并写变更清单 |
| `--init <candidate> --out <manifest>` | 为不存在的目标创建受控清单 |
| `--promote <candidate> <baseline> --manifest <manifest>` | 重新校验来源与完整 diff 后原子晋升 |
| `--check <baseline> --manifest <manifest>` | 只读重新捕获并比较 |

主回归使用 `pixel-foundry.vfx-regression.v2`，raw 使用
`pixel-foundry.vfx-raw-invariant.v2`。不要把主黄金作为 raw candidate 的 baseline。
首次 raw candidate 省略 `--baseline`，由 companion 主黄金提供 provenance；已有 raw
黄金后才传 `--baseline engine/scripts/vfx-raw-golden.json`。

晋升顺序为主黄金 → raw 黄金 → 刷新主清单，使 companion SHA 最终一致。初始化使用
no-replace。不要手改 SHA 字段。主模式晋升不会更新 canonical 主清单，最终检查必须使用
实际审阅过的临时清单。raw canonical manifest 不能作为临时输出路径。

### 7.3 构建与性能边界

`engine/pkg/pixel_foundry.wasm` 与 `_build` 由唯一 owner 串行写入；`build.sh` 使用
`flock` 互斥，把 WASM 复制到 `engine/wasm-pkg/`，通过 `check-raw-abi.mjs --write`
重新生成 `engine/wasm-pkg/raw.d.ts`，并原子更新 SHA sidecar。不要并行构建。WASM 变化后必须重新捕获候选并完成
黄金审阅，再执行 `--check`。

```bash
moon -C engine check --target wasm
moon -C engine test --target wasm
./build.sh
node engine/scripts/check-raw-abi.mjs
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json
```

画廊 benchmark 直接调用内部 raw gallery/card/lab 契约，不经过通用
`demo/pxs-app.js` 重绘路径，因此不能单独证明浏览器控制器性能。浏览器 smoke 与
`vfx-ui-contract.mjs` 验证行为和精确时间重绘，不是性能门禁。

## 8. 已知限制

| 主题 | 边界 |
|---|---|
| npm 发布 | 只含运行时文件；没有 `demo/`、`docs/`、`engine/scripts/`、黄金或 `build.sh` |
| 公共 API | 只有 `loadPixelFoundry`、`pf.version` 与 `pf.dsl` |
| 浏览器加载 | 必须 HTTP；不支持 `file://` 或阻断资源的预览容器 |
| DSL 源码 | 65,536 UTF-8 字节；最多 32 个场景句柄与 32 个库句柄 |
| DSL 语言 | 只有声明式语句；没有用户函数、条件或循环 |
| 表达式 | 深度 128；分辨率 1..2048；变量来自参数与 `t/tick/pi` |
| Profile | 只有 `legacy`、`indexed`、`indexed_dither`、`rgb565`；`indexed16`/`indexed32` 不是 profile token |
| 视图 | 借用 WASM 视图；下一次渲染前复制 |
| VFX 2× | 230/244 个效果有原生 320×240 目标；12 个 critter、Impact frame 与 Cartoon Pow 使用 160×120 回退 |
| Respawn 运行时契约 | 静态 guard 通过；2026-12-23 核对时运行时 fixture 失败 |
| Raw manifest | 最终检查使用审阅过的临时清单；不要手改 SHA |

## 9. 故障排查

### 页面空白或一直加载

1. 通过 HTTP 提供仓库根目录，并打开 `/demo/index.html`。
2. 确认 `engine/pkg/index.js`、`engine/pkg/pixel_foundry.wasm`、
   `demo/pxs-app.js`、`demo/pxs-manifest.js` 与引用的 `.pxs` 文件存在。
3. 检查页面状态区与 `window.__pf_demo_error`。
4. 重建后使用 Cmd/Ctrl+Shift+R 硬刷新。
5. 滚动到目标卡片；画廊按视口懒加载，离屏卡片会释放句柄。

### DSL 加载失败

- `load` / `loadLibrary` 返回 `0`；立即读取 `pf.dsl.error()`。
- 诊断使用 1-based `line:col: message`。
- 检查换行分隔、profile token、import 名、参数元数据、generator 操作/字段名及源码大小。
- 多场景文件使用 0-based `sceneIndex`；`sceneCount` 返回 0 时调用一次 `load` 并读取诊断。

### 共享视图变化或变空

渲染后重新获取 getter，跨帧保留前调用 `.slice()`。不要在两次渲染之间保留旧的
`ImageData` 或 typed-array 视图。

### 已安装包没有脚本或 demo

这是预期行为。验证工具与 `.pxs` 样例请返回源码仓库。

## 10. 继续阅读

- [唯一 `.pxs` DSL 规范](DSL.md)
- [内部 raw ABI](INTERNAL-ABI.md)
- [公共包 README](../engine/pkg/README.md)
- [项目 README](../README.md)
- [引擎设计](../DESIGN.md)
