# Pixel Foundry 使用指南（任务导向主入口）

[中文](#) · [English](USAGE.en.md) · [在线 Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

这份文档按任务组织：先选择浏览器、npm 还是 raw ABI，再完成渲染、帧缓冲读取、验证和 VFX 黄金晋升。三份文档中的入口、路径与生命周期语义以本文件为准；[项目 README](../README.md) 侧重能力与目录总览，[npm 包 README](../engine/pkg/README.md) 侧重发布包 API，[`.pxs` DSL 规范](DSL.md) 侧重语法。

> 除特别说明外，下文命令都从**源码仓库根目录**执行。npm 包只发布运行时文件，不包含 `demo/`、`docs/`、`engine/scripts/` 或 `build.sh`；验证、构建与黄金晋升命令需要源码仓库。

## 1. 选择入口

| 需求 | 推荐入口 | 你会得到什么 |
|---|---|---|
| 直接查看引擎能力、DSL 场景、Creature 和 244 个 VFX | 浏览器展厅 | 无需写代码，使用搜索、分页、清晰度、seed、播放和检查器 |
| 把引擎集成到自己的网页或 Node 程序 | `pixel-foundry-wasm` npm 包 | `loadPixelFoundry()`、`pf.dsl`、`pf.creature`、`pf.vfx` 等高层 API |
| 需要直接操作 wasm 指针、线性内存或新增 ABI | raw ABI | `pf.raw` 导出函数与 `pf.memory`；适合自定义宿主和契约验证 |

大多数使用者应先使用浏览器展厅或 npm 高层 API。只有需要绕过门面、读取原始通道或编写 ABI 契约时才直接使用 raw ABI。

## 2. 启动浏览器展厅

```bash
cd /path/to/pixel-foundry
npm run demo
```

然后打开：

- 统一展厅：<http://127.0.0.1:8898/demo/index.html>
- VFX Foundry：<http://127.0.0.1:8898/demo/index.html#vfx>
- `.pxs` DSL：<http://127.0.0.1:8898/demo/index.html#dsl>
- Creature Foundry：<http://127.0.0.1:8898/demo/index.html#creatures>

不要用 `file://` 或会拦截资源请求的预览容器打开页面。浏览器启动器只接受 `http:` / `https:`；它为 `engine/pkg/index.js` 与 `engine/pkg/pixel_foundry.wasm` 添加时间戳查询参数。如果仍看到旧 HTML，使用 Cmd/Ctrl+Shift+R 硬刷新。

六个面板共享一个 wasm 实例和一个渲染循环。面板在首次切到对应标签时才初始化，隐藏标签不推进渲染；这里的 **lazy display** 指面板懒初始化，不是视口级图片懒加载。

## 3. 操作 VFX Foundry

打开 `#vfx` 后，画廊和检查器由 WASM 绘制，JS 只负责过滤、分页和控制。

| 控件 | 行为 |
|---|---|
| 类别 | 默认 `critters`；选择 `all` 查看全部 21 个类别。类别变化会重新过滤；若当前选中项仍在结果中，页码移到它所在页，否则回到第一页并改选第一个结果。 |
| 搜索 | 对**名称和类别**做不区分大小写的包含匹配，首尾空格会被忽略。每次输入都会重新过滤；选中项仍在结果中时，页码会移到它所在页。 |
| 上一页 / 下一页 | 参考 1× 每页 15 个，放大 2× 每页 9 个；到首尾时按钮禁用。状态区显示当前范围与过滤后的总数。 |
| 选择效果 | 点击画廊卡片。选中卡片有金色边框，详情区显示名称、类别、时长、fps、loop/one-shot、源尺寸和事件时间点；选择会把该效果时间重置为 `0ms`。 |
| Seed | 数值范围 `0..9999`，输入后失焦或回车提交；越界值会被夹到该范围，并立即重绘画廊和检查器。 |
| 播放 / 暂停 | 切换时间推进。暂停时检查器停留在当前时间；切换到其他标签或隐藏浏览器页面也会暂停绘制。 |
| 重启 | 把时间重置为 `0ms` 并重绘。**暂停时重启不会自动恢复播放**；播放时重启会从 `0ms` 继续。 |
| 清晰度（clarity） | `参考 1×` 使用 5×3 画廊；`放大 2×` 使用 3×3 画廊。切换会重新计算分页，但不会改变其他原生能力样例的风格。 |

循环效果在 `durationMs` 处回绕；一次性效果在 `durationMs` 处显示空结束帧，并在该结束帧停留 `450ms` 后重播。

### lazy display 与重绘复用

- **面板懒初始化**：首次激活 VFX 标签时，控制器才加载注册表、创建两个画布并完成首帧；切走后不继续绘制。
- **画廊签名复用**：只有 `clarity / selected / seed / ids / cycle-tick / ended` 签名变化时才重绘画廊。
- **检查器精确时间**：画廊复用字段时，检查器仍按请求的精确 `timeMs` 重绘，不会用 tick-only 早退跳过卡片更新。
- **selected-last**：画廊最后绘制选中卡片，使检查器可以复用同一规范字段。

## 4. 加载 wasm 并渲染

### 4.1 导入方式与默认 wasm 路径

统一使用命名导入；默认导入是等价写法：

```js
// npm 包
import { loadPixelFoundry } from 'pixel-foundry-wasm';
// import loadPixelFoundry from 'pixel-foundry-wasm';
```

源码仓库从仓库根目录提供页面时，改用：

```js
import { loadPixelFoundry } from './engine/pkg/index.js';
```

`loadPixelFoundry(source?)` 默认加载 `engine/pkg/index.js` **同目录**的 `new URL('./pixel_foundry.wasm', import.meta.url)`，不是相对当前页面的 `./pixel_foundry.wasm`。浏览器展厅的启动器则显式传入相对页面的 `../engine/pkg/pixel_foundry.wasm`，并附加缓存破坏查询参数。

| 环境 / 目标 | 传入方式 |
|---|---|
| npm 包或源码仓库的默认产物 | 省略参数：`loadPixelFoundry()` |
| 浏览器自托管 URL | `loadPixelFoundry('/assets/pixel_foundry.wasm')` 或 `loadPixelFoundry(new URL('/assets/pixel_foundry.wasm', location.href))` |
| Node 本地文件 | `loadPixelFoundry('./pixel_foundry.wasm')` 或 `loadPixelFoundry(new URL('./pixel_foundry.wasm', import.meta.url))` |
| 已读取的字节 | `loadPixelFoundry(arrayBuffer)`；`ArrayBufferView` 按自身 `byteOffset` / `byteLength` 读取 |

浏览器仍需通过 HTTP 提供 wasm，不能从 `file://` 页面读取。每次加载都会创建独立实例、内存和 SDK 状态；需要互不干扰的引擎时分别调用 `loadPixelFoundry`。

### 4.2 浏览器完整示例：DSL、Creature、VFX

下面是一个可直接放在通过 HTTP 提供的页面中的完整模块。若使用 npm 包，把导入路径改为 `'pixel-foundry-wasm'`；其余 API 相同。

```html
<script type="module">
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry();
const canvas = document.querySelector('#output');
const ctx = canvas.getContext('2d', { alpha: false });

function blitPixels(pixels, size) {
  canvas.width = size.width;
  canvas.height = size.height;
  ctx.imageSmoothingEnabled = false;
  ctx.putImageData(new ImageData(pixels, size.width, size.height), 0, 0);
}

function blitSurface(name) {
  blitPixels(pf.pixels(name), pf.size(name));
}

// 1) .pxs：加载、渲染、读取帧，然后销毁句柄。
const sceneSource = await (await fetch('./demo/scenes/2d_garden.pxs')).text();
const scene = pf.dsl.load(sceneSource, { sceneIndex: 0 });
if (!scene) throw new Error(pf.dsl.error());
try {
  if (!pf.dsl.render(scene, 1000)) throw new Error('dsl render failed');
  blitPixels(pf.dsl.pixels(scene), pf.dsl.size(scene));
} finally {
  pf.dsl.destroy(scene);
}

// 2) Creature：phase 是 0..1，yaw 是角度，scale 是重渲染倍率。
const creatureSize = pf.creature.frame({
  creature: 0,
  clip: 1,
  phase: 0.25,
  yaw: 90,
  scale: 3,
  style: 7,
  tones: 5,
});
blitPixels(pf.creature.pixels(), creatureSize);

// 3) VFX：先找一个 fire 效果，再读取原生 2× 帧。
const fire = [];
for (let id = 0; id < pf.vfx.count(); id++) {
  if (pf.vfx.category(id) === 'fire') fire.push(id);
}
const effect = fire[0];
const frameSize = pf.vfx.frameAt({ effect, timeMs: 1500, seed: 17, scale: 2 });
blitPixels(pf.vfx.displayPixels(), frameSize);

// 4) VFX 画廊：参考 1× 最多传 15 个 id。
pf.vfx.setClarity(0);
pf.vfx.renderGallery({
  ids: fire.slice(0, 15),
  selected: effect,
  timeMs: 0,
  seed: 17,
});
blitSurface('vfxGallery');

// 5) VFX 检查器：高层 renderLab 始终执行非缓存渲染。
pf.vfx.renderLab({ effect, timeMs: 1500, seed: 17 });
blitSurface('vfxStage');
</script>

<canvas id="output"></canvas>
```

Node 环境通常没有 DOM `ImageData`。在 Node 中使用 `pf.dsl.pixels(handle)`、`pf.creature.pixels()` 或 `pf.vfx.displayPixels()` 读取 `Uint8ClampedArray`，不要调用 `pf.imageData()`。

### 4.3 Node 最小示例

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

const scene = pf.dsl.load(source);
if (!scene) throw new Error(pf.dsl.error());
try {
  if (!pf.dsl.render(scene, 0)) throw new Error('DSL render failed');
  const { width, height } = pf.dsl.size(scene);
  console.log({ width, height, bytes: pf.dsl.pixels(scene).length });
} finally {
  pf.dsl.destroy(scene);
}

const vfxSize = pf.vfx.frameAt({ effect: 12, timeMs: 1500, seed: 17, scale: 2 });
console.log(vfxSize, pf.vfx.displayPixels().length, pf.vfx.generation());
```

### 4.4 跨文件资产库与多场景

高层 API 用 `libraries` 注入已加载的库句柄；嵌套库必须先加载依赖。以下片段接着上例已定义的 `pf` 使用：

```js
const commonSource = await (await fetch('./demo/scenes/assets/common.pxs')).text();
const leafSource = await (await fetch('./demo/scenes/assets/leaf.pxs')).text();
const sceneSource = await (await fetch('./demo/scenes/3d_nested_library.pxs')).text();

const common = pf.dsl.loadLibrary(commonSource);
if (!common) throw new Error(pf.dsl.error());
let leaf = 0;
let scene = 0;
try {
  leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
  if (!leaf) throw new Error(pf.dsl.error());

  const sceneCount = pf.dsl.sceneCount(sceneSource);
  scene = pf.dsl.load(sceneSource, { libraries: [leaf], sceneIndex: 0 });
  if (!scene) throw new Error(pf.dsl.error());
  if (!pf.dsl.render(scene, 1000)) throw new Error('dsl render failed');
  console.log({ sceneCount, size: pf.dsl.size(scene) });
} finally {
  if (scene) pf.dsl.destroy(scene);
  if (leaf) pf.dsl.destroyLibrary(leaf);
  pf.dsl.destroyLibrary(common);
}
```

`sceneIndex` 是 0-based。库句柄和场景句柄各最多 32 个；销毁库时要先销毁依赖它的场景和新库。

### 4.5 直接使用 raw ABI

只有需要手动管理 wasm 内存时才使用这段代码。它包含完整的加载、raw/memory 初始化、错误读取和销毁步骤：

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry();
const raw = pf.raw;
const source = await (await fetch('./demo/scenes/2d_garden.pxs')).text();
const bytes = new TextEncoder().encode(source);

if (bytes.length > raw.pf_dsl_buffer_cap()) {
  throw new Error('scene source exceeds the 64 KiB DSL buffer');
}
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), bytes.length).set(bytes);

const handle = raw.pf_dsl_load(bytes.length, 0, 0);
if (!handle) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
}

try {
  if (!raw.pf_dsl_render(handle, 1000)) throw new Error('dsl render failed');
  const width = raw.pf_dsl_size(handle);
  const height = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(
    pf.memory.buffer,
    raw.pf_dsl_pixels(handle),
    width * height * 4,
  );
  // rgba 是借用视图；需要跨渲染保存时使用 rgba.slice()。
  console.log({ width, height, rgba });
} finally {
  raw.pf_dsl_destroy(handle);
}
```

浏览器 VFX 控制器优先使用 raw `pf_vfx_render_lab_cached(effect, timeMs, seed)`；它只复用规范效果字段，命中后仍按精确 `timeMs` 重绘检查器。旧 wasm 没有该导出时，控制器回退到高层 `pf.vfx.renderLab()`。

## 5. Scratch 视图、复制与 generation

### 5.1 哪些数据是借用视图

以下 getter 都返回指向 WASM linear memory 的类型化数组视图，门面不会为每次读取复制数据。下一次相关渲染可能覆盖、原位更新或替换底层存储；WASM memory 增长也会使旧视图失效。需要跨帧保存时，在下一次渲染前 `.slice()`。

| API | 生命周期 | 跨帧保存时 |
|---|---|---|
| `pf.dsl.pixels(handle)` | 当前场景句柄的帧缓冲；下一次该场景渲染会更新，销毁句柄后不可再读 | `.slice()` |
| `pf.creature.pixels()/indices()/palette()` | 共享 Creature 循环帧 scratch；下一次 Creature 帧渲染会更新 | `.slice()` |
| `pf.creature.action*` / `pf.creature.effect*` | 共享动作 / 特效 scratch；下一次对应渲染会更新 | `.slice()` |
| `pf.vfx.pixels()/displayPixels()/indices()/palette()/light()/coverage()/debug()` | 共享 VFX scratch；下一次 VFX 渲染可能更新或替换 | `.slice()` |
| `pf.vfx.fieldDisplay()` | 合成前 raw `CreatureField.display`；同尺寸成功 store 会**原位更新**已有视图 | 必须 `.slice()`，不能只保留引用 |
| `pf.imageData(name)` / `pf.pixels(name)` | 命名卡片或画廊的 wasm 帧缓冲；下一次对应渲染会更新 | 立即 `putImageData`，或复制字节 |

`ImageData` 构造也是视图，不复制底层字节。渲染后重新获取视图，不要长期缓存旧的 `memory.buffer` 视图。例如：

```js
const effect = 12;
const size = pf.vfx.frameAt({ effect, timeMs: 1500, seed: 17, scale: 2 });
const savedPixels = pf.vfx.displayPixels().slice();
const savedFieldDisplay = pf.vfx.fieldDisplay().slice();
const savedCoverage = pf.vfx.coverage().slice();
console.log(size, savedPixels.length, savedFieldDisplay.length, savedCoverage.length);
```

回归脚本会在任何后续渲染前立即哈希所有通道，避免字段池复用污染样本。

### 5.2 用 generation 判断成功

`pf.vfx.generation()` 是**成功写入 scratch 的单调代际**，不是渲染调用次数：

```js
const effect = 12;
const before = pf.vfx.generation();
try {
  pf.vfx.frameAt({ effect: -1, timeMs: 0, seed: 17, scale: 1 });
} catch (error) {
  console.log('expected failure:', error.message);
}
const afterFailure = pf.vfx.generation(); // 与 before 相同

const size = pf.vfx.frameAt({ effect, timeMs: 1500, seed: 17, scale: 2 });
const afterSuccess = pf.vfx.generation(); // before + 1
```

失败渲染不会推进 generation，也不会覆盖当前 scratch。`frameAt` 成功 store 后加一；raw cached inspector 命中且无需重新 store 时，generation 可以保持不变，但卡片仍已按精确时间重绘。

### 5.3 句柄与实例生命周期

- Scratch 不是需要显式销毁的句柄。释放整个 `pf` 实例（停止引用并等待 GC，或在 Worker 中终止 Worker）才会释放它；没有 `pf.destroy()`。
- DSL 场景必须先于其依赖的资产库销毁；库句柄在场景编译时提供资产快照，但不要在任何场景仍使用它时提前销毁。
- `pf.surface / sprite / anim / stack / clip` 使用对应的 `destroy(handle)`；其他带句柄的 SDK 也按各自 `destroy` / `destroyAtlas` 释放。
- 不要在销毁句柄后继续读取其内存视图。

## 6. 清晰度（clarity）与 1× / 2× 帧

**清晰度（clarity）**是画廊布局与画廊渲染目标模式；**`scale`**是 `frameAt` 的单帧渲染参数。两者独立：`setClarity(1)` 不会把所有直接帧读取都变成 HD。

| 模式 | 画廊画布 | 网格 / 每页容量 | 支持 HD 的效果实际帧 |
|---|---|---|---|
| `setClarity(0)` 参考 1× | 960×540 | 5×3 / 15 | 160×120 |
| `setClarity(1)` 放大 2× | 960×840 | 3×3 / 9 | 320×240；回退效果仍为 160×120 |

- `setClarity()` 返回画廊高度，只切换画廊布局与画廊渲染目标；直接读取帧时使用 `pf.vfx.frameAt({ scale: 1 | 2 })`。
- `pf.vfx.frame()` 始终是规范 1×；`frameAt()` 只接受 `scale` 1 或 2，并返回**实际**尺寸。
- 当前 244 个效果中，230 个支持原生 2× HD。14 个回退效果是：`Cartoon POW`、`Impact frame`，以及 12 个 critter（Bat、Bird、Butterfly、Eyeball、Fish school、Flying skull、Frog、Ghost、Jellyfish、Slime、Snake、Wisp）。
- 2× 画廊会把回退效果放大到卡片尺寸，但 `frameAt({ scale: 2 })` 对它们仍返回 160×120。检查返回值，而不是假设所有 2× 都是 320×240。
- `renderGallery` 忽略超过当前页容量的 id；参考 1× 最多 15 个，放大 2× 最多 9 个。

## 7. 验证与 VFX 黄金生命周期

### 7.1 当前快照：不晋升黄金的验收

以下命令只读验证仓库自带产物与冻结快照，不写黄金或 manifest：

```bash
# DSL：递归加载库依赖，对每个场景渲染 0/1000/2000ms。
node engine/scripts/preflight.mjs --all --times=3

# 引擎、句柄 SDK、Indexed Art 与基础黄金。
node engine/scripts/smoke.mjs
node engine/scripts/art-acceptance.mjs --tick=0

# Creature：循环、动作、接触冻结、状态和纯函数特效。
node engine/scripts/creature-acceptance.mjs
node engine/scripts/creature-action-acceptance.mjs
node engine/scripts/creature-effect-acceptance.mjs

# VFX：244 个效果、21 类别、732 事件、循环接缝、空结束帧和确定性 seek。
node engine/scripts/vfx-acceptance.mjs

# Raw ABI 与浏览器检查器重绘契约。
node engine/scripts/check-raw-abi.mjs
node engine/scripts/vfx-ui-contract.mjs
# Respawn 静态 guard 当前通过；运行时 fixture 失败，见 §8，不计入通过项。
node engine/scripts/vfx-respawn-contract.mjs --static
# node engine/scripts/vfx-respawn-contract.mjs

# 主回归与 raw 不变量：使用仓库内 canonical manifest。
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
```

需要导出 PNG 时，把输出目录放在 `/tmp`，例如 `node engine/scripts/vfx-acceptance.mjs --png=/tmp/pf-vfx-contact --zoom=2`。`--png` 会写文件；不加则只验证。

### 7.2 五种操作分别做什么

| 操作 | 作用 |
|---|---|
| `--write-candidate <path> [--baseline <path>]` | 捕获当前 wasm 的 244 effects / 2054 frames，只写临时候选。 |
| `--diff <baseline> <candidate> --out <manifest>` | 比较两个 capture，写带自身 SHA-256 的变更清单。baseline 不存在时也会生成初始化清单；本指南统一用 `--init` 明确首次初始化意图。 |
| `--init <candidate> --out <manifest>` | 为**不存在**的目标生成受控初始化清单；要求 candidate 已带 pre-change provenance。 |
| `--promote <candidate> <baseline> --manifest <manifest>` | 重新校验 candidate、baseline、policy、manifest、companion、当前 WASM SHA 和完整逐帧 diff，然后原子晋升。初始化使用 no-replace，已有目标会失败。 |
| `--check <baseline> --manifest <manifest>` | 只读重新捕获并比较，要求 baseline 就是 manifest 记录的已晋升 candidate，且没有未批准变化。 |

主回归使用 `pixel-foundry.vfx-regression.v2`，raw 使用 `pixel-foundry.vfx-raw-invariant.v2`。**不要把主回归 golden 当作 raw candidate 的 `--baseline`。**

manifest 记录 baseline/candidate/policy/companion 的 SHA、WASM SHA、逐帧 before/after 和 `performanceBaselineSha256`。任何一方黄金晋升后，另一方 manifest 的 companion SHA 可能过期，必须刷新。

### 7.3 首次 raw baseline

前提：`engine/scripts/vfx-golden.json` 已存在，`engine/scripts/vfx-raw-golden.json` 尚不存在，并已保留 pre-change oracle/WASM。

第一条 raw candidate **省略 `--baseline`**：raw 模式会自动读取 companion 主黄金作为 provenance，candidate 本身仍是 raw schema。显式传 `--baseline engine/scripts/vfx-golden.json` 会因 schema 不匹配而失败。

```bash
work=$(mktemp -d /tmp/pf-raw-init.XXXXXX)

# 1) 首次 raw candidate：省略 --baseline，由 companion 主黄金提供 provenance。
node engine/scripts/vfx-raw-invariant.mjs --write-candidate "$work/raw-candidate.json"
node engine/scripts/vfx-raw-invariant.mjs --init "$work/raw-candidate.json" --out "$work/raw-init-manifest.json"
# init 目标必须不存在；promote 使用原子 no-replace 创建。
node engine/scripts/vfx-raw-invariant.mjs --promote "$work/raw-candidate.json" engine/scripts/vfx-raw-golden.json --manifest "$work/raw-init-manifest.json"

# 2) raw golden 已存在；为同版本主黄金生成 companion 指向新 raw golden 的 manifest。
node engine/scripts/vfx-regression.mjs --write-candidate "$work/main-candidate.json" --baseline engine/scripts/vfx-golden.json
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json "$work/main-candidate.json" --out "$work/main-manifest.json"
# 审阅 $work/main-manifest.json 后再执行：
node engine/scripts/vfx-regression.mjs --promote "$work/main-candidate.json" engine/scripts/vfx-golden.json --manifest "$work/main-manifest.json"

# 3) 刷新 raw manifest 的 companion SHA，并更新 canonical raw manifest。
node engine/scripts/vfx-raw-invariant.mjs --diff engine/scripts/vfx-raw-golden.json engine/scripts/vfx-raw-golden.json --out "$work/raw-manifest.json"
node engine/scripts/vfx-raw-invariant.mjs --promote engine/scripts/vfx-raw-golden.json engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"

# 4) 使用实际审阅过的临时 manifest 做最终只读检查。
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest "$work/main-manifest.json"
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"
```

两个检查都应输出 `VFX CONTRACT OK: 244 effects, 2054 frames, policy vfx-raw-frame-v2@2, ...`。首次 raw init 本身不会刷新主回归 manifest，所以不要在第 1 步后直接用旧主 manifest 检查。

若主黄金也不存在，先由维护者建立受控 oracle；不要手工伪造 provenance 或绕过初始化契约。

### 7.4 已有 raw / regression baseline 的变更

下面顺序保证 companion SHA 最终一致：先晋升主黄金，再晋升 raw 黄金，最后刷新主 manifest。所有候选和清单放在新的 `/tmp` 目录。

```bash
work=$(mktemp -d /tmp/pf-vfx-review.XXXXXX)

# 1) 捕获两个 schema 各自的候选。
node engine/scripts/vfx-regression.mjs --write-candidate "$work/main-candidate.json" --baseline engine/scripts/vfx-golden.json
node engine/scripts/vfx-raw-invariant.mjs --write-candidate "$work/raw-candidate.json" --baseline engine/scripts/vfx-raw-golden.json

# 2) 审阅主回归逐帧 diff 后晋升主黄金。
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json "$work/main-candidate.json" --out "$work/main-manifest.json"
# 审阅 $work/main-manifest.json 后再执行：
node engine/scripts/vfx-regression.mjs --promote "$work/main-candidate.json" engine/scripts/vfx-golden.json --manifest "$work/main-manifest.json"

# 3) 主黄金已更新，再生成 raw manifest，使其 companion 指向新主黄金。
node engine/scripts/vfx-raw-invariant.mjs --diff engine/scripts/vfx-raw-golden.json "$work/raw-candidate.json" --out "$work/raw-manifest.json"
# 审阅 $work/raw-manifest.json 后再执行：
node engine/scripts/vfx-raw-invariant.mjs --promote "$work/raw-candidate.json" engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"

# 4) raw 黄金已更新；刷新主 manifest 的 companion SHA。
#    这一步像素 diff 为 0，但会重新密封 companion/performance 引用。
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json "$work/main-candidate.json" --out "$work/main-final-manifest.json"
node engine/scripts/vfx-regression.mjs --promote "$work/main-candidate.json" engine/scripts/vfx-golden.json --manifest "$work/main-final-manifest.json"

# 5) 使用实际审阅过的临时 manifest 做最终只读检查。
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest "$work/main-final-manifest.json"
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"
```

注意：

- 主模式 `--promote` **不会**更新 `engine/scripts/vfx-change-manifest.json`。最终检查不要误用该 canonical 路径，除非你确实更新并审阅了它。
- raw 模式 `--promote` 会额外刷新 `engine/scripts/vfx-raw-manifest.json`，但上面的最终检查仍使用临时审阅清单，路径更明确。
- 当前路径保护覆盖两个 golden 和主 canonical manifest；`engine/scripts/vfx-raw-manifest.json` 尚未纳入保护集合。不要把它用作 candidate、diff 或 init 的输出路径。
- 如果候选生成后重新构建了 wasm，`--promote` 会拒绝旧候选。重新 `--write-candidate` 和 `--diff`，不要手改 SHA。

### 7.5 重建、完整门禁与性能边界

`engine/pkg/pixel_foundry.wasm` 与 `_build` 由唯一构建 owner 串行写入；`build.sh` 使用 `_build/pixel-foundry-build.lock` 的 `flock` 互斥，并原子更新 SHA sidecar。不得并行构建或覆盖同一产物。若重建后 WASM SHA 改变，必须先按 7.3 或 7.4 完成候选审阅与黄金晋升，再运行只读 `--check`。

```bash
moon -C engine check --target wasm
moon -C engine test --target wasm
./build.sh
# 仅在有意的 ABI 变更时生成 raw-abi 标记区；常规验证不要运行 --write。
# node engine/scripts/check-raw-abi.mjs --write
node engine/scripts/check-raw-abi.mjs

# 再运行 7.1 的全部命令，以及 JS-only Holy loader 与批准的性能门禁。
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre-ws3.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json

# 辅助报告比较，不替代上面的批准门禁；baseline 必须是事先保存的测量文件。
node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json
```

画廊 bench 直接调用非缓存 `pf.vfx.renderGallery` / `pf.vfx.renderLab`，**不经过** `demo/vfx-app.js` 的画廊签名提前返回或 raw `pf_vfx_render_lab_cached` 分支；因此它证明的是 WASM gallery/card/lab/selected-seed 工作负载的像素与性能门禁，不能单独证明浏览器 lazy display / cached inspector 路径无性能回归。浏览器 smoke 验证这些路径的行为与像素一致，`vfx-ui-contract.mjs` 只做源码级 exact-time 检查，二者都不是该浏览器路径的性能门禁。

一般渲染基准可用 `node engine/scripts/bench.mjs --frames=500`；它报告 ms/frame 与 fps，不替代 VFX 批准门禁。

## 8. 已知限制

| 主题 | 限制 / 边界 |
|---|---|
| npm 发布物 | 只包含 `index.js`、`pixel_foundry.wasm`、`index.d.ts`、`README.md`、`README.en.md`、`LICENSE` 和 `package.json`；`demo/`、`docs/`、`engine/scripts/`、`build.sh` 不在包内。包 README 中的源码仓库链接在 installed package 中不可用。 |
| 浏览器加载 | 必须使用 HTTP；`file://` 与会拦截资源的预览容器不受支持。 |
| DSL | 单源文件 65536 字节；最多 32 个场景句柄和 32 个库句柄；表达式深度 128；分辨率 1..2048；仅支持声明式语句，无用户函数、条件或循环。 |
| Profile token | 合法值为 `legacy`、`indexed`、`indexed_dither`、`rgb565`；`indexed16` / `indexed32` 是场景名或颜色预算描述，不是 profile。 |
| 2× 帧 | 14 个效果保留 160×120 回退；始终使用 `frameAt` 返回的尺寸。 |
| Scratch | getter 返回借用视图；跨帧保存必须复制。`fieldDisplay` 同尺寸 store 会原位更新。 |
| 性能门禁 | gallery bench 不覆盖浏览器画廊签名复用与 raw cached inspector；UI 契约是源码级检查，不是性能门禁。 |
| Respawn 运行时契约 | 2026-12-23 文档核对时，`node engine/scripts/vfx-respawn-contract.mjs --static` 通过，但不带 `--static` 的运行时 fixture 失败：1100ms 六个 reviewed column 均未满足 single raw display/coverage composite，1200ms 该列数为 0（预期至少 6）。修复前不要把 Respawn 运行时契约计为通过。 |
| 浏览器诊断 | 记录环境未提供 console/log/exception 读取能力；可见错误标志正常不等于“无控制台错误”。 |
| Raw manifest 路径 | `engine/scripts/vfx-raw-manifest.json` 未被 canonical 路径保护覆盖，且 raw promote 会自动更新它；不要作为临时输出。 |
| 主 manifest 路径 | 主 promote 不自动更新 `engine/scripts/vfx-change-manifest.json`；最终 check 必须使用实际晋升的 manifest。 |

## 9. 故障排查

### 页面空白或一直加载

1. 确认使用 `python3 -m http.server`，URL 是 `/demo/index.html`，不是 `file://`。
2. 确认仓库根目录正确，`engine/pkg/index.js`、`engine/pkg/pixel_foundry.wasm` 和对应 `demo/*.js` 都存在。
3. 查看页面状态区或画布错误占位；调试时可读取 `window.__pf_demo_error`、`window.__pf_vfx_error`、`window.__pf_vfx_ready`。
4. 硬刷新。启动器已为脚本和 wasm 加时间戳，但旧 HTML 仍可能被缓存。
5. 如果只有其他标签空白，先切到该标签：面板是懒初始化的，未激活不代表加载失败。

### 旧缓存或 ABI 不匹配

- 确保 `engine/pkg/index.js` 与 `engine/pkg/pixel_foundry.wasm` 来自同一次构建。
- `incompatible wasm: missing function export ...` 通常是旧 wasm 配新门面；重新加载两者，必要时由唯一构建 owner 运行 `./build.sh`。
- npm 安装包没有 `engine/scripts/` 和 `demo/`；找不到验证脚本时，回到源码仓库执行。

### DSL 加载失败

- 高层 `pf.dsl.load()` / `loadLibrary()` 失败返回 `0`，不会自动抛出语法错误；立即读取 `pf.dsl.error()`。
- 诊断格式为 `line:col: message`，行号从 1 开始。
- 合法 profile token 是 `legacy`、`indexed`、`indexed_dither`、`rgb565`。`indexed16` / `indexed32` 不是 profile。
- 常见限制：单源文件 65536 字节、最多 32 个场景句柄和 32 个库句柄、表达式深度 128、块内语句换行分隔。
- `import` 名称必须与 `library <name>` 完全一致；嵌套库要先加载依赖库。
- 多场景文件用 `sceneIndex` 选择 0-based 场景；`sceneCount()` 为 0 时调用一次 `load()` 以取得原始诊断。

### 共享视图突然变化或为空

- 不要在两次渲染之间保留 `pf.vfx.*`、`pf.creature.*` 或 `pf.imageData()` 的借用引用。
- 需要保留旧帧时，在下一次渲染前 `.slice()`；`fieldDisplay()` 同尺寸 store 会原位更新，尤其不能只保存引用。
- 需要确认 VFX 是否成功 store，比较渲染前后的 `pf.vfx.generation()`；失败时 generation 不变。

### 2× 尺寸不符合预期

- 先确认调用的是 `frameAt({ scale: 2 })`，不是 `frame()`；后者固定 1×。
- 检查返回的 `size`。14 个回退效果在 2× 仍是 160×120。
- `setClarity(1)` 改变的是画廊布局；它不会把所有直接帧读取都变成 HD。

### raw candidate 报 schema 不匹配

错误示例：

```text
VFX RAW INVARIANT FAILED: capture schema/hash/policy contract differs from pixel-foundry.vfx-raw-invariant.v2
```

原因通常是 raw candidate 收到了主回归 baseline。首次 raw 初始化省略 `--baseline`；已有 raw golden 后传 `--baseline engine/scripts/vfx-raw-golden.json`。

### companion SHA 不一致

错误文本可能包含：

```text
companion golden baseline SHA/WASM provenance differs from the change manifest
```

原因通常是先晋升了一方黄金，却仍使用晋升前生成的另一方 manifest。按 7.3 或 7.4 的顺序重新生成 diff/manifest，并对已晋升的一方执行一次同 candidate / 同 baseline 的 no-op promote 来刷新 companion。不要手改 manifest SHA。

### 最终 check 提示 baseline 不是 manifest 中的 candidate

通常是 manifest 路径用错，或 baseline 尚未被该 manifest 晋升。使用 7.3 或 7.4 产生的实际临时 manifest，不要默认检查 `engine/scripts/vfx-change-manifest.json`。

### promote 提示 WASM SHA 或目标已存在

- `current engine/pkg/pixel_foundry.wasm SHA differs from the reviewed candidate`：候选后重新构建了 wasm，重新捕获和 diff。
- `initialization target already exists`：init promote 是 no-replace；已有目标时改用普通 diff/promote 生命周期。

## 10. 继续阅读

- [项目 README](../README.md)：完整能力、目录结构、构建与集成门禁。
- [npm 包 README](../engine/pkg/README.md)：发布包 API、TypeScript 类型和包内使用方式。
- [`.pxs` DSL 规范](DSL.md)：语法、profile、资产库、限制和 raw 导出。
