# Pixel Foundry — 像素建模 / 场景 / 动画引擎 + `.pxs` DSL

[![CI](https://github.com/asdshuaishuai/pixel-foundry/actions/workflows/ci.yml/badge.svg)](https://github.com/asdshuaishuai/pixel-foundry/actions/workflows/ci.yml)
[![Demo](https://img.shields.io/badge/demo-live-brightgreen)](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

**中文** · [English](README.en.md) · [在线 Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

**一套面向像素创作的全栈引擎**：用 [MoonBit](https://www.moonbitlang.com) 编写、编译为**单个自包含 WebAssembly 产物**；覆盖 **2D / 2.5D / 3D** 经典场景的像素建模、像素场景塑造与像素动画，并提供专属 **`.pxs` 文本 DSL** 降低创作门槛。所有正常渲染在软件帧缓冲中逐像素完成，零 GPU 管线、零第三方库、零 JS 帧绘制/DSL 解析（加载失败时 JS 仅绘制错误占位图）。

![.pxs DSL showcase](screenshots/dsl.png)

## 仓库结构

Pixel Foundry 使用 monorepo 布局，引擎与浏览器演示是两个独立子项目：

```text
pixel-foundry/
├── engine/          # MoonBit 引擎、WASM 包、测试、验收与示例
├── demo/            # 无构建步骤的浏览器演示子项目
├── docs/            # DSL、使用手册与研究文档
├── screenshots/     # 视觉验收截图
├── package.json     # 根工程编排命令
├── build.sh         # 兼容构建入口，委托 engine/build.sh
├── LICENSE          # Apache License 2.0
└── .github/         # GitHub Actions CI
```

常用命令：

```bash
npm run build      # 构建 engine/pkg/pixel_foundry.wasm
npm test           # MoonBit WASM 白盒测试
npm run demo       # 启动 http://127.0.0.1:8898/demo/index.html
npm run verify     # 完整构建、测试、ABI、smoke、preflight 与 VFX 门禁
```

## 快速导航

| 我想… | 入口 |
|---|---|
| 打开浏览器展厅 | [浏览器五步启动](#浏览器五步启动) |
| 安装 npm 包 / 查 API | [npm / 包入口](#npm--包入口)、[包 README](engine/pkg/README.md)、[TypeScript 声明](engine/pkg/index.d.ts) |
| 写 `.pxs` DSL | [DSL 快速路径](#pxs-dsl-快速路径)、[完整语法](docs/DSL.md)、[English](docs/DSL.en.md) |
| 用 Creature / VFX API | [Creature 快速路径](#creature-foundry-快速路径)、[VFX 快速路径](#vfx-foundry-快速路径) |
| 运行源码验证 | [源码仓库验证](#源码仓库验证)、[最终指标](#验证) |
| 排查启动 / 回归错误 | [常见错误](#常见错误) |
| 按任务查完整操作说明 | [docs/USAGE.md](docs/USAGE.md)、[English](docs/USAGE.en.md)（任务导向主入口） |

## 核心定位

- **像素建模**：sprite-stacking skill（四视图 visual hull → 水平切片 → 叠层渲染）、layer sprite 切片、内置切片形状（sphere/torus/cylinder/box/cone）、字符画精灵、法线/自发光、`StackMaterial`（specular / rim / toon bands）、整栈描边。
- **像素场景塑造**：`space=2d` 视差/瓦片/图案/文字；`space=2.5d` 斜视相机 + y-sort + billboard 精灵 + 切片建筑；`space=3d` OrbitCamera 转台 + 世界坐标 + 投影软影。
- **像素动画与时间**：不等长帧 clip（loop/once/pingpong）、切片 clip、`Timeline` 轨道/帧事件回调/混合、确定性 `t/tick` 表达式、固定步长 `PhysicsWorld`、闭式粒子发射器 `particle`、屏幕后期 `effect`（vignette/scanlines/tint）。
- **数学图形层**：参数/解析曲线（直线、抛物线、心形线、玫瑰线）、Bézier / clamped B-spline、Fourier 轮廓重建、Koch 雪花 / Mandelbrot、L-system 分形植物、value noise / fBm 云层与量化地形。
- **像素质量与噪声**：确定性 4×4 覆盖率直线、8-subscanline 多边形 AA、设备空间自适应 Bézier、Perlin/Simplex/fBm/ridged 噪声。
- **Pixel HQ**：确定性 HQ2x/HQ3x/HQ4x 像素艺术放大；整数 YUV 相似度 + 对角边子像素角切，保持 1px 线条、水平/垂直边与孤立像素锐利，斜边/圆弧平滑；`pf.hq.scale(surfaceHandle, 2|3|4)` 可放大任意引擎 Surface。
- **FieldKit 程序化素材**：D2M1N3 多项式高度场、解析梯度/地形法线、ridged 地形、marble/wood/stone 像素纹理。
- **WarpGraph**：静态域扭曲图、forward-mode AD、解析 Jacobian/法线、marble/cloud/stone/swirl/terrain 预设。
- **CurveCore**：double 精度折线、L∞ 点段距离、离散/sampled Fréchet、弧长重采样、miter offset、dash 与确定性简化。
- **SDF Atlas**：闭合 contour 烘焙、固定点有符号距离场、双线性采样、shelf packing、图标/字体/描边/glow 基础。
- **SlicePBR**：切片法线驱动的 metallic-roughness BRDF（GGX / Smith / Schlick Fresnel）与 dielectric coat lobe；旧式量化材质路径保持兼容。
- **Slice Transmittance**：光侧 depth atlas、Beer-Lambert 透射率、front-to-back premultiplied alpha 与 4/8 方向确定性 visibility 采样软阴影（非物理圆盘 BRDF 积分）。
- **Fourier Contour**：固定 radix-2 FFT、周期弧长重采样、低通滤波、轮廓 morph 与 epicycle；旧 DFT 路径保留为参考。
- **GrammarTurtle 3D**：Vec3 朝向帧、yaw/pitch/roll、branch stack、枝宽衰减、tropism、叶片与 derivation-step 生长。
- **Grid Laplacian**：right-triangle cotangent/grid 权重、固定 Jacobi 平滑、曲率感知描边与 isolated/hole 清理。
- **Projective Geometry**：齐次点、Plücker 直线、平面 join/meet、slice plane 与六面 light/view frustum。
- **Fractal Flames**：固定 seed/样本数、仿射与非线性 variation、log-density 色调映射、低分辨率像素预览。
- **IBL / SDF 软阴影**：确定性环境 glint、低分辨率 contact-shadow atlas，默认关闭以保持旧黄金图。
- **`.pxs` DSL**：palette / sprite / material / model / rig / clip / scene / backdrop / layer / entity / track / physics / particle / effect；支持**多场景源文件共享资产**、**跨文件与嵌套资产库**（load-order flatten）、命名材质复用与多错误聚合诊断。
- **Indexed Art Core**：OKLab 感知量化、4/8bpp `IndexedSurface`、命名 ramp、Bayer/Floyd–Steinberg、off-palette lint；DSL 支持 `legacy/indexed/indexed_dither/rgb565` profile，并提供 16/32/64 色纯编码沙丘遗迹关键帧与 12fps 行走/围巾/沙尘/飞鸟动画。
- **Creature Foundry**：生物是一棵矢状面内的骨骼树（锥形胶囊 / 圆角盒），谐波关键帧做 FK，正交 yaw 投影把每根骨骼解成精确的端面椭圆（`splayed(z)` 让鳍 / 足沿骨长向观察者展开，扁体转身后变薄、指向观察者时退化为自身截面），再做深度缓冲的 2D SDF 扫描（Quilez round cone、多项式 smin 关节、随视角开合的剪切开口）、2.5D 光照与骨骼空间材质图案，最后走像素艺术后处理（5 阶 OKLab 色阶、选择性描边、边缘光破线、AA 环）。输出 RGBA 与调色板索引（`material * 5 + stop`），`tones` 是严格的逐材质色数上限。内置旅人 / 狐狸 / 飞鸟 / 锦鲤 / 甲虫 / 幼苗 / 溪蟒 / 沼泽跳兽 / 幕蛾 / 角守卫，均有 idle 与动作循环和绕轮廓中心的 360° 转身；动物保留近远双眼，植物使用骨骼空间叶脉与无眼结构。旅人有独立头脸 / 鼻口、兜帽开口、双肩披风、腰带扣、袍摆镶边、三段手臂与靴子；狐狸有胸 / 腰 / 臀、楔形头、口鼻、颊毛与关节四肢；飞鸟有独立头颈、上下喙、覆羽 / 飞羽和扇尾；锦鲤有宽阔头部、锥形躯干、鳃盖、口唇 / 触须、背鳍射线与尾柄；甲虫有独立前胸背板 / 头部、带中缝的鞘翅、三节足与棒状触角；幼苗有锥形树干、交替分枝、叶脉叶片、三根与卷须；溪蟒有 11 段行进波脊柱、背鳍射线、腹带与分叉舌；沼泽跳兽有喉囊增益、折叠后肢、蹼趾与低矮背冠；幕蛾有前后翅分层、翅脉 / 眼斑、棒状触角与爆发—滑翔节奏；角守卫有重甲胸背、角 / 獠牙、三段手臂、宽站姿与装甲尾。十种生物还各有一个独立于循环 clip 的固定 tick 特写动作（Strike / Pounce / Dive / Dash / Charge / Seed Shot / Serpent Strike / Croak / Wing Slash / Ground Slam），包含预备、接触、命中冻结、恢复与震动；草靶使用独立字段池做弹簧摆动、闪光、颤振与碎草。尘土、火花、碎屑和水花使用身体锚点与独立 emission 光缓冲；燃烧 / 冰冻 / 中毒 / 电击按当前身体像素附着。另有 6 个独立 30 fps 纯函数特效（HIT SPARK / SWORD SLASH / SHIELD BLOCK / FROST NOVA / LIGHTNING STRIKE / FIRE PILLAR），以命名事件组织蓄力、接触、重击与消散，颜色索引与 emission 光缓冲分离，任意 seek 只由 `(effect, tick, seed)` 决定。眼睛是贴合头部表面的 2×2 暗珠 + 单像素高光，眨眼保留一行眼线；所有生物在 16 向转身时都保留至少 1px 帧边距。
- **VFX Foundry**：独立栏目内编译 244 个参考项目效果条目、21 个类别与 732 个规范事件。通用索引帧、6 条 5 阶 palette-local ramp、独立 emission、160×120 / 30 fps 纯时间渲染、循环接缝与一次性结束帧契约均已实现；第二轮 fidelity 重做移除通用类别占位，改为 53 个专用源配方文件。第三轮清晰度修复加入 `display` 合成缓冲、4×4 ordered Bayer、无偏色 VFX ramp 与 additive light 主视图，并修复蝙蝠 / 鸟 / 蝴蝶 / 眼球的动画时钟。第四轮造型审计修正青蛙 / 幽灵描边级联成黑块的问题，补齐鸟的橙色胸腹、放大青蛙本体、收紧眼球、重排鱼群、放大水母 / 幽灵光晕、缩小并居中溪蟒；emission 按类别分离，critter 按对象 25–75%、非生物特效 120%。第五轮网格修复增加独立 `coverage` 显示缓冲：索引 QA 仍保留 ordered Bayer，主视图使用连续覆盖；天空改为显示端连续插值，2× 放大后不再出现规则网点。12 个 critter 使用独立配色、场景背景 / 地面、原始解剖结构与次级运动，画廊默认展示 critters。960×540 画廊以 5×3 卡片、原生 1× 帧缩放显示，清晰度可在 1× 与放大 2× 间切换；检查器 colour/emission 为 1×；水母、史莱姆、溪蟒与 Wisp 恢复原生坐标绘制，避免几何预缩放产生不规则网格。第七轮补齐逐配方调色板（自然、灵火、科幻、UI、转场、近战、冲击、投射物、状态、生成、神圣），并为天气 / 水 / 冰 / 闪电 / 奥术 / 神圣 / 暗影提供真实 320×240 的 2× HD 重渲染路径；display 半透明层改为 Porter-Duff source-over。第八轮恢复 Impact frame 纯黑白、转场独立 ink 与全部 12 个 critter 的作者色板，并把 2× HD 真目标重渲染扩展到 230/244 个效果：状态 / 自然 / 生成使用参考画布留白和源像素块填充，动作 / 近战 / 命中 / 投射物与火焰 / 爆炸按源坐标重采样，科幻 / UI / 拾取 / 转场按画布缩放并在目标分辨率填充；仅 12 个 critter、Impact frame 与 Cartoon Pow 保留原生 1× 回退。第九轮加入可直接读取原生帧的 `pf.vfx.frameAt`（1×/2×）与 `coverage` 通道，并用 244 效果 / 2054 帧的版本化 coverage policy 黄金锁定 Holy 等配方；第十轮契约加入 raw `fieldDisplay`、单调 `generation`、palette/materials 哈希与两阶段 candidate/diff/manifest/promote 工作流。原生能力样例的风格不受 VFX 清晰度切换影响。第十一轮加入 `pf_vfx_render_lab_cached` 与画廊字段签名复用：画廊按 clarity / selected / seed / ids / cycle-tick / ended 判断是否重绘，selected 单元格最后绘制；WASM 的单条目 field cache 按 generation / effect / seed / cycle tick / ended 失效，检查器卡片始终按精确 `timeMs` 重绘，不以 tick-only 跳过。
- **单 wasm 产物**：`./build.sh` 只生成唯一编译产物 `engine/pkg/pixel_foundry.wasm`（零 import，导出 memory + 渲染/DSL 函数）及其 `engine/pkg/pixel_foundry.wasm.sha256` 记录，不生成独立 JS 脚本/素材包。

## 交付物

| 路径 | 内容 |
|---|---|
| `engine/*.mbt` | **MoonBit 引擎库 + `.pxs` 编译器/运行时 + 原生能力样例**：像素核心、切片/四视图/形状建模、Stage/相机/材质、时间轴/物理、DSL AST/词法/解析/编译/运行时、WASM 导出；`*_wbtest.mbt` 为白盒单测 |
| `engine/pkg/pixel_foundry.wasm` | **唯一最终编译产物**（自包含、零 import）；`engine/pkg/index.js` + `engine/pkg/index.d.ts` 是可选极薄 JS 封装（不含 DSL 解析/绘图） |
| `docs/DSL.md` | `.pxs` DSL 完整规格：语法、背景操作、三空间、表达式、错误限制、WASM 导出 |
| `docs/USAGE.md` | 完整使用手册：浏览器、npm、DSL / Creature / VFX 入口、验证流程与常见错误 |
| `docs/RESEARCH-DIRECTIONS.md` | arXiv 图形学/数学论文映射、理论综合、项目方向与实施优先级 |
| `demo/index.html` + `demo/unified-app.js` + `demo/demo.css` | 统一展厅：Labs / `.pxs` DSL / 原生 3D / Indexed Art / Creature Foundry / VFX Foundry 六个标签，共享一个 WASM 实例与一个渲染循环；共 64 个 canvas，隐藏标签暂停渲染 |
| `demo/scenes/**/*.pxs` | 16 个场景源文件 + 2 个资产库，共 21 个场景；含跨文件/嵌套资产库、原生场景迁移与 indexed profile 示例 |
| `demo/dsl.html` | `.pxs` DSL 兼容入口，跳转到 `index.html#dsl`（15 个场景源文件 + 2 个资产库，共 17 个场景画布） |
| `demo/showcase.html` | 原生 3D 兼容入口，跳转到 `index.html#showcase`（8 个编译进 wasm 的自动播放场景） |
| `docs/`、`DESIGN.md` | 引擎设计与 DSL 规格 |
| `engine/scripts/smoke.mjs`、`engine/scripts/preflight.mjs`、`engine/scripts/bench.mjs`、`engine/scripts/art-acceptance.mjs`、`engine/scripts/creature-acceptance.mjs`、`engine/scripts/creature-action-acceptance.mjs`、`engine/scripts/creature-effect-acceptance.mjs`、`engine/scripts/vfx-acceptance.mjs`、`build.sh` | Node 冒烟/像素黄金哈希、`.pxs` 递归 preflight、渲染性能基准、Indexed Art 与 Creature Foundry 验收（后者可 `--png=目录` 导出展厅卡片）、MoonBit wasm release 构建 |
| `engine/scripts/vfx-regression.mjs`、`engine/scripts/vfx-raw-invariant.mjs`、`engine/scripts/vfx-contract.mjs`、`engine/scripts/vfx-coverage-policy.json`、`engine/scripts/vfx-golden.json`、`engine/scripts/vfx-raw-golden.json` | 244 个 VFX 效果在 1×/2× 的 2054 帧冻结黄金；校验 index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation、coverage 统计、debug、元数据与版本化 coverage policy。两个回归入口共用 candidate/diff/manifest/promote/check CLI；授权与采样分离，按 `(effect, scale, canonicalTick, seed, channels)` 审阅逐帧 diff |
| `engine/scripts/vfx-holy-bench.mjs`、`engine/scripts/vfx-gallery-bench.mjs` | Holy pillar 原生帧/卡片/画廊基准，以及同进程 AB/BA 交错、5 轮、nearest-rank median/p95、内存高水位和 gallery/card/lab/selected-seed 像素序列门禁 |
| `engine/scripts/vfx-file-guard.mjs` | 保存/核对源码文件 SHA 快照；排除 `_build/.git/node_modules`、WASM/SHA sidecar、`.mbti` 与三个编排器所有黄金/manifest 文件 |
| `engine/scripts/vfx-ui-contract.mjs`、`engine/scripts/vfx-respawn-contract.mjs`、`engine/scripts/vfx-js-gate.sh` | UI 精确 timeMs 复用门禁、独立 Respawn target-space/raw composite/尾部契约，以及 JS-only Holy loader 测试门禁 |
| `engine/scripts/check-raw-abi.mjs` | 只读校验源码导出、`.mbti`、文档/JS 名称与 WASM 导出；`--write` 仅用于有意 ABI 变更后生成 `engine/pkg/index.d.ts` 的 raw-abi 标记区 |

## 运行

以下命令默认在仓库根目录执行。仓库已带 `engine/pkg/pixel_foundry.wasm`，浏览器与 Node 验收不必先构建；只有修改 MoonBit 源码或 ABI 时才需要重建。任务导向的操作主入口是 [`docs/USAGE.md`](docs/USAGE.md)；本 README 保留能力总览与常用命令摘要。

### 浏览器五步启动

1. 在仓库根目录启动静态 HTTP 服务：

   ```bash
   npm run demo
   ```

2. 打开统一展厅：<http://127.0.0.1:8898/demo/index.html>。不要直接双击 HTML 使用 `file://`；WASM 与场景文件需要 HTTP 加载。
3. 等待 WASM 与当前标签初始化完成，再选择标签。可直接使用这些入口：

   | 标签 | 看什么 |
   |---|---|
   | `#labs` | 原生表面、数学图形、FieldKit / Warp / Curve / SDF / PBR / HQ 等 Labs |
   | `#dsl` | 15 个场景源文件 / 17 个画布；`indexed_profile.pxs` 由 preflight 与 smoke 覆盖 |
   | `#showcase` | 8 个编译进 WASM 的原生 3D 自动播放场景 |
   | `#art` | Indexed Art 16 / 32 / 64 色关键帧与动画 |
   | `#creatures` | 10 只生物、动作、身体状态与 6 个纯函数特效 |
   | `#vfx` | 244 个 VFX 画廊与检查器 |

   兼容入口 `demo/dsl.html` 会跳到 `#dsl`，`demo/showcase.html` 会跳到 `#showcase`。单页共享一个 WASM 实例和一个渲染循环，隐藏标签暂停渲染。

4. 按任务进入快速路径：DSL 选择场景源文件后查看对应画布；Creature 选择生物 / clip 后调整 yaw、动作或状态；VFX 点击画廊卡片联动检查器。各路径的 JS / npm 示例见下文[使用入口](#使用入口)。
5. VFX 控件语义：
   - 点击画廊卡片选中效果，并把该效果时间重置到 0；检查器显示名称、类别、时长、fps、loop / one-shot 与事件时间。
   - 搜索同时匹配**名称与类别**；选中项仍在过滤结果中时移到其所在页，仅当选中项被过滤掉时才回第 1 页并改选首个结果。
   - 参考 1× 为 5×3、每页 15 个；放大 2× 为 3×3、每页 9 个。切换清晰度（clarity）会按新页容量重新分页；`setClarity` 只影响画廊，直接帧读取仍由 `frameAt({ scale })` 决定。
   - Seed 在输入框 `change`（提交 / 失焦）时生效，并夹到 `0..9999`，不是每敲一个字符就重绘。
   - 暂停会冻结时间；暂停时点“重启”只把时间归零，**不会恢复播放**，需再点“播放”。
   - 一次性效果在空结束帧停留 450ms 后重播；循环效果在 duration 处精确回绕。

   这里的 **lazy display** 指标签首次激活时才初始化该面板，而不是视口级图片懒加载。画廊另按 clarity / selected / seed / ids / cycle-tick / ended 签名跳过未变化的画廊重绘；检查器仍按精确 `timeMs` 重绘。重建 WASM 后若仍看到旧页面，使用 Cmd/Ctrl+Shift+R 硬刷新。

### npm / 包入口

```bash
npm install pixel-foundry-wasm
```

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
```

- 包入口与 API 说明：[`engine/pkg/README.md`](engine/pkg/README.md)；TypeScript 类型：[`engine/pkg/index.d.ts`](engine/pkg/index.d.ts)；完整使用手册：[`docs/USAGE.md`](docs/USAGE.md)。
- `package.json` 发布 `index.js`、`pixel_foundry.wasm`、`README.md`、`README.en.md`、`index.d.ts`、`LICENSE`（另有 npm 自动包含的 `package.json`），并导出包根与 `./pixel_foundry.wasm`。**不包含** `demo/`、`docs/`、`engine/scripts/` 或 `build.sh`；因此 `engine/pkg/README.md` 中出现的 `./build.sh`、`node engine/scripts/...` 只适用于源码仓库，不能在你的 installed package 目录中直接执行。
- 浏览器中默认从 `engine/pkg/index.js` 同目录加载 `pixel_foundry.wasm`；自定义部署时可显式传入 URL 字符串或 `URL`，例如 `loadPixelFoundry(new URL('./pixel_foundry.wasm', import.meta.url))`。Node 还支持本地路径、`file:` URL、`ArrayBuffer` 与 `ArrayBufferView`；浏览器仍需 HTTP，不能用 `file://`。导入方式、默认路径和字节输入的完整说明见 [`docs/USAGE.md §4.1`](docs/USAGE.md#41-导入方式与默认-wasm-路径)。
- 需要 `.pxs` 样例时使用源码仓库的 [`demo/scenes/`](demo/scenes/) 与 [`docs/DSL.md`](docs/DSL.md)；npm 消费者需要自备 `.pxs` 文本或自己的场景文件。

### 源码仓库验证

#### 当前快照：不晋升黄金的验收

这些命令不写黄金或 manifest，适合先确认仓库自带产物与冻结快照一致；用途、PNG 导出与完整门禁边界见 [`docs/USAGE.md §7`](docs/USAGE.md#7-验证与-vfx-黄金生命周期)：

```bash
node engine/scripts/check-raw-abi.mjs
node engine/scripts/smoke.mjs
node engine/scripts/preflight.mjs --all --times=3
node engine/scripts/art-acceptance.mjs --tick=0
node engine/scripts/creature-acceptance.mjs
node engine/scripts/creature-action-acceptance.mjs
node engine/scripts/creature-effect-acceptance.mjs
node engine/scripts/vfx-acceptance.mjs
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
node engine/scripts/vfx-ui-contract.mjs
# Respawn 静态 guard 当前通过；运行时 fixture 失败，见 docs/USAGE.md §8。
node engine/scripts/vfx-respawn-contract.mjs --static
# node engine/scripts/vfx-respawn-contract.mjs
```

#### 其他基准与源码保护

```bash
# 一般渲染基准（报告 ms/frame 与 fps）
node engine/scripts/bench.mjs --frames=500
node engine/scripts/bench.mjs --suite=art --frames=300 --rounds=5 --json
node engine/scripts/bench.mjs --suite=creature --frames=300 --rounds=5 --json

# 变更前保存源码快照，变更后核对；--allow 按实际授权文件调整
node engine/scripts/vfx-file-guard.mjs --snapshot /tmp/pf-source-snapshot.json
node engine/scripts/vfx-file-guard.mjs --check /tmp/pf-source-snapshot.json --allow engine/scripts/vfx-regression.mjs,engine/scripts/vfx-contract.mjs
```

#### 重建与完整集成门禁

`engine/pkg/pixel_foundry.wasm` 与 `_build` 由唯一构建 owner 串行写入；`build.sh` 使用 `_build/pixel-foundry-build.lock` 的 `flock` 互斥，并原子更新 SHA sidecar。不得并行构建或覆盖同一产物。若重建后 WASM SHA 改变，必须先按下节完成候选审阅与黄金晋升，再运行只读 `--check`。

```bash
moon -C engine check --target wasm
moon -C engine test --target wasm
./build.sh
# 仅在有意的 ABI 变更时生成 raw-abi 标记区；常规验证不要运行 --write
# node engine/scripts/check-raw-abi.mjs --write
node engine/scripts/check-raw-abi.mjs

# 再运行“当前快照：不晋升黄金的验收”中的全部命令，以及 JS-only Holy loader 与性能门禁
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre-ws3.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json

# 辅助报告比较，不替代上面的批准门禁；baseline 必须是事先保存的测量文件
node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json
```

画廊 bench 直接调用非缓存 `pf.vfx.renderGallery` / `pf.vfx.renderLab`，**不经过** `demo/vfx-app.js` 的画廊签名提前返回或 raw `pf_vfx_render_lab_cached` 分支；因此它证明的是 WASM gallery/card/lab/selected-seed 工作负载的像素与性能门禁，不能单独证明浏览器 lazy display / cached inspector 路径无性能回归。浏览器 smoke 验证这些路径的行为与像素一致，`vfx-ui-contract.mjs` 只做源码级 exact-time 检查，二者都不是该浏览器路径的性能门禁。

#### VFX 黄金生命周期（仅有意变更时）

完整、可复制的命令顺序见 [`docs/USAGE.md §7.3`](docs/USAGE.md#73-首次-raw-baseline)（首次 raw baseline）与 [`docs/USAGE.md §7.4`](docs/USAGE.md#74-已有-raw--regression-baseline-的变更)（已有黄金的变更）。本 README 只保留不变契约，避免维护两套命令。

| 操作 | 作用 |
|---|---|
| `--write-candidate <path> [--baseline <path>]` | 捕获当前 wasm 的 244 effects / 2054 frames，只写临时候选。 |
| `--diff <baseline> <candidate> --out <manifest>` | 比较两个 capture，写带自身 SHA-256 的变更清单。 |
| `--init <candidate> --out <manifest>` | 为**不存在**的目标生成受控初始化清单；要求 candidate 已带 pre-change provenance。 |
| `--promote <candidate> <baseline> --manifest <manifest>` | 重新校验 candidate、baseline、policy、manifest、companion、当前 WASM SHA 和完整逐帧 diff，然后原子晋升。初始化使用 no-replace。 |
| `--check <baseline> --manifest <manifest>` | 只读重新捕获并比较，要求 baseline 就是 manifest 记录的已晋升 candidate，且没有未批准变化。 |

- 主回归使用 `pixel-foundry.vfx-regression.v2`，raw 使用 `pixel-foundry.vfx-raw-invariant.v2`。**首次 raw baseline 的 `--write-candidate` 必须省略 `--baseline`**，由 raw 模式回退到 companion 主黄金提供 provenance；把 `engine/scripts/vfx-golden.json` 传给 raw candidate 会因 schema 不匹配而失败。
- 已有 raw golden 后，raw candidate 必须传 `--baseline engine/scripts/vfx-raw-golden.json`，不能再传主 regression golden。
- 首次 raw init 只创建 raw golden，不会刷新主回归 manifest。完整首次流程按“raw init → 主 manifest 绑定新 raw companion → raw manifest 刷新 → 双方 check”执行。
- 已有双方黄金的变更按“主候选 / 晋升 → raw 候选 / 晋升 → 主 manifest 刷新 / no-op 晋升 → 双方 check”执行，确保 companion SHA 最终一致。
- manifest 必须记录主黄金、companion raw / 主黄金 baseline 与 coverage policy 的 SHA，缺少 companion 直接失败。任意一方晋升后，另一方需用相同 candidate / baseline 重新生成并晋升 manifest，使交叉 SHA 保持新鲜；不要手改 SHA 字段。
- 当前受保护输出路径是两个 canonical golden（`engine/scripts/vfx-golden.json`、`engine/scripts/vfx-raw-golden.json`）与主 canonical manifest（`engine/scripts/vfx-change-manifest.json`）。**`engine/scripts/vfx-raw-manifest.json` 不在保护列表中**，raw `--promote` 会自动更新它；临时 diff 仍应写 `/tmp/...`，不要把它当临时输出覆盖。
- 主模式 `--promote` **不会**自动更新 `engine/scripts/vfx-change-manifest.json`。使用 `/tmp/...` 晋升后，最终主回归检查也必须传同一个临时 manifest；只有仓库内 canonical manifest 与已晋升 baseline 匹配时，才能用它做只读检查。
- v1 黄金可作为迁移 baseline，但新增 fieldDisplay / palette / materials / generation 只计 coverage 元数据，不冒充像素变化；v2→v2 的 fieldDisplay / palette 等渲染通道变化一律计 pixel。`timeMs` 只是 alias；同一 canonical tick 的渲染通道哈希必须一致，loop wrap 的 raw debug tick 按 alias 单独记录，授权键使用 `(effect, scale, canonicalTick, seed, channels)`。policy 的 `extraFractionEffectIds` 仅描述密采样，不授予任何变化权限。
- `generation` 不是独立的 `--generation` 开关；它由 raw API 与回归 CLI 契约捕获。任何后续 ABI 变更都必须由同一 owner 重建，先运行 `node engine/scripts/check-raw-abi.mjs --write` 生成 raw-abi 标记区，再运行无参数检查；不得手工维护标记区。

### 常见错误

| 现象 | 原因与处理 |
|---|---|
| 页面空白、WASM fetch 失败或提示 `file://` | 不要直接打开 HTML；在仓库根目录运行 `npm run demo`，再访问 HTTP URL。 |
| WASM / 场景 404 | 静态服务器根目录应为仓库根目录；URL 中的 `demo/`、`engine/pkg/` 路径必须对应真实文件。npm 部署需同时提供 `pixel_foundry.wasm`。 |
| 重建后仍是旧 UI | 使用 Cmd/Ctrl+Shift+R 硬刷新；脚本已带 cache-busting，但旧 HTML 仍可能被缓存。 |
| `unknown profile 'indexed16'` / `'indexed32'` | `indexed16` / `indexed32` 是场景名，不是 profile token。合法 token 为 `legacy`、`indexed`、`indexed_dither`、`rgb565`；16 色示例用 `profile=indexed_dither`，32 色示例用 `profile=indexed`。 |
| 首次 raw candidate 报 `capture schema/hash/policy contract differs from pixel-foundry.vfx-raw-invariant.v2` | 首次 raw init 的 `--write-candidate` 省略 `--baseline`，让 raw 模式回退到 companion 主黄金；不要传 `engine/scripts/vfx-golden.json`。已有 raw golden 后才传 `--baseline engine/scripts/vfx-raw-golden.json`。 |
| `--init` / promote 说目标已存在 | init 是 no-replace 创建，只用于此前不存在的 baseline；已有 golden 应走 `--write-candidate --baseline` → `--diff` → `--promote`。 |
| promote 成功后 canonical 主回归 check 报 `checked baseline is not the promoted candidate` | 主 promote 不写 `engine/scripts/vfx-change-manifest.json`。检查时使用实际晋升所用的 `/tmp/vfx-change-manifest.json`，或由维护者有意更新并审阅 canonical manifest。 |
| `current engine/pkg/pixel_foundry.wasm SHA differs from the reviewed candidate` / frozen baseline | candidate 必须对应当前 WASM；重建后重新 capture / diff / promote，不要继续使用旧 candidate 或旧 manifest。 |
| companion baseline / SHA 不一致 | 一方晋升后刷新另一方的相同 candidate / baseline manifest 并晋升；不要手改 SHA 字段。 |
| installed package 中没有 `engine/scripts/` 或 `build.sh` | 这些是源码仓库工具，不在 npm 发布文件中；包消费者按 `engine/pkg/README.md` 使用 `loadPixelFoundry` 与 `pf.*` API。 |
| VFX 重启后仍不动、2× 每页数量变了 | 暂停时重启不会恢复播放；2× 页容量为 9，1× 为 15，均为预期行为。 |
| gallery / Holy bench 没有 baseline 或无法比较 | 先保存变更前 WASM / 测量文件；没有 baseline 的 Holy 报告只是辅助测量，不是批准门禁。 |


## 使用入口

最快的方式是在浏览器打开对应标签；需要嵌入程序时使用 npm 包或仓库内的 `engine/pkg/index.js`。本节给出 DSL、Creature 与 VFX 的最小路径，完整参数与限制见 [`docs/USAGE.md`](docs/USAGE.md)、[`docs/DSL.md`](docs/DSL.md) 与 [`engine/pkg/README.md`](engine/pkg/README.md)。

### `.pxs` DSL 快速路径

浏览器打开 `#dsl` 可直接查看场景；修改 `demo/scenes/*.pxs` 后硬刷新即可。最小场景如下：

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

完整语法见 [`docs/DSL.md`](docs/DSL.md)。`demo/scenes/` 共 18 个 `.pxs` 文件：16 个场景源文件（21 个场景）与 2 个资产库；DSL 展厅展示其中 15 个场景源文件 / 17 个画布，`indexed_profile.pxs` 的 4 个场景由 preflight 与 smoke 覆盖：
- `2d_garden.pxs` — 2D 视差草地：layer 视差、stars/glow/ellipse/polygon、pattern 瓦片、字符画 clip、track 帧事件（`event_text`）、`clouds` 云层背景操作与 `particle` 萤火；
- `2.5d_harbor.pxs` — 2.5D 斜视港湾：`slices` 精灵切片小屋（`emissive y` 发光窗）、`cone` 屋顶、`carve` 四视图板条箱、billboard 角色 clip、灯塔与 y-sort/阴影；`rain`/`water` 背景操作；
- `3d_studio.pxs` — 3D 切片影棚：`sphere/torus/cylinder/box` 形状 + `StackMaterial` 扫掠 + OrbitCamera 转台 + 投影软影；
- `3d_bouncer.pxs` — 3D `physics` 块：8 颗不同材质切片球在 60Hz 固定步长 `PhysicsWorld` 中下落、碰撞、回弹。
- `3d_rig.pxs` — 3D `rig` 层级绑定：多部件切片机器人 + `particle` 火花 + `effect` 暗角/扫描线；
- `3d_orrery.pxs` — 3D 浑天仪：模型帧动画 `clip sun_pulse`（track 帧事件 PULSE/FLARE）+ 表达式 3D 椭圆轨道行星 + `torus` 环仪 + 粒子光尘 + `effect` 暗角；
- `reuse_duo.pxs` — 资源复用：同一 `.pxs` 共享 palette/model/rig，声明 warm/cool 两个独立 3D 场景（不同相机/灯光/渐变/粒子/后期）。
- `3d_gallery.pxs` — 3D 像素光廊：柱廊、地台、悬浮球/环/晶体、自发光、轨道相机、软影、光尘与暗角/扫描线。
- `assets/common.pxs` + `3d_library.pxs` — 跨文件资产库：`library common` 声明共享 palette/model，`import common` 驱动 warm/cool 两个独立 3D 场景。
- `assets/leaf.pxs` + `3d_nested_library.pxs` — 嵌套资产库：`leaf` 导入 `common`，场景只导入 `leaf`。
- `3d_material_matrix.pxs` — 原生 `showcase_studio` 迁移：金属/介质 roughness 扫掠、实体级材质覆盖、清漆环与投影阴影。
- `3d_solar.pxs` — 原生 `showcase_solar` 迁移：八行星倾角轨道、太阳/月球/土星环与粒子尘埃。
- `3d_atmosphere.pxs` — 原生 `showcase_atmosphere` 迁移：云海浮岛、树木、日落光晕与瀑布粒子。
- `3d_city.pxs` — 原生 `showcase_city` 迁移：暮色港口、梯田山城切片屋舍、灯塔扫光、游船、浮岛与瀑布/萤火/灯笼粒子。
- `3d_rotunda.pxs` — 原生 `showcase_gallery` 迁移：暗色柱廊圆厅、发光窗棂、透视地缝、抛光台座、悬浮玻璃球与三颗环绕自发光灯笼球。
- `indexed_profile.pxs` — 同一构图的四种合法输出 profile：`legacy`、`indexed_dither`（16 色）、`indexed`（32 色）与 `rgb565`，用于 palette membership、索引预算与 indexed DSL 回归。`indexed16_profile` / `indexed32_profile` 是场景名，不是 profile token。

### 在 JS 中使用 wasm

推荐使用高层 `pf.dsl` API，字符串/字节输入，自动处理 wasm 缓冲区与像素视图。仓库内示例从 `./engine/pkg/index.js` 导入；npm 消费者改为 `import { loadPixelFoundry } from 'pixel-foundry-wasm'`。更多可复制示例见 [`docs/USAGE.md`](docs/USAGE.md)，最小用例如下：

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry();
const library = pf.dsl.loadLibrary(await (await fetch('./assets/common.pxs')).text());
const handle = pf.dsl.load(await (await fetch('./scene.pxs')).text(), {
  library,
  sceneIndex: 0,
});
if (!handle) throw new Error(pf.dsl.error());

pf.dsl.render(handle, performance.now());
const { width, height } = pf.dsl.size(handle);
ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
pf.dsl.destroy(handle);
pf.dsl.destroyLibrary(library);
```

需要完全控制 ABI 时，仍可直接使用 wasm 导出：

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry(); // 默认加载与 engine/pkg/index.js 相邻的 pixel_foundry.wasm
const raw = pf.raw;
const src = new TextEncoder().encode(await (await fetch('./demo/scenes/2d_garden.pxs')).text());
if (src.length > raw.pf_dsl_buffer_cap()) throw new Error('scene.pxs exceeds the 64 KiB DSL buffer');
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), src.length).set(src);

const handle = raw.pf_dsl_load(src.length, 0, 0);
if (!handle) {
  const ep = raw.pf_dsl_error_ptr(), el = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ep, el)));
}
try {
  raw.pf_dsl_render(handle, performance.now());
  const w = raw.pf_dsl_size(handle), h = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), w * h * 4);
  ctx.putImageData(new ImageData(rgba, w, h), 0, 0); // rgba 是借用视图；跨帧保存需 rgba.slice()
} finally {
  raw.pf_dsl_destroy(handle);
}
```

#### Creature Foundry 快速路径

浏览器打开 `#creatures` 可查看生物、动作与特效；程序化嵌入直接调用 `pf.creature`。它逐帧渲染程序化生物；`yaw` 为角度、`phase` 为循环相位、`scale` 1..6 为重渲染倍率：

```js
const { width, height } = pf.creature.frame({ creature: 3, clip: 1, phase: 0.25, yaw: 90, scale: 3, style: 7, tones: 5 });
const indices = pf.creature.indices();   // Uint8Array：material * 5 + stop，255 = 空
const palette = pf.creature.palette();   // Uint32Array：0xAABBGGRR，不透明像素恒等于 palette[indices[i]]
ctx.putImageData(new ImageData(pf.creature.pixels(), width, height), 0, 0);

pf.creature.renderSheets({ creature: 0, clip: 1, style: 5, tones: 5 });                    // 动作表 + 调色板卡片
pf.creature.renderLab({ creature: 0, clip: 1, style: 5, tones: 5, yaw: 45, timeMs: 350 });  // 舞台 + 管线卡片
ctx.putImageData(pf.imageData('creatureStage'), 0, 0);

// 独立 30 fps 纯函数特效：命名事件、索引色与 emission 分离
pf.creature.effectFrame({ effect: 4, timeMs: 2100, seed: 17 });          // LIGHTNING STRIKE / stroke
const effectPalette = pf.creature.effectPalette();                      // 6 条 5 阶 ramp
const effectLight = pf.creature.effectLight();                          // 独立 0..255 光缓冲
pf.creature.renderEffectLab({ effect: 4, timeMs: 2100, seed: 17 });       // 颜色 + emission + 事件时间线
ctx.putImageData(pf.imageData('creatureEffect'), 0, 0);
```

#### VFX Foundry 快速路径

浏览器打开 `#vfx`，点击画廊卡片即可联动检查器；控件与分页语义见[浏览器五步启动](#浏览器五步启动)。程序化嵌入使用 `pf.vfx`：

```js
// 独立 VFX Foundry：244 个编译内效果，按类别/名称过滤后由 WASM 绘制画廊
const fire = [];
for (let id = 0; id < pf.vfx.count(); id++) {
  if (pf.vfx.category(id) === 'fire') fire.push(id);
}
pf.vfx.renderGallery({ ids: fire.slice(0, 12), selected: fire[0], timeMs: 0, seed: 17 });
ctx.putImageData(pf.imageData('vfxGallery'), 0, 0);
pf.vfx.renderLab({ effect: fire[0], timeMs: 1500, seed: 17 });
ctx.putImageData(pf.imageData('vfxStage'), 0, 0);

// 直接读取原生帧，跳过画廊/检查器卡片；2× 仅目标感知效果重渲染为 320×240。
const frameSize = pf.vfx.frameAt({ effect: fire[0], timeMs: 1500, seed: 17, scale: 2 });
const coverage = pf.vfx.coverage(); // Uint8Array：逐像素 0..255 显示覆盖率
const rawFieldDisplay = pf.vfx.fieldDisplay(); // Uint32Array：合成前 raw field.display
const generation = pf.vfx.generation(); // 成功写入 scratch 的单调代际
ctx.putImageData(new ImageData(pf.vfx.displayPixels(), frameSize.width, frameSize.height), 0, 0);
```

`pf.vfx.frame` 始终渲染规范 1× 帧；`pf.vfx.frameAt({ effect, timeMs, seed, scale })` 接受 `scale` 1 或 2，并返回实际尺寸。支持原生目标场的 230/244 个效果在 2× 返回 320×240，12 个 critter、Impact frame 与 Cartoon Pow 保持 160×120。`indices / pixels / palette / light / displayPixels / coverage / debug` 都是共享 scratch 视图，下一次相关渲染可能覆盖、原位更新或替换底层存储；WASM memory 增长也会使旧视图失效。`fieldDisplay()` 是合成前 raw `CreatureField.display` 的 `Uint32Array` 视图，成功写入同尺寸 scratch 时原位更新，`generation()` 只在成功 store 后递增，失败渲染不推进。需要跨帧保留时必须先 `.slice()`，不要长期缓存旧的 `memory.buffer` 视图。回归脚本会在任何后续渲染前立即哈希全部通道，避免字段池复用污染样本。完整生命周期见 [`docs/USAGE.md §5`](docs/USAGE.md#5-scratch-视图复制与-generation)。

浏览器使用 raw `pf_vfx_render_lab_cached(effect, timeMs, seed)`：它只复用规范 effect field，缓存键包含 scratch generation、effect、seed、cycle tick 与 one-shot ended 状态；命中时仍按请求的精确 `timeMs` 重绘检查器卡片，不使用 tick-only 早退。画廊侧只在 clarity / selected / seed / ids / cycle-tick / ended 签名变化时重绘，并让 selected 单元格最后绘制，以便检查器复用同一字段。高层 `pf.vfx.renderLab` 始终执行非缓存渲染。

`generation` 同时是 raw API 与回归 CLI 的契约，不是独立的 `--generation` 开关：`engine/scripts/vfx-contract.mjs` 探测 `pf_vfx_field_display` / `pf_vfx_generation`，把能力写入 candidate/manifest 的 `captureCapabilities`。启用 generation 捕获时，全新 wasm 实例的 2054 个成功帧必须连续得到 `1..2054`，校验终点为 `2055`；失败渲染不推进代际，序列中断会使 candidate/check 失败。`fieldDisplay`、`coverage`、`palette`、`materials` 与 `generation` 均在 `vfx-raw-frame-v2@2` 的 `frameChannels` 中，由 `--write-candidate`、`--diff`、`--promote`、`--check` 冻结并校验。

原生能力样例/句柄 SDK 仍保留：`pf.render(timeMs)`、`pf.renderShowcase(timeMs)`、`pf.pixels(name)`、`pf.surface / sprite / anim / stack / clip`（见 `engine/pkg/README.md`、`engine/pkg/index.d.ts`）。

## 引擎模块（核心）

| 文件 | 作用 |
|---|---|
| `allocation_guard.mbt` / `color.mbt` / `surface.mbt` / `surface_blend.mbt` / `raster*.mbt` | Int64 checked 分配预算、软件 RGBA 帧缓冲、整数光栅图元、可见矩形/超长线裁剪、扫描线多边形、动态栈洪水填充、Bayer 抖动、裁剪直写混合模式 |
| `font.mbt` / `sprite.mbt` / `palette.mbt` / `pattern.mbt` / `snapshot.mbt` | 位图字体、2D 精灵/帧动画、调色板置换、图案笔刷、RLE 快照 |
| `stack.mbt` / `stack_render.mbt` / `stack_lighting.mbt` / `stack_shading.mbt` / `stack_outline.mbt` / `stack_pbr.mbt` | SliceStack、水密逆向映射渲染、逐片倾斜、法线 LUT、自发光、legacy 材质、整栈描边与 opt-in SlicePBR |
| `slice_shapes.mbt` / `carve.mbt` / `rig.mbt` | 切片形状、四视图 visual hull（输出栈兼作占用缓冲）、层级 rig |
| `camera.mbt` / `stage_entity.mbt` / `stage.mbt` | 轨道相机基向量、Stage 实体、深度排序、投影软影 |
| `timeline.mbt` / `physics.mbt` | 时间轴轨道/帧事件/动画混合、固定步长物理 |
| `curve_math.mbt` / `analytic_curves.mbt` / `fourier.mbt` | 参数曲线、Bézier、clamped B-spline、解析/极坐标曲线、Fourier 轮廓重建 |
| `coverage.mbt` / `noise_core.mbt` | 覆盖率 AA、自适应 Bézier 扁平化、Perlin/Simplex/fBm/ridged |
| `field_kit.mbt` | 多项式高度场、解析法线、地形与 marble/wood/stone 纹理 |
| `dual2.mbt` / `warp_graph.mbt` / `warp_presets.mbt` | 前向 AD、静态 warp 图、Jacobian/法线与程序化预设 |
| `curve_flatten.mbt` / `arc_length.mbt` / `polyline_simplify.mbt` | double 折线、L∞ Fréchet、弧长/重采样/offset/dash/简化 |
| `sdf_bake.mbt` / `sdf_sample.mbt` / `sdf_atlas.mbt` / `sdk_sdf.mbt` | SDF 烘焙/采样/atlas 与句柄 SDK |
| `slice_pbr.mbt` / `stack_pbr.mbt` / `sdk_pbr.mbt` | GGX/Smith/Fresnel/coated lobe、切片 PBR 渲染与 SDK |
| `slice_transmittance.mbt` / `stack_transmittance.mbt` / `sdk_transmittance.mbt` | 光侧 atlas、Beer-Lambert、面积光软阴影、premultiplied 合成与 SDK |
| `fft.mbt` / `fourier_contour.mbt` / `ffi_fourier.mbt` | radix-2 FFT、周期轮廓分析/滤波/morph/epicycle 与 SDK |
| `vec3.mbt` / `grammar_turtle.mbt` / `plant_modules.mbt` / `turtle3d_render.mbt` / `sdk_grammar.mbt` | 3D 向量、确定性 grammar turtle、植物预设、像素渲染与 SDK |
| `laplacian.mbt` / `sdk_grid.mbt` | cotangent/grid Laplacian、固定平滑、曲率描边、几何清理与 SDK |
| `geometric_algebra.mbt` / `projective_*.mbt` / `ffi_geometry.mbt` | 齐次点、Plücker 直线、有限性/相对退化检查、平面 join/meet、slice plane/frustum 与 SDK |
| `fractal_flames.mbt` / `sdk_flame.mbt` | 固定样本 flame inference、log-density 与预览 SDK |
| `pixel_hq.mbt` / `sdk_hq.mbt` | 整数 YUV 相似度与对角边子像素角切，HQ2x/HQ3x/HQ4x 像素艺术放大与 SDK |
| `indexed_palette.mbt` / `indexed_surface.mbt` / `indexed_output.mbt` | OKLab 量化、命名 ramp、4/8bpp 索引帧、Bayer/Floyd–Steinberg、off-palette lint |
| `indexed_art*.mbt` / `demo_indexed_art.mbt` / `ffi_art.mbt` | 16/32/64 色纯编码沙丘遗迹关键帧、静态缓存与 Art ABI |
| `creature_core.mbt` / `creature_pose.mbt` / `creature_project.mbt` | Creature Foundry：骨骼规格（锥形胶囊 / 圆角盒 / 骨骼空间图案 / 剪切开口）、谐波 clip 与 FK、yaw 正交投影与端面椭圆求解 |
| `creature_field.mbt` / `creature_shade.mbt` / `creature_pixel.mbt` / `creature_render.mbt` / `creature_view.mbt` | 逐行骨骼分桶的深度缓冲 SDF 扫描、2.5D 光照与材质图案、色阶 / 选择性描边 / AA 后处理、RGBA + 索引输出、10 个可观测阶段视图 |
| `creature_library.mbt` / `creature_traveler.mbt` / `creature_fox.mbt` / `creature_bird.mbt` / `creature_koi.mbt` / `creature_beetle.mbt` / `creature_sapling.mbt` / `creature_serpent.mbt` / `creature_amphibian.mbt` / `creature_moth.mbt` / `creature_brute.mbt` / `demo_creature*.mbt` / `ffi_creature.mbt` | 内置生物基座库（旅人 / 狐狸 / 飞鸟 / 锦鲤 / 甲虫 / 幼苗 / 溪蟒 / 沼泽跳兽 / 幕蛾 / 角守卫）、Creature Foundry 循环展厅卡片与 ABI |
| `creature_action_*.mbt` / `creature_anchor.mbt` / `creature_target.mbt` / `creature_vfx.mbt` / `creature_status.mbt` / `ffi_creature_action.mbt` / `demo_creature_action.mbt` | 10 个固定 tick 特写动作、命中冻结 / 震动、草靶弹簧反应、身体锚点、尘土 / 火花 / 碎屑 / 水花、独立 emission 光缓冲、四种身体状态与动作展厅 |
| `creature_effect_*.mbt` / `ffi_creature_effect.mbt` / `demo_creature_effect.mbt` | 6 个 30 fps 纯函数特效、24 个命名事件、解析粒子、索引色 / emission 分离、事件对齐验收与特效展厅 |
| `vfx_types.mbt` / `vfx_registry.mbt` / `vfx_palettes.mbt` / `vfx_draw.mbt` / `vfx_render.mbt` / `vfx_resolution.mbt` | VFX Foundry：244 条目 / 21 类别注册表、规范事件、palette-local 索引帧、共享绘制工具、纯时间调度与 1×/2× 目标场解析 |
| `vfx_recipes_*.mbt` / `ffi_vfx.mbt` / `demo_vfx.mbt` | 全类别程序化复刻、画廊 / 检查器 / 原生帧 ABI、WASM 内缩略图与事件时间线，以及精确 `timeMs` 的单条目 field cache |
| `vfx_contract_wbtest.mbt` / `vfx_regression_wbtest.mbt` | VFX A→B→A、同尺寸复用、1×/2× 交错、画廊/卡片状态、失败渲染与 live-view 契约；JS backend Holy loader 读取版本化 policy 黄金 |
| `sdf_soft_shadow.mbt` | 低分辨率 contact-shadow atlas 与确定性 box blur |
| `fractal.mbt` / `l_system.mbt` / `noise.mbt` | Koch/Mandelbrot、L-system 植物、value noise/fBm/云/地形 |
| `dsl_ast*.mbt` / `dsl_lexer.mbt` / `dsl_parser*.mbt` / `dsl_expr.mbt` | `.pxs` AST、词法、语法、表达式 |
| `dsl_color.mbt` / `dsl_compile*.mbt` / `dsl_library.mbt` / `dsl_validate.mbt` / `dsl_runtime*.mbt` / `sdk_dsl*.mbt` | 颜色 helper、校验/编译、跨文件资产库、声明/实体诊断、2D/2.5D/3D 运行时、WASM 句柄/错误缓冲、常驻预算与有界解析缓存 |
| `sdk_pool.mbt` / `sdk_surface.mbt` / `sdk_sprite.mbt` / `sdk_stack.mbt` | 通用 HandlePool 与 Surface/Sprite/Animation/Stack/Clip SDK |
| `ffi*.mbt` / `demo_*.mbt` / `showcase_*.mbt` / `render_common.mbt` | ABI 导出、自动演示工作台、原生能力样例与公共绘制 helper |

## 验证

最终集成快照（2026-12-23，编排器最终门禁记录）：

| 项目 | 最终结果 |
|---|---|
| MoonBit WASM check | **exit 0**；`moon: no work to do` |
| MoonBit WASM 白盒套件 | **270 / 270 passed，0 failed** |
| 唯一 WASM 产物 | **2,229,202 bytes**；SHA-256 `ea8e7f80384fe387390f63e44fed8934d18124a33e6052f30d5afb490fdea957` |
| raw ABI | **429 functions / 1 memory export / 351 `.mbti` signatures / 420 documented-JS names**；零 import |
| `.pxs` preflight | **18 个文件、21 个场景、2 个资产库**全部通过 |
| 主 VFX 回归 | 244 effects / 21 categories / 2054 frames；policy `vfx-raw-frame-v2@2`；baseline `e4620f937dc1bd90d439b6d1fa70a0a473347758bacddb3a7352d37bb4c3ad7b`；manifest `2c44d3f41924ecb89a3b25ac813e6ec3b039e23bd78eff3a6cba225e2ee50968` |
| raw VFX 不变量 | 同 244 / 21 / 2054；baseline `6c640962ff7c96c3cdb378410cd6ad0776c6a593c76664fd7bf2cee61301624c`；manifest `42865b8c01eceb3d5b1a3f06cb389829fa5a6b0cb013add27e932c00136bb99a` |
| VFX acceptance | 244 effects / 21 categories / 732 events；循环接缝、空结束帧、调色板与确定性 seek 通过；**5789.1ms** |
| 画廊 A/B | 同进程 AB/BA 交错 **5 轮**；gallery/card/lab/selected-seed **4 / 4 pixelsEqual=true**；内存增长 **0 bytes** |
| Holy A/B（辅助） | effect 145；1× / 2× 均通过；每负载 30 帧 + 5 warmup；`failures=[]`；内存增长 **0 bytes** |
| 全类别比较（辅助） | 报告统计 **total=42、improve=41、regress=0**；`before2=82.682345ms → after2=63.755557ms`，ratio **0.771090**（约降低 22.89%） |
| 浏览器 VFX smoke | 可见 GUI、1×/2× 尺寸、类别/分页/搜索、Snake 选中、seed 23→24、lazy display，以及 1× 连续三帧与 2× 同参数样本的 gallery/lab 浏览器—Node 像素一致通过；可见错误标志正常，**`approved=true`**。console/log/exception 读取能力不可用，未收集控制台错误 |

上表最终数值来自本次提供的编排器门禁、画廊/Holy A/B、全类别比较与浏览器记录。该摘要未单列 JS-only Holy loader、UI/Respawn 契约的独立执行结果，因此不计入本次已通过项；下文 `bench.mjs` 与既有全量浏览器回归数字保留为历史基准记录。

- `moon -C engine check --target wasm`：最终集成门禁要求 0 warning / 0 error；WASM 零 import，raw 导出与单 `memory` 由 `check-raw-abi.mjs` 按实际产物核对。
- `moon -C engine test --target wasm`：完整 WASM 套件，包含 Pixel HQ、DSL、HandlePool、数学图形、覆盖率 AA、Indexed Art、Creature Foundry 与 VFX 生命周期契约；最终 **270 / 270 passed，0 failed**。JS-only Holy loader 不在该目标内，必须由 `engine/scripts/vfx-js-gate.sh` 单独执行。
- `engine/scripts/vfx-js-gate.sh`：显式运行 `moon -C engine test --target js`，覆盖 `#cfg(target="js")` 的 Holy golden loader；未运行前不得把 JS loader 计为通过。
- `node engine/scripts/check-raw-abi.mjs`：只读核对源码导出、`.mbti`、文档/JS 名称、实际 WASM 导出与 `engine/pkg/pixel_foundry.wasm.sha256`。最终产物为 **429 functions、1 memory export、351 `.mbti` signatures、420 documented/JS names**。新增 `pf_vfx_field_display` / `pf_vfx_generation` / `pf_vfx_render_lab_cached` 等 ABI 后，先由唯一构建 owner 运行 `./build.sh`，再用 `node engine/scripts/check-raw-abi.mjs --write` 生成 `engine/pkg/index.d.ts` 的 raw-abi 标记区，最后复跑无参数检查；标记区不手工维护。
- `node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json`：只读捕获 **244 个效果、21 类别、2054 帧**（1×/2×、seed 17），哈希 index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation，并校验 coverage 统计、11 项 debug、元数据与 `engine/scripts/vfx-coverage-policy.json`。授权键为 `(effect, scale, canonicalTick, seed, channels)`，`timeMs` 仅为 alias；manifest 保存逐帧 before/after 与 baseline/candidate/policy/manifest SHA。check 禁止写入，promote 必须重新计算并匹配完整 diff。最终 baseline 为 `e4620f93…c3ad7b`，manifest 为 `2c44d3f4…e50968`；raw companion 的只读检查使用 `node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json`。
- `node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json`：**辅助**报告比较器，固定 effect 145 Holy pillar，校验 median/p95、内存高水位与画廊像素哈希；它不是 5 轮同进程 AB/BA 门禁。无 `--baseline` 时只报告 `AUXILIARY MEASURED`，不打印 OK。最终 1× / 2× 均通过，详细数值见下表；全类别比较的最终汇总为 `before2=82.682345ms → after2=63.755557ms`，ratio **0.771090**（约降低 22.89%）。
- `node engine/scripts/vfx-gallery-bench.mjs --baseline=/tmp/pf-pre-ws3.wasm --candidate=engine/pkg/pixel_foundry.wasm --golden=engine/scripts/vfx-golden.json --rounds=5 --frames=20 --warmup=3 --budget-ratio=1.10 --p95-budget-ratio=1.25 --max-memory-growth=0 --out=/tmp/pf-gallery-bench.json`：唯一批准的性能门禁，同进程 AB/BA 交错 5 轮，nearest-rank median/p95，覆盖 gallery/card/lab/selected-seed 像素序列、WASM 内存高水位与失败退出。最终 **4 / 4 工作负载像素相等，内存增长 0 bytes**：

  | workload | baseline median | candidate median | baseline p95 | candidate p95 |
  |---|---:|---:|---:|---:|
  | gallery | 3106.853ms | 2794.399ms | 3192.825ms | 2850.630ms |
  | card | 410.588ms | 338.694ms | 428.916ms | 344.506ms |
  | lab | 3609.946ms | 3256.605ms | 3811.245ms | 3355.893ms |
  | selected-seed | 6233.399ms | 5068.160ms | 6346.027ms | 5203.094ms |

  Holy A/B 辅助结果（effect 145，每负载 30 帧 + 5 warmup，`failures=[]`，内存增长 0 bytes）：

  | scale | inspector native median/p95 | inspector card median/p95 | gallery median/p95 | gallery pixel hash |
  |---|---:|---:|---:|---|
  | 1× | 4.529 / 4.862ms | 4.958 / 5.136ms | 3.376 / 3.452ms | `3aa73238c1c0ed5ec19259a18c401f492f16b1ab5aef4bda77b1befb54d6b85d` |
  | 2× | 16.572 / 17.022ms | 4.932 / 5.061ms | 12.851 / 13.487ms | `81726916d9688c47dc3acd377b7f8afddf4bc07cbd1de787b9e7541b61d0f3f8` |
- `node engine/scripts/vfx-ui-contract.mjs`：源码级回归，拒绝 `demo/vfx-app.js` 的 tick-only `lastTick` 跳过，要求精确 `timeMs` 到达 lab 重绘；本次提供的最终门禁摘要未单列该命令的独立执行结果。
- `node engine/scripts/vfx-respawn-contract.mjs`：独立 target-space oracle，断言 1100ms reviewed 列 `[81,74,82,73,80,84]`、raw display/coverage 单次合成、1200ms 六列与 tick 48/49/50 尾部预算；`--static` 只运行源码 guard 检查。2026-12-23 文档核对时 `--static` 输出 `RESPAWN CONTRACT OK: static guard`，但不带 `--static` 的运行时 fixture 失败：1100ms 六列均未满足 single raw display/coverage composite，1200ms 该列数为 0（预期至少 6）。因此运行时契约当前不计入通过项，详见 [`docs/USAGE.md §8`](docs/USAGE.md#8-已知限制)。
- `node engine/scripts/creature-action-acceptance.mjs`：10 个动作的接触 / 冻结 / 恢复边界、草靶反应与碎草、4 种身体状态、调色板精确、颜色 / 光缓冲独立性、任意 seek 确定性与动作 / 状态卡片导出。
- `node engine/scripts/creature-effect-acceptance.mjs`：6 个纯函数配方与 24 个命名事件的 30 fps 对齐、调色板精确、独立光缓冲、结束帧为空、seed 变化与任意 seek 确定性；`--png=screenshots` 导出每个效果的事件接触表与总 roster。
- `node engine/scripts/vfx-acceptance.mjs`：逐一验证 244 个效果、21 类别、732 个规范事件、160×120 帧、30 fps 对齐、调色板精确、循环接缝、一次性结束帧为空与乱序 seek；接触表使用最终 `display` 合成帧，`--png=screenshots` 导出 21 张类别接触表和完整 roster。
- `node engine/scripts/smoke.mjs`：原生 30 表面 + 数学 canvas API + Warp/Curve/SDF/PBR/Fourier/Grammar/Grid/Geometry/Flame/HQ SDK + 句柄 SDK + 12 个单场景 `.pxs` + 双场景复用 `.pxs`（warm/cool 各 0/1000/2000ms 固定 FNV 黄金哈希）+ 跨文件/嵌套资产库 + 多错误诊断与 handle 生命周期，并校验固定像素黄金哈希、16/32 色 indexed palette membership、16/32/64 Art 英雄帧黄金，以及 10 只生物 × 原生 / 3× HD 黄金、调色板精确索引、4 张循环展厅卡片与 10 个动作 / 目标黄金与 4 个身体状态黄金、6 个纯函数特效黄金，以及 VFX Foundry 的 244 条目注册表、21 类别与 12 个 critter 黄金。
- 既有 `bench.mjs` 基准记录（非本次最终门禁摘要）：一次 500 帧测量约 **9.0–37.4 ms/frame（26.8–110.8 FPS）**，随机器负载波动；`--suite=performance --rounds=5` 另覆盖长轮廓 Fourier、离屏透射、scale=4 stack、HQ 2x/3x/4x 与静态/动态 rig outlined/plain 的中位数/p95。`--suite=art --frames=300 --rounds=5` 的 256×224 静态冷生成 median **8.96ms / p95 18.50ms**，animated 冷生成 median **8.42ms / p95 12.78ms**，热缓存约 **0.0002ms**。`--suite=creature` 测得循环原生帧 median **0.66ms / p95 0.68ms**、3× HD 帧 **3.47ms**、舞台 + 管线卡片 **9.41ms**、动作表 + 调色板卡片 **15.80ms**；固定 tick 动作帧（含目标） median **1.36ms**、动作 + 特效卡片 **1.94ms**（数值随机器负载波动）。相关优化包括 HQ 三行 YUV 缓存、stack voxel 着色缓存、透射离屏早退与方向复用、Rig pose/顺序复用、区域描边、粗线单次合成与句柄池预检。
- Indexed Art 固定 tick 产物：`screenshots/keyframe_t0000_p16.png`、`keyframe_t0000_p32.png`、`keyframe_t0000_p64.png`、`animation_t0000_p16/p32/p64.png`、`animation_t0012_p16/p32/p64.png` 与 `art_lab_t0000.png`；Creature Foundry 为 `screenshots/creatures_roster.png`（十只生物的舞台卡片）与 `screenshots/creature_<n>_<name>.png`（每只生物的舞台 / 管线 / 动作表 / 调色板 / 动作特效五张卡片，由 WASM 帧缓冲合成）；另有 `screenshots/creature_action_<n>_<name>.png`、`creature_actions_roster.png`、`creature_status_<1..4>_traveler.png` 与 `creature_statuses_roster.png`；纯函数特效另有 `creature_effect_<n>_<name>_events.png` 事件接触表与 `creature_effects_roster.png`；VFX Foundry 另有 `vfx_<category>_contact.png` 21 张类别接触表与 `vfx_roster.png`。正确性黄金使用解码后的 index/RGBA/light 哈希，不依赖 PNG 编码器。
- 既有全量浏览器回归记录：统一页 `/demo/index.html` 含 64 个 canvas（Labs 22 / DSL 17 / 原生 8 / Indexed Art 9 / Creature Foundry 6 / VFX Foundry 2），六个标签切换正常且只渲染当前标签；Creature Foundry 的转身滑块 0/90/180/270/360°、锦鲤待机 + 抗锯齿 + 三阶色阶的 4 张循环卡片，以及 10 个动作在接触帧的卡片与旅人的 4 种身体状态卡片，都在页面内与 Node 端同一参数的结果逐张一致；幼苗 / 溪蟒 / 沼泽跳兽 / 幕蛾 / 角守卫的新动作卡片也逐张匹配黄金，暂停 / 定位 / 播放循环回绕正常；6 个纯函数特效在各自 hero 事件帧的卡片也与 Node 端黄金逐张一致，页面报告 `6 / 6` 画布就绪且无错误；VFX Foundry 报告 `2 / 2` 就绪，默认展示 critters 12 项；搜索 `signal flare`、类别切换、全目录分页与画廊点击选片均验证，检查器可联动到 Signal flare / Egg hatch，恢复默认后为 Bat。旧 `/demo/dsl.html`、`/demo/showcase.html` 正确跳到对应标签。Indexed Art 自动播放、暂停冻结、重启 tick0、seek 到 1 秒的哈希与 WASM 黄金一致，恢复播放后时间继续前进。正常加载、WASM/脚本 404、请求挂起超时、晚到成功与 `file://` 提示均通过；DSL 单场景 404 时其余 16 个画布继续渲染，无未处理 rejection 或重复 fatal。截图见 `screenshots/dsl.png`、`screenshots/demo.png`、`screenshots/art.png` 与 Creature Foundry 动作 / 特效卡片。最终 VFX 专项浏览器 smoke 验证了 1×/2× 尺寸、类别 / 分页 / 搜索、Snake 选中、seed 23→24、lazy display，以及 1× 连续三帧与 2× 同参数样本的 gallery/lab 浏览器—Node 像素一致；可见错误标志正常，结果为 `approved=true`。当前浏览器能力仍未提供 console/log/exception 读取，因此没有收集控制台错误，不把可见错误标志正常表述为“无控制台错误”。第三方参考与 MIT attribution 见 `docs/THIRD-PARTY-NOTICES.md`。

## 许可证

Pixel Foundry 以 [Apache License 2.0](LICENSE) 开源。第三方参考与归属保留在
[`docs/THIRD-PARTY-NOTICES.md`](docs/THIRD-PARTY-NOTICES.md)。
