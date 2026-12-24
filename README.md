# Pixel Foundry — 像素建模 / 场景 / 动画引擎 + `.pxs` DSL

[![CI](https://github.com/asdshuaishuai/pixel-foundry/actions/workflows/ci.yml/badge.svg)](https://github.com/asdshuaishuai/pixel-foundry/actions/workflows/ci.yml)
[![Demo](https://img.shields.io/badge/demo-live-brightgreen)](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

**中文** · [English](README.en.md) · [在线 Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

**一套面向像素创作的全栈引擎**：用 [MoonBit](https://www.moonbitlang.com) 编写、编译为**单个自包含 WebAssembly 产物**；覆盖 **2D / 2.5D / 3D** 经典场景的像素建模、像素场景塑造与像素动画，并提供专属 **`.pxs` 文本 DSL** 降低创作门槛。所有正常渲染在软件帧缓冲中逐像素完成，零 GPU 管线、零第三方库、零 JS 帧绘制/DSL 解析（加载失败时 JS 仅绘制错误占位图）。

![Pixel Foundry 单页 Demo 画廊](screenshots/gallery.png)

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
npm run verify     # 完整构建、测试、ABI、smoke、preflight、Art 与 VFX 门禁
```

## 快速导航

| 我想… | 入口 |
|---|---|
| 打开浏览器展厅 | [浏览器五步启动](#浏览器五步启动) |
| 安装 npm 包 / 查 API | [npm / 包入口](#npm--包入口)、[包 README](engine/pkg/README.md)、[TypeScript 声明](engine/pkg/index.d.ts) |
| 写 `.pxs` DSL | [DSL 快速路径](#pxs-dsl-快速路径)、[完整语法](docs/DSL.md)、[English](docs/DSL.en.md) |
| 用 Art / Creature / VFX `.pxs` 场景 | [Art 演示路径](#art-演示路径)、[DSL 规范](docs/DSL.md) |
| 运行源码验证 | [源码仓库验证](#源码仓库验证)、[最终指标](#验证) |
| 排查启动 / 回归错误 | [常见错误](#常见错误) |
| 按任务查完整操作说明 | [docs/USAGE.md](docs/USAGE.md)、[English](docs/USAGE.en.md)（任务导向主入口） |

## 核心定位

- **像素建模**：sprite-stacking skill（四视图 visual hull → 水平切片 → 叠层渲染）、layer sprite 切片、内置切片形状（sphere/torus/cylinder/box/cone）、字符画精灵、法线/自发光、`StackMaterial`（specular / rim / toon bands）、整栈描边。
- **像素场景塑造**：`space=2d` 视差/瓦片/图案/文字；`space=2.5d` 斜视相机 + y-sort + billboard 精灵 + 切片建筑；`space=3d` OrbitCamera 转台 + 世界坐标 + 投影软影。
- **像素动画与时间**：不等长帧 clip（loop/once/pingpong）、切片 clip、`Timeline` 轨道/帧事件回调/混合、确定性 `t/tick` 表达式、固定步长 `PhysicsWorld`、闭式粒子发射器 `particle`、屏幕后期 `effect`（vignette/scanlines/tint）。
- **数学图形层**：参数/解析曲线（直线、抛物线、心形线、玫瑰线）、Bézier / clamped B-spline、Fourier 轮廓重建、Koch 雪花 / Mandelbrot、L-system 分形植物、value noise / fBm 云层与量化地形。
- **像素质量与噪声**：确定性 4×4 覆盖率直线、8-subscanline 多边形 AA、设备空间自适应 Bézier、Perlin/Simplex/fBm/ridged 噪声。
- **Pixel HQ**：确定性 HQ2x/HQ3x/HQ4x 像素艺术放大；整数 YUV 相似度 + 对角边子像素角切，保持 1px 线条、水平/垂直边与孤立像素锐利，斜边/圆弧平滑；由 Labs 的 `generator pixel_hq` 场景展示。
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
- **`.pxs` DSL**：palette / art / sprite / material / model / rig / clip / scene / params / generator / backdrop / layer / entity / track / physics / particle / effect；支持**多场景源文件共享资产**、**跨文件与嵌套资产库**（load-order flatten）、typed 场景参数与 UI 元数据、闭集 generator 与 typed Art stage、命名材质复用与多错误聚合诊断。`docs/DSL.md` 是唯一语法/语义规范。
- **Indexed Art Core**：OKLab 感知量化、4/8bpp `IndexedSurface`、命名 ramp、Bayer/Floyd–Steinberg、off-palette lint；公开创作路径是闭集 typed `art` 资产与普通 2D `entity art=...`，提供 16/32/64 色纯编码沙丘遗迹关键帧与 12fps 行走/围巾/沙尘/飞鸟动画。raw `pf_art_*` 仅保留为内部回归 / benchmark oracle，公共 `pf.dsl` 不变。
- **Creature Foundry**：生物是一棵矢状面内的骨骼树（锥形胶囊 / 圆角盒），谐波关键帧做 FK，正交 yaw 投影把每根骨骼解成精确的端面椭圆（`splayed(z)` 让鳍 / 足沿骨长向观察者展开，扁体转身后变薄、指向观察者时退化为自身截面），再做深度缓冲的 2D SDF 扫描（Quilez round cone、多项式 smin 关节、随视角开合的剪切开口）、2.5D 光照与骨骼空间材质图案，最后走像素艺术后处理（5 阶 OKLab 色阶、选择性描边、边缘光破线、AA 环）。输出 RGBA 与调色板索引（`material * 5 + stop`），`tones` 是严格的逐材质色数上限。内置旅人 / 狐狸 / 飞鸟 / 锦鲤 / 甲虫 / 幼苗 / 溪蟒 / 沼泽跳兽 / 幕蛾 / 角守卫，均有 idle 与动作循环和绕轮廓中心的 360° 转身；动物保留近远双眼，植物使用骨骼空间叶脉与无眼结构。旅人有独立头脸 / 鼻口、兜帽开口、双肩披风、腰带扣、袍摆镶边、三段手臂与靴子；狐狸有胸 / 腰 / 臀、楔形头、口鼻、颊毛与关节四肢；飞鸟有独立头颈、上下喙、覆羽 / 飞羽和扇尾；锦鲤有宽阔头部、锥形躯干、鳃盖、口唇 / 触须、背鳍射线与尾柄；甲虫有独立前胸背板 / 头部、带中缝的鞘翅、三节足与棒状触角；幼苗有锥形树干、交替分枝、叶脉叶片、三根与卷须；溪蟒有 11 段行进波脊柱、背鳍射线、腹带与分叉舌；沼泽跳兽有喉囊增益、折叠后肢、蹼趾与低矮背冠；幕蛾有前后翅分层、翅脉 / 眼斑、棒状触角与爆发—滑翔节奏；角守卫有重甲胸背、角 / 獠牙、三段手臂、宽站姿与装甲尾。十种生物还各有一个独立于循环 clip 的固定 tick 特写动作（Strike / Pounce / Dive / Dash / Charge / Seed Shot / Serpent Strike / Croak / Wing Slash / Ground Slam），包含预备、接触、命中冻结、恢复与震动；草靶使用独立字段池做弹簧摆动、闪光、颤振与碎草。尘土、火花、碎屑和水花使用身体锚点与独立 emission 光缓冲；燃烧 / 冰冻 / 中毒 / 电击按当前身体像素附着。另有 6 个独立 30 fps 纯函数特效（HIT SPARK / SWORD SLASH / SHIELD BLOCK / FROST NOVA / LIGHTNING STRIKE / FIRE PILLAR），以命名事件组织蓄力、接触、重击与消散，颜色索引与 emission 光缓冲分离，任意 seek 只由 `(effect, tick, seed)` 决定。眼睛是贴合头部表面的 2×2 暗珠 + 单像素高光，眨眼保留一行眼线；所有生物在 16 向转身时都保留至少 1px 帧边距。
- **VFX Foundry**：编译 244 个参考项目效果条目、21 个类别与 732 个规范事件。通用索引帧、6 条 5 阶 palette-local ramp、独立 emission、160×120 / 30 fps 纯时间渲染、循环接缝与一次性结束帧契约均已实现；第二轮 fidelity 重做移除通用类别占位，改为 53 个专用源配方文件。第三轮清晰度修复加入 `display` 合成缓冲、4×4 ordered Bayer、无偏色 VFX ramp 与 additive light 主视图，并修复蝙蝠 / 鸟 / 蝴蝶 / 眼球的动画时钟。第四轮造型审计修正青蛙 / 幽灵描边级联成黑块的问题，补齐鸟的橙色胸腹、放大青蛙本体、收紧眼球、重排鱼群、放大水母 / 幽灵光晕、缩小并居中溪蟒；emission 按类别分离，critter 按对象 25–75%、非生物特效 120%。第五轮网格修复增加独立 `coverage` 显示缓冲：索引 QA 仍保留 ordered Bayer，主视图使用连续覆盖；天空改为显示端连续插值，2× 放大后不再出现规则网点。12 个 critter 使用独立配色、场景背景 / 地面、原始解剖结构与次级运动，画廊默认展示 critters。960×540 画廊以 5×3 卡片、原生 1× 帧缩放显示，清晰度可在 1× 与放大 2× 间切换；检查器 colour/emission 为 1×；水母、史莱姆、溪蟒与 Wisp 恢复原生坐标绘制，避免几何预缩放产生不规则网格。第七轮补齐逐配方调色板（自然、灵火、科幻、UI、转场、近战、冲击、投射物、状态、生成、神圣），并为天气 / 水 / 冰 / 闪电 / 奥术 / 神圣 / 暗影提供真实 320×240 的 2× HD 重渲染路径；display 半透明层改为 Porter-Duff source-over。第八轮恢复 Impact frame 纯黑白、转场独立 ink 与全部 12 个 critter 的作者色板，并把 2× HD 真目标重渲染扩展到 230/244 个效果：状态 / 自然 / 生成使用参考画布留白和源像素块填充，动作 / 近战 / 命中 / 投射物与火焰 / 爆炸按源坐标重采样，科幻 / UI / 拾取 / 转场按画布缩放并在目标分辨率填充；仅 12 个 critter、Impact frame 与 Cartoon Pow 保留原生 1× 回退。第九轮加入可直接读取原生帧的内部 VFX ABI 与 `coverage` 通道，并用 244 效果 / 2054 帧的版本化 coverage policy 黄金锁定 Holy 等配方；第十轮契约加入 raw `fieldDisplay`、单调 `generation`、palette/materials 哈希与两阶段 candidate/diff/manifest/promote 工作流。原生能力样例的风格不受 VFX 清晰度切换影响。第十一轮加入 `pf_vfx_render_lab_cached` 与画廊字段签名复用：画廊按 clarity / selected / seed / ids / cycle-tick / ended 判断是否重绘，selected 单元格最后绘制；WASM 的单条目 field cache 按 generation / effect / seed / cycle tick / ended 失效，检查器卡片始终按精确 `timeMs` 重绘，不以 tick-only 跳过。当前 VFX 演示通过 `.pxs` 的 `generator vfx_gallery` 与 `generator vfx_inspector` 全屏集成，清晰度只影响 VFX 显示模式。
- **单 wasm 产物**：`./build.sh` 只生成唯一编译产物 `engine/pkg/pixel_foundry.wasm`（零 import，导出 memory + 渲染/DSL 函数）及其 `engine/pkg/pixel_foundry.wasm.sha256` 记录，不生成独立 JS 脚本/素材包。

## 交付物

| 路径 | 内容 |
|---|---|
| `engine/*.mbt` | **MoonBit 引擎库 + `.pxs` 编译器/运行时 + 原生能力样例**：像素核心、切片/四视图/形状建模、Stage/相机/材质、时间轴/物理、DSL AST/词法/解析/编译/运行时、WASM 导出；`*_wbtest.mbt` 为白盒单测 |
| `engine/pkg/pixel_foundry.wasm` | **唯一最终编译产物**（自包含、零 import）；`engine/pkg/index.js` + `engine/pkg/index.d.ts` 是公共极薄 JS 封装（不含 DSL 解析/绘图） |
| `docs/DSL.md` | `.pxs` 唯一语法/语义规范：typed `art` 资产与 stage、普通 2D Art 实体、参数、闭集 generator、三空间、表达式、输出 profile、资产库与限制；`docs/DSL.en.md` 为英文对齐版 |
| `docs/USAGE.md` | 公共 `pixel-foundry` / `pf.dsl` 使用手册：安装、describe/setParams、渲染、输出、生命周期与验证；`docs/USAGE.en.md` 为英文版 |
| `docs/INTERNAL-ABI.md` | 仅供维护者的 raw WASM 指针、内存、参数 ABI 与回归契约 |
| `docs/RESEARCH-DIRECTIONS.md` | arXiv 图形学/数学论文映射、理论综合、项目方向与实施优先级 |
| `demo/index.html` + `demo/unified-app.js` + `demo/pxs-app.js` + `demo/pxs-manifest.js` + `demo/demo.css` | 单一演示画廊：扁平清单生成 69 张唯一卡片，按 7 类内容组织；全部由 `.pxs` 驱动，共享一个 WASM 实例与一个渲染循环。懒加载最多保留 24 个活动场景，离屏或被过滤的卡片会销毁句柄 |
| `demo/scenes/**/*.pxs` | 25 个 `.pxs` 文件：23 个场景源文件（70 个场景）与 2 个资产库；画廊选取 69 张唯一卡片，包含 4 张 `indexed_profile.pxs` 卡片，并排除重复的独立 `3d_blackhole.pxs` 卡片 |
| `demo/dsl.html`、`demo/showcase.html` | 旧兼容入口，跳转统一画廊；不再对应独立面板 |
| `docs/`、`DESIGN.md` | 引擎设计与 DSL 规格 |
| `engine/scripts/smoke.mjs`、`engine/scripts/preflight.mjs`、`engine/scripts/bench.mjs`、`engine/scripts/pxs-manifest-acceptance.mjs`、`engine/scripts/art-acceptance.mjs`、`engine/scripts/creature-acceptance.mjs`、`engine/scripts/creature-action-acceptance.mjs`、`engine/scripts/creature-effect-acceptance.mjs`、`engine/scripts/vfx-acceptance.mjs`、`build.sh` | Node 冒烟/像素黄金哈希、`.pxs` 递归 preflight、渲染性能基准、69 卡片 / 235 次冻结黄金比较、组合式 Art 回归门禁，以及 Creature Foundry 验收（后者可 `--png=目录` 导出展厅卡片）、MoonBit wasm release 构建 |
| `engine/scripts/vfx-regression.mjs`、`engine/scripts/vfx-raw-invariant.mjs`、`engine/scripts/vfx-contract.mjs`、`engine/scripts/vfx-coverage-policy.json`、`engine/scripts/vfx-golden.json`、`engine/scripts/vfx-raw-golden.json` | 244 个 VFX 效果在 1×/2× 的 2054 帧冻结黄金；校验 index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation、coverage 统计、debug、元数据与版本化 coverage policy。两个回归入口共用 candidate/diff/manifest/promote/check CLI；授权与采样分离，按 `(effect, scale, canonicalTick, seed, channels)` 审阅逐帧 diff |
| `engine/scripts/vfx-holy-bench.mjs`、`engine/scripts/vfx-gallery-bench.mjs` | Holy pillar 原生帧/卡片/画廊基准，以及同进程 AB/BA 交错、5 轮、nearest-rank median/p95、内存高水位和 gallery/card/lab/selected-seed 像素序列门禁 |
| `engine/scripts/vfx-file-guard.mjs` | 保存/核对源码文件 SHA 快照；排除 `_build/.git/node_modules`、WASM/SHA sidecar、`.mbti` 与三个编排器所有黄金/manifest 文件 |
| `engine/scripts/vfx-ui-contract.mjs`、`engine/scripts/vfx-respawn-contract.mjs`、`engine/scripts/vfx-js-gate.sh` | UI 精确 timeMs 复用门禁、独立 Respawn target-space/raw composite/尾部契约，以及 JS-only Holy loader 测试门禁 |
| `engine/scripts/check-raw-abi.mjs` | 只读校验源码导出、`.mbti`、文档/JS 名称与 WASM 导出；`engine/build.sh` 在复制 WASM 后自动调用 `--write` 生成 `engine/wasm-pkg/raw.d.ts` 标记区，手工 `--write` 仅用于异常恢复 |
| `engine/scripts/check-public-api.mjs` | 校验公共包只有 loader、version 与 `pf.dsl`，且公共类型不泄露 raw ABI |

## 运行

以下命令默认在仓库根目录执行。仓库已带 `engine/pkg/pixel_foundry.wasm`，浏览器与 Node 验收不必先构建；只有修改 MoonBit 源码或 ABI 时才需要重建。任务导向的操作主入口是 [`docs/USAGE.md`](docs/USAGE.md)；本 README 保留能力总览与常用命令摘要。

### 浏览器五步启动

1. 在仓库根目录启动静态 HTTP 服务：

   ```bash
   npm run demo
   ```

2. 打开单一演示画廊：<http://127.0.0.1:8898/demo/index.html>。不要直接双击 HTML 使用 `file://`；WASM 与场景文件需要 HTTP 加载。该画廊是最小化的演示壳，不是公共 API 的一部分。
3. 浏览或过滤 69 张唯一卡片。扁平清单 `demo/pxs-manifest.js` 按内容生成卡片，旧六标签 / 六面板与营销式面板介绍已移除：

   | 内容分类 | 卡片数 |
   |---|---:|
   | 角色、生物与机械 | 7 |
   | 世界、建筑与空间 | 20 |
   | 物件与材质研究 | 7 |
   | 动画与物理 | 4 |
   | 特效与动作 | 5 |
   | 像素艺术与风格化 | 15 |
   | 工具与技术 | 11 |

   画廊包含 `indexed_profile.pxs` 的 4 张卡片，并排除重复的独立 `3d_blackhole.pxs` 卡片。`windsong.pxs` 以一张名为 `windsong` 的宽卡片实时播放程序化无限原创沙海闯关：在《风之旅人》式金色沙海像素美术中自动奔跑、跳坑、顶符石、踩踏从 Creature Foundry 提取的甲虫 / 鸣蛙 / 沙狐、弹风花、收集光粒，叠加 HIT SPARK / LIGHTNING STRIKE / FIRE PILLAR 示例特效；每 4 秒一个节奏段，由段索引哈希切换敌人、符石、风花与光粒，不设固定关卡循环；不需要交互、拆卡、MP4 或外部素材。
4. 使用分类与搜索框过滤卡片；当前状态通过 `replaceState` 写入 `?category=<id>&q=<text>`。卡片标题都是 `#<card-id>` 深链接，打开后会显示、滚动并加载目标；过滤操作会清除失效的卡片 hash。每张卡片的控件来自 `.pxs` 的 `describe` 元数据，可播放 / 暂停、重启、定位并调整参数。控制器只负责 UI 状态、`setParams`、`render` 与 `putImageData`。
5. VFX 画廊与检查器仍通过选片联动：
   - 点击画廊卡片选中效果，并把该效果时间重置到 0；检查器显示名称、类别、时长、fps、loop / one-shot 与事件时间。
   - 搜索同时匹配**名称与类别**；选中项仍在过滤结果中时移到其所在页，仅当选中项被过滤掉时才回第 1 页并改选首个结果。
   - 参考 1× 为 5×3、每页 15 个；放大 2× 为 3×3、每页 9 个。VFX 的 `clarity` 参数只切换 VFX 画廊布局与 VFX 显示模式，不改变其它卡片风格；公共包没有 `setClarity` 方法。
   - Seed 在输入框 `change`（提交 / 失焦）时生效，并夹到 `0..9999`，不是每敲一个字符就重绘。
   - 暂停会冻结时间；暂停时点“重启”只把时间归零，**不会恢复播放**，需再点“播放”。
   - 一次性效果在空结束帧停留 450ms 后重播；循环效果在 duration 处精确回绕。

   懒加载最多同时保留 24 个活动场景；离屏或被过滤的卡片会销毁场景 / 库句柄，重新进入视口或过滤结果时再加载。整个画廊共享一个 WASM 实例和一个渲染循环。画廊另按 clarity / selected / seed / ids / cycle-tick / ended 签名跳过未变化的画廊重绘；检查器仍按精确 `timeMs` 重绘。重建 WASM 后若仍看到旧页面，使用 Cmd/Ctrl+Shift+R 硬刷新。

### npm / 包入口

```bash
npm install pixel-foundry
```

```js
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
```

- 公共包只导出 `loadPixelFoundry`；加载结果只有 `pf.version` 与 `pf.dsl`。`pf.dsl` 方法为 `loadLibrary/destroyLibrary/load/sceneCount/describe/setParams/render/pixels/indices/palette/paletteCount/uniqueColors/size/imageData/destroy/error`。
- 包入口与 API 说明：[`engine/pkg/README.md`](engine/pkg/README.md)；TypeScript 类型：[`engine/pkg/index.d.ts`](engine/pkg/index.d.ts)；完整使用手册：[`docs/USAGE.md`](docs/USAGE.md)。
- `package.json` 发布 `index.js`、`pixel_foundry.wasm`、`README.md`、`README.en.md`、`index.d.ts`、`LICENSE`（另有 npm 自动包含的 `package.json`），并导出包根与 `./pixel_foundry.wasm`。**不包含** `demo/`、`docs/`、`engine/scripts/` 或 `build.sh`。
- 浏览器中默认从 `engine/pkg/index.js` 同目录加载 `pixel_foundry.wasm`；自定义部署时可显式传入 URL 字符串或 `URL`。Node 还支持本地路径、`file:` URL、`ArrayBuffer` 与 `ArrayBufferView`；浏览器仍需 HTTP，不能用 `file://`。
- 需要 `.pxs` 样例时使用源码仓库的 [`demo/scenes/`](demo/scenes/) 与唯一规范 [`docs/DSL.md`](docs/DSL.md)；npm 消费者需要自备 `.pxs` 文本或自己的场景文件。
- 原始 WASM 由独立内部包 `pixel-foundry-wasm` 提供，`loadRawPixelFoundry()` 返回 `{ raw, memory }`，不是推荐业务入口；细节见 [`docs/INTERNAL-ABI.md`](docs/INTERNAL-ABI.md)。

### 源码仓库验证

#### 当前快照：不晋升黄金的验收

这些命令不写黄金或 manifest，适合先确认仓库自带产物与冻结快照一致；用途、PNG 导出与完整门禁边界见 [`docs/USAGE.md §7`](docs/USAGE.md#7-源码验证与-vfx-黄金生命周期)：

```bash
npm run api:check
npm run docs:check
npm run demo:contract
npm run demo:check
npm run accept:pxs
npm run art:accept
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

`demo:check` 紧随 `demo:contract`，校验单画廊 69 卡片清单、分类与源码结构。
`accept:pxs` 覆盖 69 张唯一画廊卡片与 235 次冻结黄金比较；`art:accept` 紧随其后运行，
是 typed `art` 资产与普通 2D 实体的组合式回归门禁。三个门禁都包含在
`verify` / `verify:ci` 中。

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
# engine/build.sh 会在复制 WASM 后自动生成 engine/wasm-pkg/raw.d.ts；常规验证不要手工运行 --write
node engine/scripts/check-raw-abi.mjs

# 再运行“当前快照：不晋升黄金的验收”中的全部命令，以及 JS-only Holy loader 与性能门禁
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre-ws3.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json

# 辅助报告比较，不替代上面的批准门禁；baseline 必须是事先保存的测量文件
node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json
```

画廊 bench 直接调用内部 raw `pf_vfx_render_gallery` / `pf_vfx_render_lab` 等工作负载，**不经过**通用 `demo/pxs-app.js` 的重绘路径或 raw `pf_vfx_render_lab_cached` 分支；因此它证明的是 WASM gallery/card/lab/selected-seed 工作负载的像素与性能门禁，不能单独证明浏览器 lazy display / cached inspector 路径无性能回归。浏览器 smoke 验证这些路径的行为与像素一致，`vfx-ui-contract.mjs` 只做源码级 exact-time 检查，二者都不是该浏览器路径的性能门禁。

#### VFX 黄金生命周期（仅有意变更时）

黄金操作与维护者流程见 [`docs/USAGE.md §7`](docs/USAGE.md#7-源码验证与-vfx-黄金生命周期)。本 README 只保留不变契约，避免维护两套命令。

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
- `generation` 不是独立的 `--generation` 开关；它由 raw API 与回归 CLI 契约捕获。任何后续 ABI 变更都必须由同一 owner 重建；`engine/build.sh` 会自动生成 `engine/wasm-pkg/raw.d.ts` 的 raw-abi 标记区，随后运行无参数检查。不得手工维护标记区。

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
| installed package 中没有 `engine/scripts/` 或 `build.sh` | 这些是源码仓库工具，不在 npm 发布文件中；包消费者按 `engine/pkg/README.md` 使用 `loadPixelFoundry` 与 `pf.dsl` API。 |
| VFX 重启后仍不动、2× 每页数量变了 | 暂停时重启不会恢复播放；2× 页容量为 9，1× 为 15，均为预期行为。 |
| gallery / Holy bench 没有 baseline 或无法比较 | 先保存变更前 WASM / 测量文件；没有 baseline 的 Holy 报告只是辅助测量，不是批准门禁。 |


## 使用入口

最快的方式是在浏览器打开单一画廊；嵌入程序时安装 `pixel-foundry` 并使用
`loadPixelFoundry` / `pf.dsl`。完整示例与限制见 [`docs/USAGE.md`](docs/USAGE.md)，唯一语法规范见
[`docs/DSL.md`](docs/DSL.md)。

### `.pxs` DSL 快速路径

在浏览器打开画廊后，可用分类或搜索定位卡片；修改 `demo/scenes/*.pxs` 后硬刷新即可。最小场景如下：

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
  params {
    number x = 60 min=0 max=160 step=1
    bool outlined = true
  }
  backdrop gradient from=n to=o
  backdrop stars count=32 seed=3 y_max=36 color=w
  entity orb clip=bob at=(x,"30+4*sin(t*4)") scale=2 outline=outlined
}
```

`demo/scenes/` 共 25 个 `.pxs` 文件：23 个场景源文件（70 个场景）与 2 个资产库。画廊选取
69 张唯一卡片，包含 `indexed_profile.pxs` 的 4 张卡片，并排除重复的独立
`3d_blackhole.pxs` 卡片。主要场景族：

- `2d_garden.pxs` — 2D 视差草地：layer 视差、stars/glow/ellipse/polygon、pattern 瓦片、字符画 clip、track 帧事件（`event_text`）、`clouds` 云层背景操作与 `particle` 萤火；
- `2.5d_harbor.pxs` — 2.5D 斜视港湾：`slices` 精灵切片小屋（`emissive y` 发光窗）、`cone` 屋顶、`carve` 四视图板条箱、billboard 角色 clip、灯塔与 y-sort/阴影；`rain`/`water` 背景操作；
- `3d_studio.pxs` — 3D 切片影棚：`sphere/torus/cylinder/box` 形状 + `StackMaterial` 扫掠 + OrbitCamera 转台 + 投影软影；
- `3d_bouncer.pxs` — 3D `physics` 块：8 颗不同材质切片球在 60Hz 固定步长 `PhysicsWorld` 中下落、碰撞、回弹；
- `3d_rig.pxs` — 3D `rig` 层级绑定：多部件切片机器人 + `particle` 火花 + `effect` 暗角/扫描线；
- `3d_orrery.pxs` — 3D 浑天仪：模型帧动画 `clip sun_pulse`（track 帧事件 PULSE/FLARE）+ 表达式 3D 椭圆轨道行星 + `torus` 环仪 + 粒子光尘 + `effect` 暗角；
- `reuse_duo.pxs` — 资源复用：同一 `.pxs` 共享 palette/model/rig，声明 warm/cool 两个独立 3D 场景；
- `3d_gallery.pxs` — 3D 像素光廊：柱廊、地台、悬浮球/环/晶体、自发光、轨道相机、软影、光尘与暗角/扫描线；
- `assets/common.pxs` + `3d_library.pxs` — 跨文件资产库：`library common` 声明共享 palette/model，`import common` 驱动 warm/cool 两个独立 3D 场景；
- `assets/leaf.pxs` + `3d_nested_library.pxs` — 嵌套资产库：`leaf` 导入 `common`，场景只导入 `leaf`；
- `3d_material_matrix.pxs` — 从原生 `showcase_studio` 迁移而来的 DSL 画廊示例：金属/介质 roughness 扫掠、实体级材质覆盖、清漆环与投影阴影；不是像素精确原生替代；
- `3d_solar.pxs` — 从原生 `showcase_solar` 迁移而来的 DSL 画廊示例：八行星倾角轨道、太阳/月球/土星环与粒子尘埃；不是像素精确原生替代；
- `3d_atmosphere.pxs` — 从原生 `showcase_atmosphere` 迁移而来的 DSL 画廊示例：云海浮岛、树木、日落光晕与瀑布粒子；不是像素精确原生替代；
- `3d_city.pxs` — 从原生 `showcase_city` 迁移而来的 DSL 画廊示例：暮色港口、梯田山城切片屋舍、灯塔扫光、游船、浮岛与瀑布/萤火/灯笼粒子；不是像素精确原生替代；
- `3d_rotunda.pxs` — 从原生 `showcase_gallery` 迁移而来的 DSL 画廊示例：暗色柱廊圆厅、发光窗棂、透视地缝、抛光台座、悬浮玻璃球与三颗环绕自发光灯笼球；不是像素精确原生替代；
- `indexed_profile.pxs` — 同一构图的四种合法输出 profile：`legacy`、`indexed_dither`（16 色）、`indexed`（32 色）与 `rgb565`。`indexed16_profile` / `indexed32_profile` 是场景名，不是 profile token。

### 在 JS 中使用公共 API

推荐使用 `pf.dsl`：它接受字符串/字节输入，自动处理 WASM 源缓冲区与像素视图。npm 消费者从
`pixel-foundry` 导入；仓库内示例可从 `./engine/pkg/index.js` 导入。

```js
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
const library = pf.dsl.loadLibrary(commonSource);
if (!library) throw new Error(pf.dsl.error());

let handle = 0;
try {
  handle = pf.dsl.load(sceneSource, { library, sceneIndex: 0 });
  if (!handle) throw new Error(pf.dsl.error());

  const description = pf.dsl.describe(handle);
  pf.dsl.setParams(handle, { seed: 23 });
  if (!pf.dsl.render(handle, 1000)) throw new Error('dsl render failed');
  ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
  console.log(description.size);
} finally {
  if (handle) pf.dsl.destroy(handle);
  pf.dsl.destroyLibrary(library);
}
```

`describe` 返回 typed 参数元数据；`setParams` 原子校验批量更新，枚举在 JS 中传字符串、布尔传
布尔值。`pixels/indices/palette/size/imageData` 返回借用视图，跨帧保存需先复制。

### Art 演示路径

画廊的 69 张卡片由扁平清单按内容分类；清单中的 family 只用于说明来源与冻结黄金映射，不是
导航面板。所有卡片都由 `.pxs` 通过通用 `demo/pxs-app.js` 控制器驱动，JS 不解析 DSL 或
绘制场景像素。

| 场景族 | 卡片数 | 实现 |
|---|---:|---|
| Labs | 22 | `labs.pxs` 的 22 个闭集 generator 操作，均接受 `seed` / `speed` |
| 经典 DSL | 17 | 2D / 2.5D / 3D 场景、资源复用与嵌套库 |
| 原生 Showcase | 8 | `showcase_native.pxs`：7 个 `showcase_*` 操作保留冻结原生像素，黑色黑洞场景复用 `blackhole` |
| Indexed Art | 9 | `art_sand_ruins.pxs`：typed `art` 资产 + 普通 2D 实体 |
| 输出 profile | 4 | `indexed_profile.pxs` 的 legacy / indexed 16 / indexed 32 / rgb565 卡片 |
| Creature Foundry | 6 | `creature_lab` 的舞台、管线、动作、调色板与特效视图 |
| VFX Foundry | 2 | `vfx_gallery` 与 `vfx_inspector`，保持选片联动 |

Indexed Art 的公开路径不是 generator，而是七个必填的闭集 typed stage：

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
```

`generator indexed_art` 已移除；raw `pf_art_*` 仅用于内部回归 / benchmark oracle。Art 实体
仅支持 2D，`output=indexed` 通过普通 `pf.dsl` getter 返回精确 indexed 帧。含 Art 的场景
不能显式写 `palette=`；多个 Art 实体必须共享相同 profile tier 与 palette-B bit。

VFX `clarity` 只影响 VFX 画廊布局与 VFX 显示模式，不改变其它卡片风格。类型化
`creature/vfx` 资产声明仍为后续计划。

### 内部 ABI

公共包没有 `pf.raw` / `pf.memory`。需要原始指针、线性内存或 ABI 契约时，使用独立内部包
`pixel-foundry-wasm` 的 `loadRawPixelFoundry()`，并遵循
[`docs/INTERNAL-ABI.md`](docs/INTERNAL-ABI.md)；它不是推荐业务入口。raw `pf_art_*` 保留为
Indexed Art 的内部回归 / benchmark oracle，不是浏览器画廊的实现路径。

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
| `indexed_art*.mbt` / `art_pipeline.mbt` / `art_entity.mbt` / `art_overlay.mbt` / `dsl_parser_art.mbt` / `dsl_compile_art.mbt` / `ffi_art.mbt` | 16/32/64 色纯编码沙丘遗迹关键帧、typed `art` stage / 2D 实体组合与库导入，以及内部 raw Art oracle ABI |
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
| `dsl_ast*.mbt` / `dsl_lexer.mbt` / `dsl_parser*.mbt` / `dsl_expr*.mbt` / `dsl_params.mbt` | `.pxs` AST、词法、语法（assets / scene / params）、表达式与 typed 参数 schema |
| `dsl_color.mbt` / `dsl_compile*.mbt` / `dsl_library.mbt` / `dsl_validate.mbt` / `dsl_runtime*.mbt` / `sdk_dsl*.mbt` | 颜色 helper、校验/编译、跨文件资产库、声明/实体诊断、2D/2.5D/3D 运行时、WASM 句柄/错误缓冲、常驻预算与有界解析缓存 |
| `labs_types.mbt` / `labs_render_*.mbt` / `showcase_render_*.mbt` | Labs 与原生展示的闭集 typed dispatch、独立 render context 与 generator 全屏渲染路径 |
| `sdk_pool.mbt` / `sdk_surface.mbt` / `sdk_sprite.mbt` / `sdk_stack.mbt` | 内部通用 HandlePool 与 Surface/Sprite/Animation/Stack/Clip SDK；不属于公共 npm API |
| `ffi*.mbt` / `demo_*.mbt` / `showcase_*.mbt` / `render_common.mbt` | ABI 导出、自动演示工作台、原生能力样例与公共绘制 helper |

## 验证

历史引擎 / VFX 集成快照（2026-12-23，DSL-only 演示迁移前的编排器门禁记录；保留为性能与回归基准，不代表当前画廊验收）：

| 项目 | 最终结果 |
|---|---|
| MoonBit WASM check | **exit 0**；`moon: no work to do` |
| MoonBit WASM 白盒套件 | **270 / 270 passed，0 failed** |
| 唯一 WASM 产物 | **2,229,202 bytes**；SHA-256 `ea8e7f80384fe387390f63e44fed8934d18124a33e6052f30d5afb490fdea957` |
| raw ABI | **429 functions / 1 memory export / 351 `.mbti` signatures / 420 documented-JS names**；零 import |
| `.pxs` preflight | 历史记录：**18 文件、21 场景、2 资产库**全部通过；当前语料为 **25 文件、70 场景、2 资产库** |
| `.pxs` 画廊清单验收 | **69 张唯一卡片 / 235 次冻结黄金比较** |
| 主 VFX 回归 | 244 effects / 21 categories / 2054 frames；policy `vfx-raw-frame-v2@2`；baseline `e4620f937dc1bd90d439b6d1fa70a0a473347758bacddb3a7352d37bb4c3ad7b`；manifest `2c44d3f41924ecb89a3b25ac813e6ec3b039e23bd78eff3a6cba225e2ee50968` |
| raw VFX 不变量 | 同 244 / 21 / 2054；baseline `6c640962ff7c96c3cdb378410cd6ad0776c6a593c76664fd7bf2cee61301624c`；manifest `42865b8c01eceb3d5b1a3f06cb389829fa5a6b0cb013add27e932c00136bb99a` |
| VFX acceptance | 244 effects / 21 categories / 732 events；循环接缝、空结束帧、调色板与确定性 seek 通过；**5789.1ms** |
| 画廊 A/B | 同进程 AB/BA 交错 **5 轮**；gallery/card/lab/selected-seed **4 / 4 pixelsEqual=true**；内存增长 **0 bytes** |
| Holy A/B（辅助） | effect 145；1× / 2× 均通过；每负载 30 帧 + 5 warmup；`failures=[]`；内存增长 **0 bytes** |
| 全类别比较（辅助） | 报告统计 **total=42、improve=41、regress=0**；`before2=82.682345ms → after2=63.755557ms`，ratio **0.771090**（约降低 22.89%） |
| 浏览器 VFX smoke | 可见 GUI、1×/2× 尺寸、类别/分页/搜索、Snake 选中、seed 23→24、lazy display，以及 1× 连续三帧与 2× 同参数样本的 gallery/lab 浏览器—Node 像素一致通过；可见错误标志正常，**`approved=true`**。console/log/exception 读取能力不可用，未收集控制台错误 |

上表数值来自迁移前提供的编排器门禁、画廊/Holy A/B、全类别比较与浏览器记录，保留为历史基准。该摘要未单列 JS-only Holy loader、UI/Respawn 契约的独立执行结果，因此不计入本次已通过项；下文 `bench.mjs` 与既有全量浏览器回归数字也保留为历史基准记录。

- `moon -C engine check --target wasm`：最终集成门禁要求 0 warning / 0 error；WASM 零 import，raw 导出与单 `memory` 由 `check-raw-abi.mjs` 按实际产物核对。
- `moon -C engine test --target wasm`：完整 WASM 套件，包含 Pixel HQ、DSL、HandlePool、数学图形、覆盖率 AA、Indexed Art、Creature Foundry 与 VFX 生命周期契约；最终 **270 / 270 passed，0 failed**。JS-only Holy loader 不在该目标内，必须由 `engine/scripts/vfx-js-gate.sh` 单独执行。
- `engine/scripts/vfx-js-gate.sh`：显式运行 `moon -C engine test --target js`，覆盖 `#cfg(target="js")` 的 Holy golden loader；未运行前不得把 JS loader 计为通过。
- `node engine/scripts/check-raw-abi.mjs`：只读核对源码导出、`.mbti`、文档/JS 名称、实际 WASM 导出与 `engine/wasm-pkg/pixel_foundry.wasm.sha256`。历史产物为 **429 functions、1 memory export、351 `.mbti` signatures、420 documented/JS names**。新增 `pf_vfx_field_display` / `pf_vfx_generation` / `pf_vfx_render_lab_cached` 等 ABI 后，由唯一构建 owner 运行 `./build.sh`；构建会自动更新 `engine/wasm-pkg/raw.d.ts` 标记区，最后复跑无参数检查。标记区不手工维护，公共 `engine/pkg/index.d.ts` 只声明 `loadPixelFoundry`、`pf.version` 与 `pf.dsl`。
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
- `node engine/scripts/vfx-ui-contract.mjs`：源码级回归，拒绝通用 `demo/pxs-app.js` 控制器的 tick-only `lastTick` 跳过，要求精确 `timeMs` 到达 VFX 重绘；本次提供的历史门禁摘要未单列该命令的独立执行结果。
- `node engine/scripts/vfx-respawn-contract.mjs`：独立 target-space oracle，断言 1100ms reviewed 列 `[81,74,82,73,80,84]`、raw display/coverage 单次合成、1200ms 六列与 tick 48/49/50 尾部预算；`--static` 只运行源码 guard 检查。2026-12-23 文档核对时 `--static` 输出 `RESPAWN CONTRACT OK: static guard`，但不带 `--static` 的运行时 fixture 失败：1100ms 六列均未满足 single raw display/coverage composite，1200ms 该列数为 0（预期至少 6）。因此运行时契约当前不计入通过项，详见 [`docs/USAGE.md §8`](docs/USAGE.md#8-已知限制)。
- `node engine/scripts/creature-action-acceptance.mjs`：10 个动作的接触 / 冻结 / 恢复边界、草靶反应与碎草、4 种身体状态、调色板精确、颜色 / 光缓冲独立性、任意 seek 确定性与动作 / 状态卡片导出。
- `node engine/scripts/creature-effect-acceptance.mjs`：6 个纯函数配方与 24 个命名事件的 30 fps 对齐、调色板精确、独立光缓冲、结束帧为空、seed 变化与任意 seek 确定性；`--png=screenshots` 导出每个效果的事件接触表与总 roster。
- `node engine/scripts/vfx-acceptance.mjs`：逐一验证 244 个效果、21 类别、732 个规范事件、160×120 帧、30 fps 对齐、调色板精确、循环接缝、一次性结束帧为空与乱序 seek；接触表使用最终 `display` 合成帧，`--png=screenshots` 导出 21 张类别接触表和完整 roster。
- `npm run art:accept`：组合式 Art 回归门禁，验证 typed `art` 资产、普通 2D 实体、16/32/64 色 indexed 输出、palette/ramp/dither A/B 与确定性 seek；在 `accept:pxs` 之后运行。
- `node engine/scripts/smoke.mjs`：原生 30 表面 + 数学 canvas API + Warp/Curve/SDF/PBR/Fourier/Grammar/Grid/Geometry/Flame/HQ SDK + 句柄 SDK + 12 个单场景 `.pxs` + 双场景复用 `.pxs`（warm/cool 各 0/1000/2000ms 固定 FNV 黄金哈希）+ 跨文件/嵌套资产库 + 多错误诊断与 handle 生命周期，并校验固定像素黄金哈希、16/32 色 indexed palette membership、16/32/64 Art 英雄帧黄金，以及 10 只生物 × 原生 / 3× HD 黄金、调色板精确索引、4 张循环展厅卡片与 10 个动作 / 目标黄金与 4 个身体状态黄金、6 个纯函数特效黄金，以及 VFX Foundry 的 244 条目注册表、21 类别与 12 个 critter 黄金。
- 既有 `bench.mjs` 基准记录（非本次最终门禁摘要）：一次 500 帧测量约 **9.0–37.4 ms/frame（26.8–110.8 FPS）**，随机器负载波动；`--suite=performance --rounds=5` 另覆盖长轮廓 Fourier、离屏透射、scale=4 stack、HQ 2x/3x/4x 与静态/动态 rig outlined/plain 的中位数/p95。`--suite=art --frames=300 --rounds=5` 的 256×224 静态冷生成 median **8.96ms / p95 18.50ms**，animated 冷生成 median **8.42ms / p95 12.78ms**，热缓存约 **0.0002ms**。`--suite=creature` 测得循环原生帧 median **0.66ms / p95 0.68ms**、3× HD 帧 **3.47ms**、舞台 + 管线卡片 **9.41ms**、动作表 + 调色板卡片 **15.80ms**；固定 tick 动作帧（含目标） median **1.36ms**、动作 + 特效卡片 **1.94ms**（数值随机器负载波动）。相关优化包括 HQ 三行 YUV 缓存、stack voxel 着色缓存、透射离屏早退与方向复用、Rig pose/顺序复用、区域描边、粗线单次合成与句柄池预检。
- Indexed Art 固定 tick 产物：`screenshots/keyframe_t0000_p16.png`、`keyframe_t0000_p32.png`、`keyframe_t0000_p64.png`、`animation_t0000_p16/p32/p64.png`、`animation_t0012_p16/p32/p64.png` 与 `art_lab_t0000.png`；Creature Foundry 为 `screenshots/creatures_roster.png`（十只生物的舞台卡片）与 `screenshots/creature_<n>_<name>.png`（每只生物的舞台 / 管线 / 动作表 / 调色板 / 动作特效五张卡片，由 WASM 帧缓冲合成）；另有 `screenshots/creature_action_<n>_<name>.png`、`creature_actions_roster.png`、`creature_status_<1..4>_traveler.png` 与 `creature_statuses_roster.png`；纯函数特效另有 `creature_effect_<n>_<name>_events.png` 事件接触表与 `creature_effects_roster.png`；VFX Foundry 另有 `vfx_<category>_contact.png` 21 张类别接触表与 `vfx_roster.png`。正确性黄金使用解码后的 index/RGBA/light 哈希，不依赖 PNG 编码器。
- 当前画廊验收记录：扁平清单包含 **69 张唯一卡片**，`accept:pxs` 执行 **235 次冻结黄金比较**；旧六面板 / 64-canvas 浏览器记录属于迁移前历史，不再作为当前 UI 验收证据。旧导航截图已从 README 移除，待画廊改版后重新采集；Art / Creature / VFX 像素截图继续保留。

## 许可证

Pixel Foundry 以 [Apache License 2.0](LICENSE) 开源。第三方参考与归属保留在
[`docs/THIRD-PARTY-NOTICES.md`](docs/THIRD-PARTY-NOTICES.md)。
