# Pixel Foundry — 像素建模 / 场景 / 动画引擎 + `.pxs` DSL

[中文](#) · [English](DESIGN.en.md)

> 目标：一套**面向像素创作的全栈引擎**。引擎与原生样例由 MoonBit 编写并编译进**单个自包含的 `pixel_foundry.wasm`**；`.pxs` 场景以文本源文件提供，并在同一 wasm 内解析、编译与渲染，支持 2D / 2.5D / 3D 经典场景的声明式建模，降低像素建模、场景塑造、时间动画的门槛。

> 仓库分为 `engine/` 与 `demo/` 两个子项目：下文列出的 MoonBit 模块均位于
> `engine/`，浏览器演示位于 `demo/`，根目录 `package.json` 提供统一编排命令。

## 1. 定位与原则

- **像素建模**：sprite-stacking skill 是实现核心之一——四视图 → visual hull → 水平切片 → 叠层渲染；同时支持 layer sprite 切片、内置切片形状（sphere/torus/cylinder/box/cone）、字符画精灵、法线与自发光贴图、像素材质、整栈描边。
- **空间不止 2D**：2D（视差/瓦片/精灵动画）、2.5D（斜视/顶视 y-sort + billboard + 切片挤出物体）、3D（z 轴切片栈世界 + 正交轨道相机 + 材质光照/阴影/层级/物理）都是引擎一等场景模式。
- **专属 `.pxs` DSL**：可读块语法声明 palette / art / sprite / model / material / clip / scene / params / generator / backdrop / layer / entity / track；解析、校验、编译、表达式求值、渲染全部在 MoonBit → wasm 内完成，JS 不解析 DSL、不绘图。`docs/DSL.md` 是唯一语法/语义标准。
- **公共 API 边界**：npm 包 `pixel-foundry` 只导出 `loadPixelFoundry`，加载结果只有 `pf.version` 与 `pf.dsl`。`.pxs` 是唯一对外创作/渲染 DSL；Indexed Art 通过 typed `art` 资产与普通 2D 实体组合，Creature、VFX 与 Labs 演示通过 `.pxs` generator。原始 `pixel-foundry-wasm` 包返回 `{ raw, memory }`，仅供内部测试、benchmark、ABI 契约与高级宿主；raw `pf_art_*` 是内部回归 / benchmark oracle，不是演示实现路径，详见 `docs/INTERNAL-ABI.md`。
- **单 wasm 产物**：`./build.sh` 只生成唯一编译产物 `engine/pkg/pixel_foundry.wasm`（零 import，导出 `memory` 与渲染/DSL 函数）及其 SHA sidecar；不生成独立 JS 脚本/素材包/运行时解析器；浏览器页面只做极薄的加载与 `putImageData` 展示壳（加载失败时的错误占位图除外）。
- **软件帧缓冲**：唯一真相是 `Surface` 里的 `0xAABBGGRR` RGBA 像素数组（小端内存字节即 `[R,G,B,A]`）；所有图元/精灵/切片/背景/效果均为软件最近邻光栅化。
- **确定性**：显式时间 `t`（秒）/ `tick`（60Hz 整数）；无状态 `frame_at`、闭式表达式、固定步长 `PhysicsWorld`。确定性按 generator 族定义：纯函数帧按绝对时间随机访问，DSL physics 在 rewind 时重放固定步，Labs `timeline` 保留顺序状态（向前 delta 上限 0.05s，rewind 重置），原生 Showcase/Labs 时间语义按原生路径保留。
- **零第三方依赖**：MoonBit 内核仅使用标准库 math，后端零 import。

## 2. 引擎分层与模块结构

```text
allocation_guard.mbt  Int64 checked 面积/体积与像素预算
color.mbt           颜色打包/混合/mix/rgba（0xAABBGGRR）
surface.mbt         Surface 帧缓冲（clip、alpha、填充、blit/outline）
surface_blend.mbt   混合模式像素操作（裁剪后直写、透明/不透明快速路径）
raster.mbt          Bresenham、矩形、中点圆/椭圆、扫描线多边形、动态栈洪水填充、Bayer
font.mbt            5×7 ASCII 位图字体
sprite.mbt          Sprite2D / draw_sprite / slice_sheet / Animation / frame_at
palette.mbt         PaletteMap 调色板置换
pattern.mbt         PatternBrush 图案铺贴/盖印/图案线
snapshot.mbt        Snapshot 深拷贝 + RLE 编解码
stack.mbt           SliceStack / StackClip 数据模型
stack_render.mbt    水密逆向映射、逐片 tilt/sway/reveal、直接帧缓冲写入
stack_lighting.mbt  法线 27 向量 LUT、自发光、方向光
stack_outline.mbt   整栈/整组一次 1px 外描边
slice_shapes.mbt    sphere / torus / column / box / cone 切片生成
carve.mbt           四视图 visual hull（输出栈兼作占用缓冲）
rig.mbt             RigPart / Rig / draw_rig
camera.mbt          OrbitCamera 与每帧复用的投影基向量
stage_entity.mbt    StageEntity：切片 clip + billboard clip + rig
stage.mbt           Stage 深度排序 / sort_bias / 投影软影 / render_stage
timeline.mbt        FrameEvent / AnimTrack / Timeline + 动画混合
physics.mbt         PhysBall / PhysicsWorld 固定步长物理
curve_math.mbt      参数曲线、Bézier、clamped cubic B-spline（de Boor）、自适应扁平化
analytic_curves.mbt 直线/抛物线方程、极坐标、心形线、玫瑰线
fourier.mbt         离散 Fourier 系数与闭合轮廓重建
coverage.mbt        4×4 直线覆盖率、8-subscanline 多边形 AA
raster*.mbt         crisp 图元、Int64 可见矩形裁剪、线与多边形栅格化
noise_core.mbt      Perlin/Simplex/fBm/ridged 与像素矩形采样
field_kit.mbt       D2M1N3 多项式高度场、解析法线、地形与 marble/wood/stone
dual2.mbt           forward-mode AD 标量与导数传播
warp_graph.mbt      静态 warp 图、Jacobian、解析法线与域扭曲渲染
warp_presets.mbt    marble/cloud/stone/swirl/terrain 预设
curve_flatten.mbt   Point2/Polyline2、L∞ 点段距离、离散 Fréchet
arc_length.mbt      累计弧长、恒速重采样、offset/dash
polyline_simplify.mbt  sampled local-Fréchet 确定性简化
sdf_bake.mbt        闭合 contour 固定点 SDF 烘焙
sdf_sample.mbt      双线性采样、shape coverage 与 glow
sdf_atlas.mbt       shelf packing 与 atlas 采样
sdk_sdf.mbt         SDF/Atlas 句柄 SDK
slice_pbr.mbt       metallic-roughness GGX/Smith/Fresnel 与 dielectric coat
stack_pbr.mbt       opt-in 切片 PBR 渲染 wrapper
sdk_pbr.mbt         PBR shade 与 stack drawPbr 句柄 SDK
slice_transmittance.mbt  光侧 depth atlas、Beer-Lambert 与面积光采样
stack_transmittance.mbt  front-to-back premultiplied 切片透射渲染
stack_transmittance_render.mbt  透射 atlas 着色与屏幕空间合成
sdk_transmittance.mbt    transmittance 句柄 SDK
fft.mbt                 Complex、bit-reversal/twiddle、radix-2 forward/inverse、naive DFT 参考
fourier_contour.mbt     周期重采样、FFT 轮廓、低通、morph、epicycle
ffi_fourier.mbt         Fourier SDK scratch 与导出
vec3.mbt               确定性 3D 向量与 Rodrigues 旋转
grammar_turtle.mbt     3D turtle 朝向帧、branch stack、枝宽/叶片/tropism
plant_modules.mbt      确定性植物/树/珊瑚/bush grammar 预设
turtle3d_render.mbt    画家排序与 crisp 像素植物渲染
sdk_grammar.mbt        GrammarPlant 句柄 SDK
laplacian.mbt         GridField、cotangent/grid Laplacian、平滑、曲率与清理
sdk_grid.mbt          GridField 句柄 SDK
geometric_algebra.mbt  齐次点、Plücker 直线与最近点
projective_math.mbt   有限性、归一化与相对退化阈值
projective_geometry.mbt  平面 join/meet 与点面距离
projective_frustum.mbt   切片平面、相机视锥与包含判定
ffi_geometry.mbt      projective geometry SDK
fractal_flames.mbt    固定 seed/样本 flame inference 与 log-density
sdk_flame.mbt         flame Surface/preview SDK
sdf_soft_shadow.mbt   低分辨率 contact-shadow atlas 与 box blur
pixel_hq.mbt          HQ2x/HQ3x/HQ4x 整数 YUV 相似度 + 对角边子像素角切放大
sdk_hq.mbt            Pixel HQ Surface 句柄 SDK
indexed_palette.mbt   OKLab 量化、ColorRamp、Bayer/Floyd–Steinberg 与 lint
indexed_surface.mbt   4/8bpp packed 索引帧与 RGBA 往返
indexed_output.mbt    RGBA → IndexedSurface 最终输出适配层
indexed_art*.mbt      16/32/64 色程序化沙丘遗迹关键帧与内部 raw oracle
demo_indexed_art.mbt 静态 Indexed Art scratch 与缓存（内部）
ffi_art.mbt          内部 raw Art ABI 导出
art_pipeline.mbt / art_entity.mbt / art_overlay.mbt  typed Art stage 组合、2D 实体变换与 indexed overlay
dsl_parser_art.mbt / dsl_compile_art.mbt  art 资产语法、stage 校验、库导入与 2D 实体编译
creature_core.mbt    Creature Foundry 骨骼规格：锥形胶囊 / 圆角盒、骨骼空间图案、剪切开口与材质
creature_pose.mbt    谐波 clip、循环相位、眨眼与前向运动学
creature_project.mbt yaw 正交投影：端面椭圆半轴、深度鼓凸、轮廓中心转轴、逐骨骼包围盒
creature_field.mbt   逐行骨骼分桶的深度缓冲 SDF 扫描（Quilez round cone / 椭圆扫掠 / smin / 剪切）
creature_field_pool.mbt 按尺寸缓存的 CreatureField 池
creature_shade.mbt   2.5D 光照、骨骼空间材质图案（含 PATCHES）、接触阴影
creature_pixel.mbt   色阶 / 孤立色合并 / 选择性描边 / 边缘光 / AA 环、RGBA + 索引、OKLab 色阶 ramp
creature_render.mbt  帧池、render_creature / render_creature_action / draw_creature
creature_view.mbt    10 个可观测阶段视图（剪影 / 骨骼+Z / SDF 环 / 法线 / 深度 / 光照 / 材质 / 色阶 / 后处理）
creature_library.mbt 内置生物库与 authoring helper（世界坐标偏移、镜像、眼睛）
creature_<name>.mbt  旅人 / 狐狸 / 飞鸟 / 锦鲤 / 甲虫 / 幼苗 / 溪蟒 / 沼泽跳兽 / 幕蛾 / 角守卫
demo_creature*.mbt   Creature Foundry 循环展厅卡片（舞台 / 管线 / 动作表 / 调色板）
creature_action_*.mbt 固定 tick 特写动作、接触 / 冻结 / 恢复、稀疏骨骼与根运动键
creature_action_bases.mbt 植物 / 蛇形 / 两栖 / 蛾类 / 重甲基座动作
creature_anchor.mbt   骨骼关节 / 尖端 / 侧向特效锚点
creature_target.mbt   草靶骨骼生物与独立目标字段池
creature_vfx.mbt      确定性尘土 / 火花 / 碎屑 / 水花、目标碎草与独立 emission 光缓冲
creature_status.mbt   燃烧 / 冰冻 / 中毒 / 电击身体像素状态层
ffi_creature_action.mbt 动作帧、调试快照与动作卡片 ABI
demo_creature_action.mbt 动作 / 光缓冲 / 时间线展厅卡片
creature_effect_*.mbt  6 个 30 fps 纯函数特效、命名事件、解析粒子与独立 emission
ffi_creature_effect.mbt 特效帧、事件查询、调试快照与特效卡片 ABI
demo_creature_effect.mbt 索引色 / emission / 命名事件时间线展厅卡片
vfx_types.mbt / vfx_registry.mbt VFX Foundry 244 条目 / 21 类别注册表与规范事件
vfx_palettes.mbt / vfx_draw.mbt palette-local ramps、索引绘制、多边形、3x5 字体与光缓冲
vfx_render.mbt / vfx_resolution.mbt 纯时间调度、规范 1× 与目标感知 2× 帧尺寸解析
vfx_recipes_*.mbt    全类别程序化复刻
vfx_contract_wbtest.mbt VFX 生命周期/复用/画廊/卡片/live-view 契约
vfx_regression_wbtest.mbt JS backend Holy 版本化 coverage policy 黄金一致性测试
ffi_vfx.mbt / demo_vfx.mbt VFX 画廊 / 检查器 / 原生帧 ABI、WASM 合成卡片与精确 timeMs 单条目 field cache
ffi_creature.mbt     Creature Foundry ABI 导出
fractal.mbt         Koch 雪花、Mandelbrot 逃逸迭代
l_system.mbt        L-system 展开与 turtle 2D 渲染
noise.mbt           value noise、fBm、云层与量化地形
dsl_ast*.mbt        .pxs AST 与表达式定义
dsl_lexer.mbt       .pxs 词法
dsl_parser*.mbt     .pxs 语法（assets / art / scene / params）
dsl_expr*.mbt        表达式解析、参数环境与确定性求值
dsl_params.mbt      typed 参数 schema、默认值、原子批量校验
dsl_scene_params.mbt 场景参数状态与渲染求值入口
dsl_color.mbt       hex 解析与颜色查找 helper
dsl_compile*.mbt   .pxs 校验/编译（common/types/palette/indexed/assets/models/rig-clip/scene）
dsl_library.mbt     library <name> 资产库编译与 import 校验
dsl_validate.mbt    重复声明、实体名与 authoring 安全校验
dsl_runtime*.mbt   2D / 2.5D / 3D、Art 2D 实体 dispatch、背景/天气/实体/物理/粒子/后期
labs_types.mbt / labs_render_*.mbt  22 个 Labs 闭集 typed dispatch 与独立 render context
showcase_render_*.mbt  原生展示 typed dispatch、blackhole 与 generator 全屏路径
sdk_pool.mbt        通用 1-based HandlePool
allocation_guard.mbt  Int64 checked 面积/体积与像素分配预算
sdk_surface/sprite/stack.mbt  内部句柄式 SDK（不属于公共 npm API）
sdk_dsl*.mbt        .pxs WASM 句柄、scratch、错误缓冲、常驻预算、解析缓存与 indexed 查询
ffi*.mbt           渲染入口、demo/showcase 表面、canvas ABI
demo_*.mbt         自动演示工作台（按场景族拆分）
showcase_*.mbt     原生 3D 能力样例（按场景/模型/背景拆分）
render_common.mbt  网格、多色垂直渐变、包围盒与区域描边合成 helper
```

## 3. 三种场景空间

| 空间 | 引擎路径 | 能力 |
|---|---|---|
| **2D** | `dsl_runtime` 2D 实体 + 有序 backdrop ops/layers | 屏幕坐标 sprite/clip 帧动画、视差 `layer`、pattern/tile、渐变/星星/光晕/多边形/文字/事件文本、外描边、`flip_x` |
| **2.5D** | `Stage` + 固定/斜视 `OrbitCamera` + billboard 实体 | y-sort 画家排序、billboard 精灵（clip 动画）与切片挤出模型混排、投影软影、视差层、`sort_bias` 地面分层 |
| **3D** | `Stage` + `OrbitCamera` 轨道相机 + `SliceStack` | z 轴水平切片世界、法线/自发光/`StackMaterial`（specular/rim/bands）、逐片 tilt/sway、转台、投影软影、整栈外描边、切片/四视图/形状建模、物理与时间轴 |

## 4. `.pxs` DSL 摘要

完整语法/字段/错误语义见唯一规范 [`docs/DSL.md`](docs/DSL.md)，公共调用见 [`docs/USAGE.md`](docs/USAGE.md)。核心声明：

- `palette <name> { key #rrggbb ... }`
- `art <name> { field= material= palette= ramp= animation= dither= output= }`：七个必填闭集 typed stage，`output=indexed` 与普通 2D `entity art=<name>` 组合；`generator indexed_art` 已移除
- `sprite <name> palette=<palette> { "row" ... }`
- `material <name> { specular= shine= rim= bands= }`
- `model <name> { slices ... | carve ... | sphere/torus/cylinder/box/cone ... ; normals; emissive ...; material ... }`
- `clip <name> { frames ... durations ... loop loop|once|pingpong }`
- `rig <name> { part <part> model= parent= offset=(x,y,z) pivot=(x,y) yaw=<expr> ... }`（层级像素绑定）
- `scene <name> WxH space=2d|2.5d|3d { camera … light … backdrop … layer … entity … track … physics … }`
- `params { number … | enum … values=(…) | bool … }`：typed schema 与 UI 元数据；`describe(handle)` 返回编译后的场景名、尺寸与参数 descriptor，`setParams` 原子校验批量更新
- `generator <closed-op> { field=value … }`：Labs 22 操作、原生 Showcase 的 `showcase_studio/gallery/orrery/physics/atmosphere/solar/city`、`blackhole`、`creature_lab`、`vfx_gallery`、`vfx_inspector` 的全屏生成路径；操作与字段闭集，不接受任意表达式。Showcase 黑色黑洞场景复用 `blackhole`。
- 背景操作：`gradient`（多色 `colors=(...)`）/ `stars / glow / ellipse / rect / line / polygon / text / event_text / pattern / clouds / water / rain / snow`
- 场景效果：`particle { ... }` 闭式粒子发射器（生命周期/速度/散布/重力/halo/前后层）；`effect { vignette= scanlines= tint= tint_alpha= }` 屏幕后期
- 资源复用：一个 `.pxs` 可声明多个 `scene`，共享 palette/art/sprite/material/model/rig/clip；公共 API 为 `pf.dsl.sceneCount(source)` 与 `pf.dsl.load(source, { sceneIndex })`
- 跨文件与嵌套资产库：`library <name>` 文件编译为库句柄；场景用 `import <name>` 选择库。依赖按加载顺序 flatten，循环/前向引用被构造顺序排除；公共 API 为 `pf.dsl.loadLibrary` / `destroyLibrary` 与 `load(..., { library(s) })`
- 表达式：`t`、`tick`、`pi`、`+ - * /`、`sin cos tan abs floor sqrt min max clamp pow`，并可引用场景参数
- 物理：`physics { gravity= bounds=(...) ball entity= radius= restitution= velocity=(...) }` 驱动固定步长 60Hz `PhysicsWorld`（2.5D/3D 实体）
- 输出 profile：`legacy/indexed/indexed_dither/rgb565`；Art 的 `output=indexed` 通过 `pf.dsl.pixels/indices/palette/paletteCount/uniqueColors` 提供精确 RGBA / indexed 输出，含 Art 的场景由 Art 提供活动 palette，禁止头部再写 `palette=`

公共包只有 `loadPixelFoundry`、`pf.version` 与 `pf.dsl`。`load/sceneCount/loadLibrary` 接受 `.pxs` 源码，`render(handle, timeMs)` 使用绝对毫秒时间，`pixels/size/imageData` 返回借用视图，`destroy/destroyLibrary` 释放句柄，`error()` 返回最近诊断。原始 WASM 导出、指针与内存所有权集中记录在 [`docs/INTERNAL-ABI.md`](docs/INTERNAL-ABI.md)，不属于公共 API。

## 5. 验证

```bash
moon -C engine check --target wasm       # exit 0
moon -C engine test --target wasm        # 完整 MoonBit 套件
./build.sh                     # 唯一构建 owner：WASM + SHA sidecar，flock 串行
# engine/build.sh 会在复制 WASM 后自动生成 raw 标记区；下面仅用于异常恢复
# node engine/scripts/check-raw-abi.mjs --write
node engine/scripts/check-raw-abi.mjs # 实际 WASM 导出 / .mbti / JS 名称；raw 标记区由脚本生成
node engine/scripts/check-public-api.mjs # 公共 loader/version/pf.dsl 边界
npm run docs:check       # Markdown fences 与本地链接
npm run demo:contract                    # 通用 .pxs 演示控制器契约
npm run demo:check                        # 单画廊 69 卡片清单、分类与源码结构契约
npm run accept:pxs                       # 69 张唯一画廊卡片 / 235 次冻结黄金比较
npm run art:accept                       # 组合式 Art 回归门禁：typed art + 2D entity + indexed 输出
node engine/scripts/smoke.mjs         # 原生表面 + 句柄 SDK + .pxs 场景 + 诊断 + 像素黄金哈希
node engine/scripts/art-acceptance.mjs --tick=0  # 静态/动画 indexed profile、palette/ramp/dither、seek 确定性
node engine/scripts/bench.mjs --frames=500
node engine/scripts/bench.mjs --suite=art --frames=300 --rounds=5 --json
node engine/scripts/creature-acceptance.mjs  # 生物库黄金不变量、调色板精确、转身语义、展厅卡片；--png=目录 导出 PNG
node engine/scripts/creature-action-acceptance.mjs  # 动作 / 命中冻结 / 草靶 / 状态 / 光缓冲
node engine/scripts/creature-effect-acceptance.mjs # 6 个纯函数特效 / 24 个命名事件 / 事件对齐接触表
node engine/scripts/vfx-acceptance.mjs          # 244 个效果 / 21 类别 / 732 事件 / 循环与一次性契约
node engine/scripts/vfx-regression.mjs --write-candidate /tmp/vfx-candidate.json --baseline engine/scripts/vfx-golden.json
node engine/scripts/vfx-raw-invariant.mjs --write-candidate /tmp/vfx-raw-candidate.json --baseline engine/scripts/vfx-golden.json
node engine/scripts/vfx-raw-invariant.mjs --init /tmp/vfx-raw-candidate.json --out /tmp/vfx-raw-init-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --promote /tmp/vfx-raw-candidate.json engine/scripts/vfx-raw-golden.json --manifest /tmp/vfx-raw-init-manifest.json
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json /tmp/vfx-candidate.json --out /tmp/vfx-change-manifest.json
node engine/scripts/vfx-regression.mjs --promote /tmp/vfx-candidate.json engine/scripts/vfx-golden.json --manifest /tmp/vfx-change-manifest.json
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest /tmp/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --diff engine/scripts/vfx-raw-golden.json engine/scripts/vfx-raw-golden.json --out /tmp/vfx-raw-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --promote engine/scripts/vfx-raw-golden.json engine/scripts/vfx-raw-golden.json --manifest /tmp/vfx-raw-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest /tmp/vfx-raw-manifest.json
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
node engine/scripts/vfx-file-guard.mjs --snapshot /tmp/pf-source-snapshot.json
node engine/scripts/vfx-file-guard.mjs --check /tmp/pf-source-snapshot.json --allow engine/scripts/vfx-regression.mjs,engine/scripts/vfx-contract.mjs
node engine/scripts/vfx-ui-contract.mjs
node engine/scripts/vfx-respawn-contract.mjs
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline=/tmp/pf-pre-ws3.wasm --candidate=engine/pkg/pixel_foundry.wasm --golden=engine/scripts/vfx-golden.json --rounds=5 --frames=20 --warmup=3 --budget-ratio=1.10 --p95-budget-ratio=1.25 --max-memory-growth=0 --out=/tmp/pf-gallery-bench.json
node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json
node engine/scripts/bench.mjs --suite=creature --frames=300 --rounds=5 --json
node engine/scripts/preflight.mjs --all --times=3  # 递归库依赖 + 全 .pxs 逐场景 0/1000/2000ms preflight
# 浏览器：npm run demo → /demo/index.html（单个 69 卡片画廊；懒加载最多 24 个活动场景）
```

历史引擎 / VFX 集成快照（2026-12-23，DSL-only 演示迁移前的编排器门禁记录；保留为性能/回归基准，不代表当前画廊验收）：

| 项目 | 最终结果 |
|---|---|
| MoonBit WASM check | **exit 0**；`moon: no work to do` |
| MoonBit WASM 白盒套件 | **270 / 270 passed，0 failed** |
| WASM | **2,229,202 bytes**；SHA-256 `ea8e7f80384fe387390f63e44fed8934d18124a33e6052f30d5afb490fdea957` |
| raw ABI | **429 functions / 1 memory export / 351 `.mbti` signatures / 420 documented-JS names**；零 import |
| `.pxs` preflight | 历史记录：**18 文件 / 21 场景 / 2 资产库**全部通过；当前语料为 **25 文件 / 70 场景 / 2 资产库** |
| `.pxs` 画廊清单验收 | **69 张唯一卡片 / 235 次冻结黄金比较** |
| 主 VFX 回归 | 244 effects / 21 categories / 2054 frames；policy `vfx-raw-frame-v2@2`；baseline `e4620f937dc1bd90d439b6d1fa70a0a473347758bacddb3a7352d37bb4c3ad7b`；manifest `2c44d3f41924ecb89a3b25ac813e6ec3b039e23bd78eff3a6cba225e2ee50968` |
| raw VFX 不变量 | baseline `6c640962ff7c96c3cdb378410cd6ad0776c6a593c76664fd7bf2cee61301624c`；manifest `42865b8c01eceb3d5b1a3f06cb389829fa5a6b0cb013add27e932c00136bb99a` |
| VFX acceptance | 244 effects / 21 categories / 732 events；**5789.1ms** |
| 画廊 A/B | 同进程 AB/BA 交错 **5 轮**；4 / 4 工作负载像素相等；内存增长 **0 bytes** |
| Holy A/B（辅助） | effect 145；1× / 2× 均通过；每负载 30 帧 + 5 warmup；`failures=[]`；内存增长 **0 bytes** |
| 全类别比较（辅助） | **total=42、improve=41、regress=0**；`before2=82.682345ms → after2=63.755557ms`，ratio **0.771090**（约降低 22.89%） |
| 浏览器 VFX smoke | 可见 GUI、1×/2× 尺寸、类别/分页/搜索、Snake 选中、seed 23→24、lazy display，以及 1× 连续三帧与 2× 同参数样本的 gallery/lab 浏览器—Node 像素一致通过；可见错误标志正常，**`approved=true`**。console/log/exception 读取能力不可用，未收集控制台错误 |

上表数值来自迁移前提供的编排器门禁、画廊/Holy A/B、全类别比较与浏览器记录，保留为历史基准。该摘要未单列 JS-only Holy loader、UI/Respawn 契约的独立执行结果，因此不计入本次已通过项；下文 `bench.mjs` 与既有全量浏览器验收数字也保留为历史基准记录。

`engine/wasm-pkg/raw.d.ts` 的 `<raw-abi:start>` / `<raw-abi:end>` 标记区由 `engine/scripts/check-raw-abi.mjs` 生成，不手工编辑。正常 `engine/build.sh` 在复制 WASM 后会自动运行 `check-raw-abi.mjs --write`，同步更新 raw 声明与 SHA sidecar，使公共包与内部包保持一致；手工 `--write` 仅用于异常恢复，最后仍需无参数复跑检查。公共 `engine/pkg/index.d.ts` 只包含 loader、version 与 `pf.dsl` 类型，不包含 raw ABI。

VFX coverage policy v2 固定 244 效果、2054 帧、seed 17、1×/2×，并把 effect 122 的 1100/1200ms 纳入 focus 采样。policy 只描述采样与通道，不包含授权集合；授权由 change manifest 的逐帧 `(effect, scale, canonicalTick, seed, channels)` 键完成，`timeMs` 仅是由 canonical tick 派生的 alias。候选、manifest 与晋升分别执行，首次 baseline 使用 `--init` + 目标不存在的原子 no-replace `--promote`；candidate 必须带 `--baseline` provenance，manifest 记录 pre-change oracle/WASM 与 companion WASM SHA，缺失即失败。manifest 必须包含 companion 主黄金/raw baseline、policy 与 `performanceBaselineSha256`，check 只读并逐项校验。candidate/check 一次读取 WASM 字节，同一 ArrayBuffer 同时用于 SHA 与实例化。v1 新增通道豁免仅限 legacy 首次出现，v2→v2 的 fieldDisplay/palette 变化计 pixel。构建产物仅由编排器串行 owner 写入，`build.sh` 用 flock 与 SHA sidecar 机械防并行。VFX 性能路径已落地：画廊字段签名复用、selected-last 绘制与 raw `pf_vfx_render_lab_cached`；缓存只复用规范 effect field，检查器始终按精确 `timeMs` 重绘。`generation` 不是独立 CLI 开关：`engine/scripts/vfx-contract.mjs` 探测 raw 能力并写入 `captureCapabilities`；当前 v2 捕获要求 2054 个成功帧的 generation 连续为 `1..2054`，校验终点为 `2055`，失败渲染不推进，序列中断即使 candidate/check 失败。`fieldDisplay`、`coverage`、`palette`、`materials`、`generation` 都是 policy 的冻结通道。最终集成必须运行完整 MoonBit/ABI/smoke/acceptance/art:accept/JS-only Holy/UI/Respawn/raw/regression/gallery-bench 合同。

测试覆盖（完整套件）：颜色/裁剪/图元/洪水填充/抖动、精灵/翻转/切图、动画 loop/once/pingpong/step、切片层序/抬升/旋转、四视图 carving、外描边/blit/倾斜、slice-bloom、位图字体、27 向量法线 LUT、光照/自发光、层级 rig、混合模式、调色板、图案笔刷、快照 RLE、HandlePool 边界、句柄 SDK、时间轴事件/回调/多轨/倍速、混合交叉淡化、`slice_shapes` 生成器、`Stage` billboard/y-sort/阴影/轨道相机投影、`PhysicsWorld` 重力/回弹/碰撞/确定性、DSL 表达式/解析/编译诊断、typed params/default/range/enum/bool/原子批量更新、闭集 generator 字段与全屏 dispatch、2D/2.5D/3D 场景、physics/rig、天气、多色渐变、particle/effect、多场景资产复用、跨文件 library/import、嵌套库 flatten、命名材质复用、多错误聚合、形状/背景/粒子/表达式/重复声明安全校验、解析曲线/Bézier/B-spline/Fourier/Koch/Mandelbrot/L-system/value noise/fBm、覆盖率 AA、自适应 Bézier、Perlin/Simplex、FieldKit 多项式高度场/解析梯度/地形/纹理、Dual2/WarpGraph Jacobian 与退化回退、CurveCore 弧长/重采样/offset/dash/L∞ Fréchet/简化、SDF 烘焙/符号/双线性采样/绘制/atlas、SlicePBR 材质参数/无光/方向光/自发光/旧材质兼容、Slice Transmittance 基向量/atlas/Beer-Lambert/premultiplied 合成/面积光/Stage 路径、FFT/DFT 一致性与 inverse round trip、Fourier 周期重采样/低通/morph/闭合/Nyquist/epicycle、Vec3/Rodrigues、GrammarTurtle 确定性/derivation 生长/branch 恢复/3D pitch/叶片/segment cap/像素渲染、Grid Laplacian 线性场/peak/边界回退/固定平滑/isolated/hole 清理/slice 占用/曲率描边、Projective Geometry 平面/join-meet/Plücker/frustum、Fractal Flames 固定 seed/样本/log-density/尺寸上限、IBL glint opt-in、SDF soft-shadow atlas/blur/opt-in、Stage ry/z 深度与 zoom 像素抬升一致、rig wy/wz 主次排序、光照归一化与阴影偏移、实体 outline_color 与包围盒+1 描边合成、flood_fill no-op 防护、半透明图元单次混合、SDF atlas 边界夹取、描边区域扫描忽略残留 scratch 与 2D/3D 序列确定性、Pixel HQ YUV 相似度/孤立像素与 1px 线保持/对角子像素角切/3x-4x/alpha/确定性、DSL 表达式 AST 深度/切片与 carve 分配预算/雨滴可见行边界/重复 physics-effect 诊断/天气 count=0、JS 固定 scratch 超限 RangeError、Int64 checked 面积/体积与像素预算、carve 超预算早退、常驻 DSL 预算与销毁归还、成功/失败解析缓存、长 unary 迭代解析、Int64 背景/天气可见矩形裁剪、超长线与超大厚度扫描线回退、巨大填充椭圆、Surface 引用身份别名保护、OKLab 感知量化、ColorRamp、4/8bpp IndexedSurface、Bayer/Floyd–Steinberg、off-palette lint、DSL indexed profile/palette 作用域/ramp、typed art stage/实体/palette 身份、程序化 Indexed Art 关键帧、12fps 行走/围巾/沙尘/飞鸟/雾与日光动画、乱序 seek、静态缓存与黄金保持、Creature Foundry 的多项式 smin、最短转角、OKLab 色阶 ramp、旋转父坐标系下的关节偏移、FK 角度累加、谐波角度/增益键与眨眼、yaw 投影端面椭圆与深度换位、round cone / 锥形 / 圆角盒 / 指向观察者的距离、帧确定性与调色板精确、风格开关、整库逐材质色阶预算（`tones` 严格成立）、兜帽开口随视角开合、四分之一转收窄与整圈还原、splay 肢体正背面左右展开、近远双眼 / 高光可见性、眨眼线、压扁端面椭圆、16 向转身一像素边距、羽层 / 鳍射线 / 鞘翅中缝可见性、人物面部 / 兜帽开合、固定 tick 动作时钟 / 命中冻结 / 目标弹簧反应 / 颜色与光缓冲 / 锚点 / 四种身体状态、30 fps 纯函数特效 / 命名事件对齐 / 结束帧为空 / 调色板精确、植物叶脉 / 十基座生物库、VFX Foundry 244 条目 / 21 类别 / 732 事件 / 循环接缝 / 一次性空结束帧、卡片文字宽度、展厅数值格式化与坏索引拒绝、Impact frame / 转场 ink / 12 个 critter 作者色板精确、源画布留白与实心像素块、230 个效果的 320×240 2× 目标场与原生回退、VFX 语义回归、精确 timeMs cached lab 与 generation 失效、独立 Respawn target-space/尾部/raw composite 契约与 2× 原生帧路径。JS-only Holy loader 由 `engine/scripts/vfx-js-gate.sh` 的 `moon -C engine test --target js` 单独执行，不计入 WASM 测试目标。

**Creature Foundry 管线**（`creature_*.mbt`，纯编码、确定性、CPU 软件渲染）：

- **规格**：生物是矢状面（x 向前、y 向上、原生像素单位）内的一棵骨骼树。每根骨骼是从关节到下一关节的锥形胶囊，`flat(depth)` 给出朝向观察者的半厚 `d`（沿骨骼按半径锥度同比收缩，截面比例恒定），`lifted(z)` 把骨骼移向观察者，`splayed(z)` 让骨骼沿自身长度向观察者倾斜（子关节继承倾斜终点），`blend_with(k)` 与父骨骼做多项式 smin 关节，`boxy(b)` 向圆角盒过渡，`cut_by(bone)` 用更早的骨骼挖出一个开口。材质图案除 `PATCHES` 外还包含 `RAYS`（鳍射线）、`FEATHERS`（交错羽层）与 `SEAM`（鞘翅中缝）。
- **姿态**：角度沿树累加，父骨骼的旋转携带子关节；谐波键 `A·sin(2π(rate·phase + offset))` 驱动角度与半径增益两个通道，眨眼把 `EYE` 骨骼的增益压到 0.28，所以近远两只眼同步眨。
- **投影**：绕竖直轴 yaw φ，转轴取静止姿态的轮廓中心，整圈转身不会甩出包围盒。端部形状是截面半轴 `(r, d)` 的椭球；骨骼轴在矢状面内的单位比例为 `m`、深度方向为 `n`（平面骨骼 `m=1,n=0`，splay 骨骼 `m=L/√(L²+z²), n=z/√(L²+z²)`）。把截面两个正交基向量与投影轴一起旋转，`across²` 是截面在屏幕横向上投影长度的平方，`cap² = r²·den + face²`，其中 `den` 是投影轴长度的平方，`face²` 是截面在屏幕纵向上投影长度的平方（盒体端面）。`den → 0` 即骨骼指向观察者时，轮廓是前后两个端面椭圆的并集：深度成为屏幕宽度、面内半径保持屏幕高度，锦鲤正面因此是薄片而不是消失，也不会再被旧圆形回退压矮；平面骨骼退化为旧闭式，圆胶囊侧视与改动前逐像素一致。深度鼓凸仍是同一椭球沿视方向的支撑 `sqrt(r²sin²φ + d²cos²φ)`，圆胶囊转任意角度不变。
- **光栅**：骨骼先按扫描行分桶（保持索引序；被 blends 子骨骼读取的父骨骼作为 support 项进入所在行），每个（像素, 骨骼）只访问可能覆盖该行的骨骼。椭圆扫掠通过一次横轴缩放 `sq = cap/across` 变成 Quilez 精确 2D round cone，距离乘 `1/sqrt(sq)` 校正，零等值面精确；逐骨骼包围盒取端面椭圆的精确投影外接并加 `blend + 2.5px`（描边、AA 与 SDF 环）。`zsurf = za + t(zb − za) + bulge·sqrt(1 − u²)` 做深度仲裁，最近表面赢得像素，并集最小距离供轮廓外环使用。热路径不返回元组（MoonBit 元组是堆分配），距离与轴向参数是两个独立的标量查询；这一项加上行分桶把原生帧光栅化提速约一个数量级。
- **剪切**：开口朝向它的切割体，`open = clamp01(1 + facing)`，`facing` 取前向偏移 `dx·sinφ/|dx|`（切割体在关节前方）或抬升 `dz·cosφ/|dz|`（侧向特征）；视角绕到骨骼背后时切割体半径收缩到 0，兜帽从背面看是合拢的，过渡是渐变而非跳变。
- **着色**：材质图案是骨骼空间坐标 `(t, s, q, drop)` 的纯函数，任意姿态下都贴在骨骼上。`PATCHES` 是方格点阵上的整圆斑块：圆心由整数哈希决定是否存在，跨过关节的斑块直接丢弃，相邻体节不会出现接缝；坐标使用未压缩的骨骼长度，转身不会把斑块压扁。漫反射 `((n·l) + 0.22)/1.22` 取平方以让正面保持在核心色阶，布料褶皱、高光、边缘光与接触阴影（相邻像素被更近骨骼覆盖时 ×0.74）叠加后进入后处理。`EYE` 骨骼投影时把中心吸附到原生像素网格，半径 0.8 稳定成为 2×2 暗珠；珠体亮度夹到 0.3，左上高光固定为最亮 stop 且不参与接触阴影 / 描边，眨眼时珠体缩成一线并去掉高光，中心改吸附到像素中心而不是网格角，保证眼线落在一行像素上；眨眼期间深度鼓凸保留睁眼时的表面深度，避免眼线埋入头部。
- **后处理**：亮度量化到 `stop = tone·4/(tones − 1)` 的色阶网格，描边、边缘光与 AA 环全部落在同一网格上，所以 `tones` 是严格的逐材质色数上限；透明度为 0 或 255 的 AA 环像素保持为空，避免不透明 AA 破坏 kind 契约。色阶 ramp 在 OKLab 中生成：阴影转向紫色调并增加彩度，亮部转向日光并降低彩度。输出 `index = material·5 + stop`，不透明像素恒等于调色板项。
- **特写动作与 VFX**：动作注册表与循环 clip 分离，使用 12 fps 整数 tick、稀疏角度 / 增益键、根运动键和 `line / in / out / snap` 到达曲线。接触帧属于冻结；冻结期间 `pose_tick` 与 `fx_tick` 停在接触 tick，而衰减震动继续。草靶是真实骨骼生物，使用独立字段池；同一冻结时钟驱动其弹簧角、推力、闪光、颤振与碎草，因此目标不会覆盖攻击者帧。粒子从 `(seed, index)` 哈希出生，按出生 tick 解析计算位置，不依赖可变模拟状态，因此任意 seek 与不同绘制 cadence 一致。尘土 / 火花 / 碎屑 / 水花共享身体锚点，颜色层只写现有材质 ramp，`emission` 独立按 `(1 − d²/r²)²` 衰减，命中闪光在色阶量化前 masked 加入身体亮度。`BURN / FROST / POISON / SHOCK` 四种状态直接在 `owner >= 0` 的身体像素上绘制，并追加到动作调色板末端，保持 `material * 5 + stop` 索引契约。
- **纯函数特效**：独立 30 fps 时钟与 160×120 字段池；HIT SPARK / SWORD SLASH / SHIELD BLOCK / FROST NOVA / LIGHTNING STRIKE / FIRE PILLAR 共 24 个命名事件。每帧只由 `(effect, floor(time_ms·30/1000), seed)` 决定，不推进粒子状态；弧形剑闪使用结束角而非弧长，冰霜使用连续 spread 与释放闪光，闪电 leader 在 reveal=0 时仍保留可见起始段。颜色严格索引到 6 条 5 阶 effect ramp，emission 独立累积；`duration_ms` 结束帧为空。展厅卡片同时显示索引色、emission 与事件时间线，验收工具按“事件阈值之后的第一个 30 fps 帧”导出接触表，避免墙钟事件与量化帧错位。
- **生物基座迁移**：Pixelfx 的 12 类专用生物与植物体系被拆成可复用的解剖 / 表演技术，而不是导入素材。首批新增幼苗（`CREATURE_LEAF` 叶脉、分枝 / 根 / 卷须 / 花芽）、溪蟒（11 段行进波脊柱、背鳍射线、舌）、沼泽跳兽（喉囊 gain、折叠后肢、蹼趾）、幕蛾（前后翅 / 翅脉 / 眼斑、爆发—滑翔）与角守卫（重甲层叠、角 / 獠牙、三段手臂、装甲尾）。五者各有两个循环 clip 与一个固定 tick 动作；植物无眼，动物仍受双眼 / 高光 / 16 向边距与调色板精确测试约束。
- **VFX Foundry**：参考项目的 244 个效果条目被编译成 21 类原始 MoonBit recipe。注册表保留稳定 id、名称、类别、variant、duration、fps、loop 与源尺寸；运行时使用 160×120 / 30 fps 规范 tick，循环取模、一次性在 duration 处停止。每条 recipe 只写 6 条 5 阶 palette-local ramp，emission 独立累积；共享绘制工具提供硬像素、线、环、光晕、射线、晶体、闪电、多边形、椭圆与 3×5 字体。第二轮 fidelity 重做移除通用类别占位，改为 53 个专用源配方文件，并修正降序范围、天气视口原点裁剪、信号弹地面锚点与拾取物 Y 映射。第三轮清晰度修复新增独立 `display` RGBA 缓冲，在主视图中合成 additive light；覆盖透明度改用 4×4 ordered Bayer，VFX 与 critter 不再套用 3D 生物的 OKLab 偏色 ramp，并修复蝙蝠 / 鸟 / 蝴蝶 / 眼球的 2× 动画时钟。第四轮造型审计修正青蛙 / 幽灵在描边时读取并修改同一 occupancy 缓冲导致的级联黑块，补齐鸟的橙色胸腹、放大青蛙本体、收紧眼球、重排鱼群、放大水母 / 幽灵光晕、缩小并居中溪蟒；emission 按对象分离，critter 25–75%、非生物特效 120%。第五轮网格修复增加独立 `coverage` 显示缓冲：索引 QA 仍保留 ordered Bayer，主视图使用连续覆盖；天空改为显示端连续插值，2× 放大后不再出现规则网点。12 个 critter 按参考原始解剖、场景层与动画移植，使用独立缓存配色、5 级 ordered 星空 / 地面背景与量化透明；244 个 hero 帧签名全部唯一。画廊每次绘制 15 个过滤后的 id，以原生 1× 帧缩放显示；检查器 colour/emission 也为 1×。水母、史莱姆、溪蟒与 Wisp 使用原生坐标绘制，避免几何预缩放产生不规则网格；JS 不绘制帧。第八轮将 Impact frame、转场与全部 critter 恢复为作者色板，并让 230/244 个效果在 2× 模式下直接渲染 320×240 目标场：状态 / 自然 / 生成按参考 6:5 画布留白和源像素单元实心填充，动作 / 近战 / 命中 / 投射物与火焰 / 爆炸重采样源坐标，科幻 / UI / 拾取 / 转场缩放画布并在目标分辨率填充；仅 critter、Impact frame 与 Cartoon Pow 保留 1× 回退。第十一轮加入 `pf_vfx_render_lab_cached` 与画廊字段签名复用：画廊签名包含 clarity、selected、seed、ids、cycle tick 与 ended；selected 单元格最后绘制。WASM 单条目缓存按 scratch generation、effect、seed、cycle tick、ended 与规范尺寸失效，命中后仍以精确 `timeMs` 重绘检查器卡片，因此不会复用旧光标或旧事件标签。
- **VFX 帧级接口与回归**：内部 raw ABI 固定输出规范 160×120，并支持 1×/2× 原生帧请求；2× 只对目标感知配方重渲染 320×240，原生像素回退仍为 160×120。当前演示通过 `.pxs` 的 `generator vfx_gallery { category page selected seed clarity }` 与 `generator vfx_inspector { effect seed }` 全屏集成，`clarity` 只影响 VFX 画廊布局与 VFX 显示模式。内部当前帧可读取 `indices / pixels / light / displayPixels / coverage / debug`；raw `fieldDisplay` 返回合成前 display，`generation` 记录成功 scratch store 的单调代际，失败渲染不推进，同尺寸成功 store 会原位更新既有视图。raw `pf_vfx_render_lab_cached` 只复用规范 effect field，始终按精确 `timeMs` 重绘卡片。回归脚本哈希 index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation，冻结 244 效果、21 类别、2054 帧。coverage policy 与授权分离，黄金 `timeMs` 只是 canonical tick 的 alias；manifest 保存逐帧 before/after 和全部 SHA。`vfx_contract_wbtest.mbt` 覆盖 A→B→A、同尺寸复用、1×/2× 交错、clarity/selected/ids/time 切换、失败渲染与 live-view；`vfx_regression_wbtest.mbt` 只保留 JS backend Holy loader。公共 `pf.dsl` 不暴露这些 VFX facade。

既有性能验收记录（`bench.mjs`，非本次最终门禁摘要）：一次 500 帧测量约 **9.0–37.4 ms/frame（26.8–110.8 FPS）**，随机器负载波动；`--suite=performance --frames=200 --rounds=5` 的 10 个微基准覆盖长轮廓 Fourier、完全离屏透射、scale=4 stack、HQ 2x/3x/4x 与静态/动态 rig outlined/plain，并输出 median/p95。主要优化来自：栈光栅化循环外提/裁剪/直接写帧缓冲、相机基向量每帧复用、描边只在实体投影包围盒 +1 内清空/扫描/描边/合成（不整屏 clear/扫描/blit）、blit 直接写目标裁剪区、多边形扫描线存储复用、洪水填充动态栈、法线 27 向量 LUT、visual hull 输出栈兼作占用缓冲、透射离屏早退/方向复用/按 voxel 缓存、HQ 三行 YUV 缓存与无角切 cell 直填、stack voxel 着色缓存、Rig pose/画家顺序复用、混合模式 fill/blit 先裁剪后直写、粗线行 span 单次合成、Surface/HQ 分配前句柄池预检。所有优化均通过 30 个原生/展示表面与 12 个单场景 DSL 场景 + 多场景复用/跨文件库/嵌套库场景在 0/1000/2000ms 的像素黄金哈希回归；仅 FieldKit/NoiseCore 有意修正对应的 `field/warp/grid/math` 黄金哈希。Indexed Art raw oracle 另以 `--suite=art --frames=300 --rounds=5` 验收：256×224 静态冷生成 median 8.96ms / p95 18.50ms，animated 冷生成 median 8.42ms / p95 12.78ms，静态/动画热缓存约 0.0002ms；24 个静态 profile/variant 与 animated tick0/tick12 的 index/RGBA 哈希在优化前后完全一致。Creature Foundry 以 `--suite=creature` 验收：循环原生帧 median 0.66ms / p95 0.68ms，3× HD 帧 3.47ms，舞台 + 管线卡片 9.41ms，动作表 + 调色板卡片 15.80ms；固定 tick 动作帧（含目标） median 1.36ms，动作 + 特效卡片 1.94ms（数值随机器负载波动）。Holy pillar 的 `engine/scripts/vfx-holy-bench.mjs` 仅是辅助报告比较器，不是批准的性能门禁。唯一批准门禁是 `engine/scripts/vfx-gallery-bench.mjs`：同一进程 AB/BA 交错 5 轮，nearest-rank median/p95、WASM 内存高水位与 gallery/card/lab/selected-seed 逐帧像素序列，任何像素或预算差异均失败；旧 WASM 必须另行保留。

最终 VFX 性能结果（2026-12-23）：gallery bench 同进程 AB/BA 交错 5 轮，4 个工作负载像素序列全部相等，WASM 内存高水位增长 **0 bytes**。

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

Holy 辅助报告比较的最终统计为 **total=42、improve=41、regress=0**，汇总 `before2=82.682345ms → after2=63.755557ms`，ratio **0.771090**（约降低 22.89%）。Holy A/B 的 1× / 2× 详细结果见上表；Holy 仍只是辅助报告，批准门禁仍是 gallery bench。

当前画廊验收记录：扁平清单包含 **69 张唯一卡片**，`accept:pxs` 执行 **235 次冻结黄金比较**。旧六标签 / 64-canvas 浏览器记录仅保留为迁移前历史，不再作为当前 UI 验收证据；旧导航截图已从 README 移除，待重新采集。

## 6. 演示页面

- **`demo/index.html`**：最小化的单一演示画廊，不是公共 API。扁平清单 `demo/pxs-manifest.js` 生成 **69 张唯一卡片**，按 7 类内容组织；旧六标签 / 六面板与营销式面板介绍已移除。
- **控制器与生命周期**：`demo/pxs-app.js` 读取 `describe`、调用 `setParams/render` 并 blit `imageData`；一个 WASM 实例与一个 rAF 服务整个画廊。懒加载最多同时保留 **24 个活动场景**，离屏或被过滤的卡片会销毁场景 / 库句柄，需要时再加载。
- **过滤与深链接**：分类与搜索状态通过 `replaceState` 写入 `?category=<id>&q=<text>`；卡片标题使用 `#<card-id>`，打开后显示、滚动并加载目标，过滤时清除失效 hash。
- **兼容入口**：`demo/dsl.html` 与 `demo/showcase.html` 跳转统一画廊，不再对应独立面板。

| 内容分类 | 卡片数 |
|---|---:|
| 角色、生物与机械 | 7 |
| 世界、建筑与空间 | 20 |
| 物件与材质研究 | 7 |
| 动画与物理 | 4 |
| 特效与动作 | 5 |
| 像素艺术与风格化 | 15 |
| 工具与技术 | 11 |

卡片来源族与数量：Labs 22、经典 DSL 17、原生 Showcase 8、Indexed Art 9、输出 profile 4、
Creature Foundry 6、VFX Foundry 2、Windsong 1。画廊包含 `indexed_profile.pxs` 的 4 张卡片，并排除重复的
独立 `3d_blackhole.pxs` 卡片；manifest 中的 legacy 字段只用于冻结黄金映射。Windsong 只有一张宽卡片
`windsong`，由**单个 2D scene** 同时承担《风之旅人》式沙海像素美术与马里奥式自动闯关：1600px 世界以
100px/s 线性滚动，所有地形/对象用首尾周期的双副本、状态窗口与整除 16 秒的粒子/剪辑周期实现
16 秒无切场循环；循环内含 2 处断崖、3 只从 Creature Foundry 原始输出裁切内嵌的敌人（BEETLE /
MIREHOPPER / FOX）、4 个可顶符石、1 个风花弹簧、23 个光粒、waypoint 光门与 LIGHT 计，并叠加同一
Creature 效果实验室的 HIT SPARK / LIGHTNING STRIKE / FIRE PILLAR 帧；VEILWING 与 BIRD 伴飞，8fps
双帧剪辑、跑动起伏、落地回弹与围巾快摆增强灵动感。`legacyPanel: 'dsl'` 保持其无冻结黄金身份，
legacy RGBA 色板替代昂贵的索引量化以保留实时帧率。

**Indexed Art** 使用 `art_sand_ruins.pxs` 中的 typed `art` 资产与普通 2D 实体，不再使用
`generator indexed_art`。七个 stage `field/material/palette/ramp/animation/dither/output`
全部必填且闭集；`output=indexed` 产生精确 IndexedSurface。Art 实体仅支持 2D，不能与
`model/sprite/clip/rig` 同用；含 Art 的场景由 Art 提供活动 palette，禁止头部显式
`palette=`。多个 Art 实体必须共享相同 profile tier 与 palette-B bit，ramp/dither/animation
bit 不影响 palette 身份。raw `pf_art_*` 只作为内部回归 / benchmark oracle。

**Creature Foundry** 的 6 张卡片继续由 `generator creature_lab` 驱动，覆盖舞台、管线、动作表、
调色板、动作 / 特效与纯函数特效；控件可调生物、动作、yaw、色阶、身体状态与 seed。

**VFX Foundry** 的 2 张卡片由 `generator vfx_gallery` 与 `generator vfx_inspector` 驱动，
保持选片联动。960×540 画廊在参考 1× 下为 5×3、每页 15 项，放大 2× 为 3×3、每页 9 项；
`clarity` 只改变 VFX 画廊布局与 VFX 显示模式，不改变其它卡片风格。画廊按字段签名跳过重复
绘制，检查器始终按精确 `timeMs` 重绘。

## 7. 边界与后续

- 不做 GPU / WebGPU / WebGL / 三角网格 / 实时路径追踪 PBR / 体积光追；SlicePBR 是可选 CPU 像素着色路径，不替换旧材质。不做其它 3D 引擎的章节或协议复刻。
- 不做交互式编辑器/时间轴 GUI；DSL 是文本源。
- 已在 DSL 中实现：`physics` 块、`rig` 层级绑定声明、`particle` 粒子块、`effect` 屏幕后期块、背景操作 `clouds / water / rain / snow`、`gradient colors=(...)` 多色渐变、多场景源文件资产复用、命名 palette ramp、typed `art` 资产与普通 2D Art 实体、`legacy/indexed/indexed_dither/rgb565` 输出 profile。
- DSL 工程收尾已完成：嵌套库导入、多错误聚合、typed 参数与可选 CLI preflight。原生 Showcase 卡片族由 `showcase_native.pxs` 的 `showcase_studio/gallery/orrery/physics/atmosphere/solar/city` 闭集操作保留冻结原生像素，黑色黑洞场景复用 `blackhole`。`3d_material_matrix.pxs` / `3d_solar.pxs` / `3d_atmosphere.pxs` / `3d_city.pxs` / `3d_rotunda.pxs` 保留为 DSL 画廊示例，不是像素精确原生替代。Labs、Creature 与 VFX 演示通过闭集 generator 全屏集成；Indexed Art 已改为 typed `art` 资产与普通 2D entity dispatch，类型化 `creature/vfx` 资产声明仍为后续计划。

## 8. 数学与图形学深化路线对照

| 方向 | 当前状态 | 下一步 |
|---|---|---|
| 直线 / 圆 / 椭圆坐标方程 | ✅ Bresenham、中点圆/椭圆、方程直线 | 增加圆锥曲线统一采样与数值稳健性测试 |
| 抛物线 / 心形线 / 玫瑰线 | ✅ 参数/极坐标采样与光栅化 | 增加隐函数 marching squares 与曲率自适应采样 |
| Bézier / B-spline | ✅ de Casteljau、clamped cubic B-spline（de Boor） | 有理 Bézier、NURBS、曲线求值/细分/弧长参数化 |
| Fourier 轮廓 | ✅ 旧 DFT 参考 + radix-2 FFT、周期重采样、低通、morph、epicycle | 频域纹理、自适应频带、交互式系数编辑 |
| 分形 | ✅ Koch、Mandelbrot | Julia、Sierpinski、IFS、分形地形与 LOD |
| L-system | ✅ 确定性展开、turtle 2D、3D 朝向帧、枝宽/叶片/tropism、derivation-step 生长 | 随机 L-system、风力场、曲面度量 |
| 程序化纹理 / 云 / 地形 | ✅ value noise、fBm、Perlin/Simplex、FieldKit 多项式高度场、WarpGraph/domain warping、marble/wood/stone | Worley、侵蚀与 biogeography |
| 3D 建模 / 光照 / 渲染 | ✅ 切片栈、法线、Blinn 材质、软影、画家排序、opt-in metallic-roughness/coat PBR、光侧透射 atlas、3D grammar 几何、SDF 软阴影、IBL glints、几何代数工具 | 切线空间与更高级材质表示 |
| 像素 / 矢量 / 滤镜 / 抗锯齿 | ✅ 软件像素管线、矢量曲线、基础后期、coverage AA、SDF Atlas、Pixel HQ2x/3x/4x 边缘放大 | 距离场字体、可编程滤镜、超采样 |

原则：所有数学层保持**确定性、可测试、无 GPU 依赖**；高级效果必须建立在可读的纯函数与明确的离散化规则之上。

arXiv 深度调研与论文映射见 [`docs/RESEARCH-DIRECTIONS.md`](docs/RESEARCH-DIRECTIONS.md)。Sprint 1、FieldKit、WarpGraph、CurveCore、SDF Atlas、SlicePBR、Slice Transmittance、FFT/Fourier Contour、3D GrammarTurtle、Grid Laplacian 与 P2 增强已落地：覆盖率 AA、设备空间自适应 Bézier、Perlin/Simplex NoiseCore、D2M1N3 多项式高度场、解析地形法线、marble/wood/stone、forward-mode AD、静态 warp 图、弧长/重采样/offset/dash、L∞ Fréchet 简化、SDF 烘焙/采样/atlas、GGX/Smith/Fresnel 与 dielectric coat、光侧 depth atlas、Beer-Lambert、4/8 方向 visibility 采样软阴影与 premultiplied 合成、radix-2 FFT、周期轮廓滤波/morph/epicycle、Vec3/Rodrigues 与确定性 3D grammar turtle、cotangent/grid Laplacian 与几何清理、齐次/Plücker join-meet 与 light frustum、固定样本 Fractal Flames、Pixel HQ 边缘感知放大、确定性 IBL glints 与低分辨率 SDF 软阴影。DSL 嵌套库导入、多错误诊断与可选 CLI preflight 也已完成。神经阴影与完整体积渲染仅保留研究参考。

第三方像素艺术表演 / VFX 参考与 MIT attribution 见 `docs/THIRD-PARTY-NOTICES.md`。
