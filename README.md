# Pixel Foundry — 像素建模 / 场景 / 动画引擎 + `.pxs` DSL

**一套面向像素创作的全栈引擎**：用 [MoonBit](https://www.moonbitlang.com) 编写、编译为**单个自包含 WebAssembly 产物**；覆盖 **2D / 2.5D / 3D** 经典场景的像素建模、像素场景塑造与像素动画，并提供专属 **`.pxs` 文本 DSL** 降低创作门槛。所有渲染在软件帧缓冲中逐像素完成，零 GPU 管线、零第三方库、零 JS 绘图/DSL 解析。

![.pxs DSL showcase](screenshots/dsl.png)

## 核心定位

- **像素建模**：sprite-stacking skill（四视图 visual hull → 水平切片 → 叠层渲染）、layer sprite 切片、内置切片形状（sphere/torus/cylinder/box/cone）、字符画精灵、法线/自发光、`StackMaterial`（specular / rim / toon bands）、整栈描边。
- **像素场景塑造**：`space=2d` 视差/瓦片/图案/文字；`space=2.5d` 斜视相机 + y-sort + billboard 精灵 + 切片建筑；`space=3d` OrbitCamera 转台 + 世界坐标 + 投影软影。
- **像素动画与时间**：不等长帧 clip（loop/once/pingpong）、切片 clip、`Timeline` 轨道/帧事件回调/混合、确定性 `t/tick` 表达式、固定步长 `PhysicsWorld`。
- **`.pxs` DSL**：palette / sprite / material / model / clip / scene / backdrop / layer / entity / track，解析与编译/渲染全在 wasm 内；错误带 `line:col` 诊断。
- **单 wasm 产物**：`./build.sh` 只产出 `pkg/pixel_foundry.wasm`（零 import，导出 memory + 渲染/DSL 函数），不生成独立 JS 脚本/素材包。

## 交付物

| 路径 | 内容 |
|---|---|
| `*.mbt` | **MoonBit 引擎库 + `.pxs` 编译器/运行时 + 原生能力样例**：像素核心、切片/四视图/形状建模、Stage/相机/材质、时间轴/物理、DSL AST/词法/解析/编译/运行时、WASM 导出；`*_wbtest.mbt` 为白盒单测 |
| `pkg/pixel_foundry.wasm` | **唯一最终编译产物**（自包含、零 import）；`pkg/index.js` + `pkg/index.d.ts` 是可选极薄 JS 封装（不含 DSL 解析/绘图） |
| `docs/DSL.md` | `.pxs` DSL 完整规格：语法、背景操作、三空间、表达式、错误限制、WASM 导出 |
| `demo/dsl.html` + `demo/scenes/*.pxs` | `.pxs` DSL 场景展厅（2D / 2.5D / 3D / physics / rig 五个样例） |
| `demo/showcase.html` | 原生 3D 能力样例（编译进 wasm 的 8 个自动播放场景） |
| `demo/index.html` | 引擎 Labs（原 9 面板：绘图/切片/精灵/Forge/Rig/Blend/Pattern/Snapshot/Animation） |
| `docs/`、`DESIGN.md` | 引擎设计与 DSL 规格 |
| `scripts/smoke.mjs`、`build.sh` | Node 冒烟测试（含直接 wasm `.pxs` 加载渲染校验）、MoonBit wasm release 构建脚本 |

## 运行

```bash
# 1) 浏览器展厅（仓库已带构建产物）
python3 -m http.server 8898
# .pxs DSL 展厅:  http://127.0.0.1:8898/demo/dsl.html
# 原生 3D 样例:    http://127.0.0.1:8898/demo/showcase.html
# 引擎 Labs:      http://127.0.0.1:8898/demo/index.html

# 2) MoonBit 单元测试（32 项）
moon test --target wasm

# 3) Node 冒烟测试（原生表面 + 句柄 SDK + .pxs 2D/2.5D/3D 场景 + 诊断）
node scripts/smoke.mjs

# 4) 重新编译唯一产物 pkg/pixel_foundry.wasm
./build.sh
```

## `.pxs` 快速示例

```text
palette p {
  k #1a1c2c  y #ffcd75  w #f4f4f4  n #29346f  o #ef7d57
}

sprite orb palette=p {
  ".kkkk."
  "kyyyyk"
  "kywywk"
  "kyyyyk"
  ".kkkk."
}

clip bob {
  frames orb
  durations 1.0
  loop loop
}

scene demo 160x90 space=2d {
  backdrop gradient from=n to=o
  backdrop stars count=32 seed=3 y_max=36 color=w
  entity orb clip=bob at=(x="60+10*sin(t*2)", y="30+4*sin(t*4)") scale=2 outline=true
}
```

完整语法见 [`docs/DSL.md`](docs/DSL.md)。五个完整样例在 `demo/scenes/`：
- `2d_garden.pxs` — 2D 视差草地：layer 视差、stars/glow/ellipse/polygon、pattern 瓦片、字符画 clip、track 帧事件（`event_text`）；
- `2.5d_harbor.pxs` — 2.5D 斜视港湾：`slices` 精灵切片小屋（`emissive y` 发光窗）、`cone` 屋顶、`carve` 四视图板条箱、billboard 角色 clip、灯塔与 y-sort/阴影；`clouds`/`water` 背景操作；
- `3d_studio.pxs` — 3D 切片影棚：`sphere/torus/cylinder/box` 形状 + `StackMaterial` 扫掠 + OrbitCamera 转台 + 投影软影；
- `3d_bouncer.pxs` — 3D `physics` 块：8 颗不同材质切片球在 60Hz 固定步长 `PhysicsWorld` 中下落、碰撞、回弹。
- `3d_rig.pxs` — 3D `rig` 层级绑定：多部件切片机器人，part yaw 表达式驱动动画。

## 在 JS 中使用 wasm

最终产物只有 `pkg/pixel_foundry.wasm`；`pkg/index.js` 只是可选薄封装。`.pxs` 加载直接走 wasm 导出：

```js
import { loadPixelFoundry } from './pkg/index.js';

const pf = await loadPixelFoundry(); // 默认 fetch('./pixel_foundry.wasm')
const raw = pf.raw;
const src = new TextEncoder().encode(await (await fetch('./scene.pxs')).text());
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), src.length).set(src);

const handle = raw.pf_dsl_load(src.length, 0, 0);
if (!handle) {
  const ep = raw.pf_dsl_error_ptr(), el = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ep, el)));
}
raw.pf_dsl_render(handle, performance.now());
const w = raw.pf_dsl_size(handle), h = raw.pf_dsl_height(handle);
const rgba = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), w * h * 4);
ctx.putImageData(new ImageData(rgba, w, h), 0, 0);
```

原生能力样例/句柄 SDK 仍保留：`pf.render(timeMs)`、`pf.renderShowcase(timeMs)`、`pf.pixels(name)`、`pf.surface / sprite / anim / stack / clip`（见 `pkg/README.md`、`pkg/index.d.ts`）。

## 引擎模块（核心）

| 文件 | 作用 |
|---|---|
| `color/surface/raster/font/sprite/palette/pattern/snapshot.mbt` | 软件 RGBA 帧缓冲、整数光栅图元、位图字体、2D 精灵/帧动画、调色板置换、图案笔刷、RLE 快照 |
| `stack.mbt` | `SliceStack`、`stack_from_slice_sprites`、`draw_stack(_tilt/reveal/outlined/lit)`、`StackMaterial`（specular/rim/bands）、normals/emissive、`StackClip`、`draw_stack_shaded(_outlined)` |
| `slice_shapes.mbt` / `carve.mbt` / `rig.mbt` | 引擎切片形状（sphere/torus/column/box/cone）、四视图 visual hull、层级 rig |
| `timeline.mbt` / `physics.mbt` | 时间轴轨道/帧事件回调/alpha 感知混合；固定步长 3D 球体物理 |
| `stage.mbt` | `OrbitCamera` 正交轨道相机、`StageEntity`（切片 clip + billboard clip）、`Stage` 深度排序/`sort_bias`/投影软影/`render_stage` |
| `dsl_ast/expr/parser/compile/runtime.mbt` + `sdk_dsl.mbt` | `.pxs` DSL 全套编译器/运行时/WASM 句柄与错误缓冲 |
| `showcase_*.mbt` / `ffi.mbt` | 原生 3D 能力样例与 WASM 表面指针导出 |

## 验证

- `moon check --target wasm`：0 warning / 0 error。
- `moon test --target wasm`：**33 项全过**（既有 24 项 + DSL 表达式/解析诊断/2D/2.5D/3D 场景/Stage billboard/Physics/slice shapes/DSL physics 块 + rig DSL 解析/编译/动画/诊断）。
- `node scripts/smoke.mjs`：原生 8 表面 + canvas API + 句柄 SDK + 五个 `.pxs` 场景（2D / 2.5D / 3D / physics / rig）直接经 wasm 加载渲染（全不透明、颜色数断言）+ 非法 `.pxs` 行列号诊断。
- headless Chromium：`/demo/dsl.html` 加载 5 个 `.pxs` 场景正常、无 console 异常；截图见 `screenshots/dsl.png`（1280×2420）；原生能力样例 `screenshots/showcase.png`（1280×1700）与 Labs 截图 `screenshots/demo.png`（1280×4750）均已更新。
