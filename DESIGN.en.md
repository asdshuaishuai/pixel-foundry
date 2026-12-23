[中文](DESIGN.md) | English

# Pixel Foundry — Pixel Modeling / Scene / Animation Engine + `.pxs` DSL

> Goal: a **full-stack engine for pixel creation**. The engine and native samples are written in MoonBit and compiled into a **single self-contained `pixel_foundry.wasm`**; `.pxs` scenes are provided as text source files and parsed, compiled, and rendered within the same wasm, supporting declarative modeling for classic 2D / 2.5D / 3D scenes and lowering the barrier to pixel modeling, scene construction, and time-based animation.

> The repository is divided into two subprojects, `engine/` and `demo/`: the MoonBit modules listed below are located under `engine/`, the browser demo is located under `demo/`, and the root `package.json` provides unified orchestration commands.

## 1. Positioning and Principles

- **Pixel modeling**: the sprite-stacking skill is one of the core implementation techniques—four views → visual hull → horizontal slices → layered rendering. It also supports layer sprite slicing, built-in slice shapes (sphere/torus/cylinder/box/cone), ASCII sprites, normal and emissive maps, pixel materials, and whole-stack outlines.
- **Space is more than 2D**: 2D (parallax/tiles/sprite animation), 2.5D (isometric/top-down y-sort + billboard + slice-extruded objects), and 3D (z-axis slice-stack world + orthographic orbit camera + material lighting/shadows/layers/physics) are all first-class scene modes.
- **Dedicated `.pxs` DSL**: readable block syntax declares palette / sprite / model / material / clip / scene / backdrop / layer / entity / track. Parsing, validation, compilation, expression evaluation, and rendering all happen inside MoonBit → wasm; JS neither parses the DSL nor draws graphics.
- **Single wasm artifact**: `./build.sh` produces only one compiled artifact, `engine/pkg/pixel_foundry.wasm` (zero imports, exporting `memory` and rendering/DSL functions), plus its SHA sidecar. It does not produce a separate JS script, asset pack, or runtime parser. The browser page is an extremely thin loading and `putImageData` display shell, except for an error placeholder when loading fails.
- **Software framebuffer**: the sole source of truth is the `0xAABBGGRR` RGBA pixel array in `Surface` (little-endian memory bytes are `[R,G,B,A]`). All primitives, sprites, slices, backgrounds, and effects are rendered with software nearest-neighbor rasterization.
- **Determinism**: explicit time `t` (seconds) / `tick` (60Hz integer); stateless `frame_at`, closed-form expressions, and fixed-step `PhysicsWorld`. Rendering the same time repeatedly produces identical results.
- **Zero third-party dependencies**: the MoonBit core uses only standard-library math, and the backend has zero imports.

## 2. Engine Layers and Module Structure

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
indexed_art*.mbt      16/32/64 色程序化沙丘遗迹关键帧
demo_indexed_art.mbt 静态 Indexed Art scratch 与缓存
ffi_art.mbt          Indexed Art ABI 导出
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
dsl_parser*.mbt     .pxs 语法（assets / scene / entities）
dsl_expr.mbt        表达式解析与确定性求值
dsl_color.mbt       hex 解析与颜色查找 helper
dsl_compile*.mbt   .pxs 校验/编译（common/types/palette/indexed/assets/models/rig-clip/scene）
dsl_library.mbt     library <name> 资产库编译与 import 校验
dsl_validate.mbt    重复声明、实体名与 authoring 安全校验
dsl_runtime*.mbt   2D / 2.5D / 3D、背景/天气/实体/物理/粒子/后期
sdk_pool.mbt        通用 1-based HandlePool
allocation_guard.mbt  Int64 checked 面积/体积与像素分配预算
sdk_surface/sprite/stack.mbt  句柄式 SDK
sdk_dsl*.mbt        .pxs WASM 句柄、scratch、错误缓冲、常驻预算、解析缓存与 indexed 查询
ffi*.mbt           渲染入口、demo/showcase 表面、canvas ABI
demo_*.mbt         自动演示工作台（按面板拆分）
showcase_*.mbt     原生 3D 能力样例（按场景/模型/背景拆分）
render_common.mbt  网格、多色垂直渐变、包围盒与区域描边合成 helper
```

## 3. Three Scene Spaces

| Space | Engine Path | Capabilities |
|---|---|---|
| **2D** | `dsl_runtime` 2D entities + ordered backdrop ops/layers | Screen-coordinate sprite/clip frame animation, parallax `layer`, pattern/tile, gradients/stars/glows/polygons/text/event text, outer outlines, `flip_x` |
| **2.5D** | `Stage` + fixed/isometric `OrbitCamera` + billboard entities | y-sort painter's ordering, billboard sprites (clip animation) mixed with slice-extruded models, projected soft shadows, parallax layers, `sort_bias` ground layering |
| **3D** | `Stage` + `OrbitCamera` orbit camera + `SliceStack` | z-axis horizontal slice world, normals/emissive/`StackMaterial` (specular/rim/bands), per-slice tilt/sway, turntable, projected soft shadows, whole-stack outer outlines, slice/four-view/shape modeling, physics and timeline |

## 4. `.pxs` DSL Summary

See [`docs/DSL.en.md`](docs/DSL.en.md) for the complete syntax, fields, and error semantics. Core declarations:

- `palette <name> { key #rrggbb ... }`
- `sprite <name> palette=<palette> { "row" ... }`
- `material <name> { specular= shine= rim= bands= }`
- `model <name> { slices ... | carve ... | sphere/torus/cylinder/box/cone ... ; normals; emissive ...; material ... }`
- `clip <name> { frames ... durations ... loop loop|once|pingpong }`
- `rig <name> { part <part> model= parent= offset=(x,y,z) pivot=(x,y) yaw=<expr> ... }` (hierarchical pixel binding)
- `scene <name> WxH space=2d|2.5d|3d { camera … light … backdrop … layer … entity … track … physics … }`
- Background operations: `gradient` (multi-color `colors=(...)`) / `stars / glow / ellipse / rect / line / polygon / text / event_text / pattern / clouds / water / rain / snow`
- Scene effects: `particle { ... }`, a closed-form particle emitter (lifecycle/velocity/spread/gravity/halo/front-and-back layers); `effect { vignette= scanlines= tint= tint_alpha= }`, screen-space post-processing
- Asset reuse: one `.pxs` file can declare multiple `scene` blocks sharing palette/sprite/material/model/rig/clip resources; wasm provides `pf_dsl_scene_count` and `pf_dsl_load_at` (`pf_dsl_load` still loads scene 0)
- Cross-file and nested asset libraries: a `library <name>` file compiles into a library handle; scenes select a library with `import <name>`. Dependencies are flattened in load order, and cyclic/forward references are excluded by construction order; named materials can be reused across libraries. wasm provides `pf_dsl_library_load` / `pf_dsl_library_load_with_libraries` / `pf_dsl_load_with_library(s)`.
- Expressions: `t`, `tick`, `pi`, `+ - * /`, `sin cos tan abs floor sqrt min max clamp pow`
- Physics: `physics { gravity= bounds=(...) ball entity= radius= restitution= velocity=(...) }` drives a fixed-step 60Hz `PhysicsWorld` (2.5D/3D entities)

Compilation and runtime execution all happen inside wasm: `pf_dsl_scene_count(len)`, `pf_dsl_load(len,w,h) -> handle` (scene 0), `pf_dsl_load_at(len, scene_index, w, h) -> handle`, `pf_dsl_render(handle, time_ms)`, `pf_dsl_pixels/size/height`, `pf_dsl_destroy`, `pf_dsl_error_ptr/len`; input scratch buffer `pf_dsl_buffer()` (64 KiB).

## 5. Validation

```bash
moon -C engine check --target wasm       # exit 0
moon -C engine test --target wasm        # 完整 MoonBit 套件
./build.sh                     # 唯一构建 owner：WASM + SHA sidecar，flock 串行
node engine/scripts/check-raw-abi.mjs --write  # 本次新增 ABI：生成 raw 标记区
node engine/scripts/check-raw-abi.mjs # 实际 WASM 导出 / .mbti / JS 名称；raw 标记区由脚本生成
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
# 浏览器：npm run demo → /demo/index.html（Labs / DSL / 原生 3D / Indexed Art / Creature Foundry / VFX Foundry 六标签，共 64 个 canvas）
```

Final integration snapshot (2026-12-23, recorded by the orchestrator's final gate):

| Item | Final Result |
|---|---|
| MoonBit WASM check | **exit 0**; `moon: no work to do` |
| MoonBit WASM white-box suite | **270 / 270 passed, 0 failed** |
| WASM | **2,229,202 bytes**; SHA-256 `ea8e7f80384fe387390f63e44fed8934d18124a33e6052f30d5afb490fdea957` |
| raw ABI | **429 functions / 1 memory export / 351 `.mbti` signatures / 420 documented-JS names**; zero imports |
| `.pxs` preflight | **18 files / 21 scenes / 2 asset libraries**, all passed |
| Main VFX regression | 244 effects / 21 categories / 2054 frames; policy `vfx-raw-frame-v2@2`; baseline `e4620f937dc1bd90d439b6d1fa70a0a473347758bacddb3a7352d37bb4c3ad7b`; manifest `2c44d3f41924ecb89a3b25ac813e6ec3b039e23bd78eff3a6cba225e2ee50968` |
| raw VFX invariant | baseline `6c640962ff7c96c3cdb378410cd6ad0776c6a593c76664fd7bf2cee61301624c`; manifest `42865b8c01eceb3d5b1a3f06cb389829fa5a6b0cb013add27e932c00136bb99a` |
| VFX acceptance | 244 effects / 21 categories / 732 events; **5789.1ms** |
| Gallery A/B | Same-process AB/BA interleaving for **5 rounds**; pixel-identical results for 4 / 4 workloads; **0 bytes** memory growth |
| Holy A/B (auxiliary) | effect 145; passed at both 1× / 2×; 30 frames + 5 warmup frames per workload; `failures=[]`; **0 bytes** memory growth |
| All-category comparison (auxiliary) | **total=42, improve=41, regress=0**; `before2=82.682345ms → after2=63.755557ms`, ratio **0.771090** (approximately 22.89% lower) |
| Browser VFX smoke | Passed with a visible GUI, 1×/2× dimensions, category/pagination/search, Snake selection, seed 23→24, lazy display, and browser–Node pixel consistency between three consecutive 1× gallery/lab frames and same-parameter 2× samples. The visible error flag was normal, and **`approved=true`**. Console/log/exception reading was unavailable, so console errors were not collected. |

The final values above come from the supplied orchestrator gate, gallery/Holy A/B, all-category comparison, and browser records for this run. This summary does not list separate execution results for the JS-only Holy loader or the UI/Respawn contracts, so they are not counted among the passed items here; the `bench.mjs` and existing full-browser acceptance figures below are retained as historical benchmark records.

The `<raw-abi:start>` / `<raw-abi:end>` marker region in `engine/pkg/index.d.ts` is generated by `engine/scripts/check-raw-abi.mjs` and must not be edited manually. The correct order is: first, the sole owner runs `./build.sh` to produce the actual WASM; next, run `node engine/scripts/check-raw-abi.mjs --write` (the script first validates the actual WASM exports, then writes the declarations); finally, rerun the check without arguments. Generating declarations does not require rebuilding the WASM again.

VFX coverage policy v2 fixes 244 effects, 2054 frames, seed 17, and 1×/2×, and includes effect 122 at 1100/1200ms in focus sampling. The policy describes sampling and channels only; it does not contain the authorization set. Authorization is performed by the change manifest's per-frame `(effect, scale, canonicalTick, seed, channels)` keys, with `timeMs` merely an alias derived from the canonical tick. Candidate, manifest, and promotion are separate operations; the first baseline uses `--init` plus an atomic no-replace `--promote` against a nonexistent target. The candidate must carry `--baseline` provenance, and the manifest records the pre-change oracle/WASM and companion WASM SHAs, failing if either is missing. The manifest must include the companion primary golden/raw baseline, policy, and `performanceBaselineSha256`; check is read-only and validates every item. Candidate/check read the WASM bytes once and use the same ArrayBuffer for both SHA calculation and instantiation. The v1 new-channel exemption applies only to a channel's first legacy appearance; v2→v2 `fieldDisplay`/`palette` changes count as pixel changes. Build artifacts are written only by the serialized orchestrator owner; `build.sh` uses flock and a SHA sidecar to mechanically prevent parallel writes. The VFX performance path is now implemented: gallery field-signature reuse, selected-last drawing, and raw `pf_vfx_render_lab_cached`. The cache reuses only the canonical effect field, while the inspector always redraws at the exact `timeMs`. `generation` is not a standalone CLI switch: `engine/scripts/vfx-contract.mjs` probes raw capabilities and writes `captureCapabilities`. The current v2 capture requires `generation` to run consecutively from `1..2054` across 2054 successful frames, with validation ending at `2055`; failed renders do not advance it, and a sequence break causes candidate/check to fail. `fieldDisplay`, `coverage`, `palette`, `materials`, and `generation` are all frozen policy channels. Final integration must run the full MoonBit/ABI/smoke/acceptance/JS-only Holy/UI/Respawn/raw/regression/gallery-bench contracts.

Test coverage (complete suite): colors/clipping/primitives/flood fill/dithering; sprites/flipping/slicing; animation loop/once/pingpong/step; slice layer ordering/lifting/rotation; four-view carving; outer outlines/blit/tilt; slice-bloom; bitmap fonts; 27-vector normal LUT; lighting/emissive; hierarchical rigs; blend modes; palettes; pattern brushes; snapshot RLE; HandlePool boundaries; handle SDK; timeline events/callbacks/multiple tracks/speed changes; blend crossfades; `slice_shapes` generators; `Stage` billboard/y-sort/shadows/orbit-camera projection; `PhysicsWorld` gravity/bounce/collision/determinism; DSL expressions/parsing/compilation diagnostics; 2D/2.5D/3D scenes; physics/rig; weather; multi-color gradients; particle/effect; multi-scene asset reuse; cross-file library/import; nested-library flattening; named-material reuse; multi-error aggregation; shape/background/particle/expression/duplicate-declaration safety validation; analytic curves/Bézier/B-spline/Fourier/Koch/Mandelbrot/L-system/value noise/fBm; coverage AA; adaptive Bézier; Perlin/Simplex; FieldKit polynomial height fields/analytic gradients/terrain/textures; Dual2/WarpGraph Jacobians and degeneracy fallbacks; CurveCore arc length/resampling/offset/dash/L∞ Fréchet/simplification; SDF baking/signs/bilinear sampling/drawing/atlas; SlicePBR material parameters/unlit/directional light/emissive/legacy-material compatibility; Slice Transmittance basis vectors/atlas/Beer-Lambert/premultiplied compositing/area lights/`Stage` path; FFT/DFT consistency and inverse round trips; Fourier periodic resampling/low-pass/morph/closure/Nyquist/epicycle; Vec3/Rodrigues; GrammarTurtle determinism/derivation growth/branch restoration/3D pitch/leaves/segment caps/pixel rendering; Grid Laplacian linear fields/peaks/boundary fallback/fixed smoothing/isolated-point and hole cleanup/slice occupancy/curvature outlines; Projective Geometry planes/join-meet/Plücker/frustum; Fractal Flames fixed seed/samples/log-density/size limits; opt-in IBL glints; SDF soft-shadow atlas/blur/opt-in; `Stage` ry/z depth and zoom pixel-lifting consistency; primary/secondary rig wy/wz ordering; lighting normalization and shadow offsets; entity `outline_color` and bounding-box +1 outline compositing; `flood_fill` no-op protection; single-blend handling for translucent primitives; SDF atlas boundary clamping; outline-region scans ignoring residual scratch and 2D/3D sequence determinism; Pixel HQ YUV similarity/isolated-pixel and 1px line preservation/diagonal subpixel corner cutting/3x–4x/alpha/determinism; DSL expression AST depth/slice and carve allocation budgets/raindrop visible-row bounds/duplicate physics-effect diagnostics/weather `count=0`; `RangeError` when JS fixed scratch exceeds capacity; Int64-checked area/volume and pixel budgets; early exit when carve exceeds its budget; resident DSL budgets and release on destroy; successful/failed parse caching; long unary iterative parsing; Int64 visible-rectangle clipping for backgrounds/weather; scanline fallback for extremely long lines and very large thicknesses; huge filled ellipses; `Surface` reference-identity alias protection; OKLab perceptual quantization; ColorRamp; 4/8bpp IndexedSurface; Bayer/Floyd–Steinberg; off-palette lint; DSL indexed profile/palette scoping/ramp; procedural Indexed Art keyframes; 12fps walking/scarf/sandstorm/flying-bird/fog/sunlight animations; out-of-order seek; static caching and golden preservation; Creature Foundry polynomial smin/shortest-angle rotation/OKLab tone ramps; joint offsets in rotated parent coordinate systems; FK angle accumulation; harmonic angle/gain keys and blinking; yaw-projected end ellipses and depth swapping; round cone/tapered/rounded-box/viewer-facing distances; frame determinism and exact palettes; style toggles; whole-library per-material tone budgets (`tones` holds strictly); hood openings that open and close with viewing angle; narrowing on quarter turns and restoration over a full turn; splayed limbs spreading left/right on front/back; near/far eye and highlight visibility; blink lines; flattened end ellipses; one-pixel margins for 16-direction turns; feather-layer/fin-ray/elytra-seam visibility; character face/hood opening; fixed-tick action clocks/hit freezing/target spring reactions/color and light buffers/anchors/four body states; 30fps pure-function effects/named-event alignment/empty end frames/exact palettes; plant veins/ten-base creature library; VFX Foundry 244 entries/21 categories/732 events/loop seams/empty one-shot end frames; card text widths; showcase number formatting and rejection of invalid indices; Impact frame/transition ink/exact author palettes for 12 critters; source-canvas padding and solid pixel blocks; 320×240 2× target fields and native fallbacks for 230 effects; VFX semantic regression; exact-`timeMs` cached lab and generation invalidation; standalone Respawn target-space/tail/raw-composite contracts and 2× native-frame paths. The JS-only Holy loader is run separately by `moon -C engine test --target js` in `engine/scripts/vfx-js-gate.sh` and is not counted toward the WASM test target.

**Creature Foundry Pipeline** (`creature_*.mbt`, pure code, deterministic, CPU software rendering):

- **Specification**: a creature is a skeleton tree in the sagittal plane (x forward, y up, native pixel units). Each bone is a tapered capsule from one joint to the next. `flat(depth)` gives the viewer-facing half-thickness `d` (tapering proportionally to the radius along the bone, with a constant cross-section ratio); `lifted(z)` moves the bone toward the viewer; `splayed(z)` tilts the bone toward the viewer along its length (child joints inherit the tilted endpoint); `blend_with(k)` creates a polynomial smin joint with the parent bone; `boxy(b)` transitions toward a rounded box; and `cut_by(bone)` uses an earlier bone to carve out an opening. In addition to `PATCHES`, material patterns include `RAYS` (fin rays), `FEATHERS` (interleaved feather layers), and `SEAM` (elytra seam).
- **Pose**: angles accumulate along the tree, and parent rotation carries child joints. Harmonic keys `A·sin(2π(rate·phase + offset))` drive both angle and radius-gain channels. Blinking reduces the `EYE` bone gain to 0.28, so the near and far eyes blink synchronously.
- **Projection**: rotation around the vertical axis uses yaw φ, with the pivot at the rest-pose silhouette center, so a full turn never throws the silhouette outside its bounding box. The end shape is an ellipsoid with cross-section semi-axes `(r, d)`. The bone axis has unit ratio `m` within the sagittal plane and `n` in the depth direction (flat bone: `m=1,n=0`; splay bone: `m=L/√(L²+z²), n=z/√(L²+z²)`). Rotating the two orthogonal cross-section basis vectors together with the projection axis, `across²` is the squared projected length of the cross-section along the screen horizontal, and `cap² = r²·den + face²`, where `den` is the squared length of the projection axis and `face²` is the squared projected length of the cross-section along the screen vertical (the box end face). As `den → 0`, meaning the bone points toward the viewer, the silhouette is the union of the front and back end-face ellipses: depth becomes screen width, the in-plane radius preserves screen height, so a front-view koi is a thin sliver rather than disappearing or being squashed by the old circular fallback. A flat bone degenerates to the old closed form, and a round capsule's side view remains pixel-identical to before. Depth bulge remains the support of the same ellipsoid along the view direction, `sqrt(r²sin²φ + d²cos²φ)`, and is invariant at any angle for a round capsule.
- **Rasterization**: bones are first bucketed by scanline (preserving index order; parent bones read by blend child bones enter the relevant rows as support entries), and each (pixel, bone) accesses only bones that may cover that row. An ellipse sweep becomes a Quilez-exact 2D round cone through one horizontal-axis scaling `sq = cap/across`; distance is corrected by `1/sqrt(sq)`, and the zero isosurface is exact. Per-bone bounding boxes use the exact projected enclosure of the end ellipses plus `blend + 2.5px` (outline, AA, and SDF ring). `zsurf = za + t(zb − za) + bulge·sqrt(1 − u²)` performs depth arbitration; the nearest surface wins the pixel, and the union's minimum distance supplies the outer silhouette ring. The hot path returns no tuples (MoonBit tuples are heap-allocated); distance and axial parameter are two separate scalar queries. Together with row bucketing, this speeds native-frame rasterization by roughly an order of magnitude.
- **Cutouts**: the opening faces the cutting volume, with `open = clamp01(1 + facing)`. `facing` uses either the forward offset `dx·sinφ/|dx|` (cutting volume in front of the joint) or the lift `dz·cosφ/|dz|` (lateral feature). When the view moves behind the bone, the cutting-volume radius shrinks to 0, so the hood is closed from behind; the transition is gradual rather than abrupt.
- **Shading**: material patterns are pure functions of bone-space coordinates `(t, s, q, drop)` and stay attached to the bone in any pose. `PATCHES` consists of full circular patches on a square lattice: an integer hash determines whether each center exists, patches crossing a joint are discarded, and adjacent body segments have no seams. Coordinates use uncompressed bone length, so turning does not flatten the patches. Diffuse lighting `((n·l) + 0.22)/1.22` is squared to keep front-facing surfaces in the core tone range. Fabric folds, highlights, rim light, and contact shadows (×0.74 when a neighboring pixel is covered by a closer bone) are composited before post-processing. During `EYE` bone projection, the center snaps to the native pixel grid, and radius 0.8 reliably becomes a 2×2 dark bead. Bead brightness is clamped to 0.3; the upper-left highlight is fixed at the brightest stop and excluded from contact shadows/outlines. During a blink, the bead shrinks to a line and loses its highlight, while the center snaps to the pixel center rather than the grid corner, keeping the eye line within one pixel row. During the blink, depth bulge retains the open-eye surface depth so the eye line does not sink into the head.
- **Post-processing**: brightness is quantized to the tone grid `stop = tone·4/(tones − 1)`. Outlines, rim light, and the AA ring all land on the same grid, so `tones` is a strict per-material upper bound on color count. AA ring pixels with alpha 0 or 255 remain empty, preventing opaque AA from violating the kind contract. Tone ramps are generated in OKLab: shadows shift toward purple and gain saturation, while highlights shift toward daylight and lose saturation. Output is `index = material·5 + stop`, and opaque pixels always equal palette entries.
- **Close-up Actions and VFX**: the action registry is separate from looping clips and uses 12fps integer ticks, sparse angle/gain keys, root-motion keys, and `line / in / out / snap` arrival curves. The contact frame belongs to the freeze; during freezing, `pose_tick` and `fx_tick` stop at the contact tick while decaying shake continues. The grass target is a real skeletal creature with its own field pool. The same frozen clock drives its spring angle, impulse, flash, jitter, and broken grass, so the target never overwrites the attacker's frame. Particles are born from a `(seed, index)` hash, with positions calculated analytically from their birth tick and no mutable simulation state, making arbitrary seeks and different drawing cadences consistent. Dust/sparks/debris/splashes share body anchors; the color layer writes only existing material ramps, while `emission` attenuates independently by `(1 − d²/r²)²`. Hit flashes are masked into body brightness before tone quantization. The four states `BURN / FROST / POISON / SHOCK` are drawn directly on body pixels with `owner >= 0` and appended to the end of the action palette, preserving the `material * 5 + stop` index contract.
- **Pure-function Effects**: an independent 30fps clock and 160×120 field pool; HIT SPARK / SWORD SLASH / SHIELD BLOCK / FROST NOVA / LIGHTNING STRIKE / FIRE PILLAR provide 24 named events in total. Each frame is determined solely by `(effect, floor(time_ms·30/1000), seed)`, without advancing particle state. The curved sword slash uses the end angle rather than arc length; frost uses continuous spread and a release flash; the lightning leader retains a visible starting segment even at reveal=0. Colors are strictly indexed into six 5-stop effect ramps, and emission accumulates independently. The `duration_ms` end frame is empty. Showcase cards display indexed colors, emission, and the event timeline simultaneously. The acceptance tool exports the contact table at the "first 30fps frame after the event threshold," avoiding misalignment between wall-clock events and quantized frames.
- **Creature Base Migration**: Pixelfx's 12 specialized creature and plant systems were decomposed into reusable anatomy/performance techniques rather than imported as assets. The first additions are sprout (`CREATURE_LEAF` veins, branches/roots/tendrils/flower buds), brook python (11-segment traveling-wave spine, dorsal fin rays, tongue), marsh leaper (throat sac gain, folding hind limbs, webbed toes), veil moth (fore/hind wings/veins/eyespots, burst–glide), and horn guard (heavy armor layers, horns/tusks, three-segment arms, armored tail). Each has two looping clips and one fixed-tick action. Plants have no eyes; animals remain subject to both-eye/highlight/16-direction margin/exact-palette tests.
- **VFX Foundry**: the reference project's 244 effect entries were compiled into 21 categories of native MoonBit recipes. The registry retains stable id, name, category, variant, duration, fps, and source dimensions. Runtime uses a canonical 160×120 / 30fps tick; loops take the modulus, and one-shots stop at duration. Each recipe writes only six 5-stop palette-local ramps, and emission accumulates independently. Shared drawing tools provide hard pixels, lines, rings, glows, rays, crystals, lightning, polygons, ellipses, and a 3×5 font. The second fidelity round removed generic category placeholders in favor of 53 dedicated source recipe files, and fixed descending ranges, weather viewport-origin clipping, flare ground anchors, and pickup Y mapping. The third clarity round added an independent `display` RGBA buffer, with additive light composited in the main view; coverage opacity switched to 4×4 ordered Bayer, VFX and critters no longer use the 3D creature OKLab tint ramp, and bat/bird/butterfly/eyeball 2× animation clocks were fixed. The fourth shape audit fixed cascading black blocks caused by frogs/ghosts reading and modifying the same occupancy buffer during outlining, added birds' orange breast/belly, enlarged frog bodies, tightened eyeballs, rearranged fish schools, enlarged jellyfish/ghost glows, and shrank and centered brook pythons. Emission is separated by object: critters 25–75%, non-creature effects 120%. The fifth grid round added an independent `coverage` display buffer: indexed QA retains ordered Bayer, while the main view uses continuous coverage. The sky now uses continuous interpolation at the display end, eliminating regular grid patterns after 2× enlargement. Twelve critters were ported using reference-native anatomy, scene layers, and animation, with independently cached palettes, 5-level ordered starry skies/ground backgrounds, and quantized transparency; all 244 hero-frame signatures are unique. The gallery draws 15 filtered ids per pass and displays them scaled from native 1× frames; inspector colour/emission is also 1×. Jellyfish, slime, brook python, and Wisp are drawn in native coordinates to avoid irregular grids from geometry prescaling; JS does not draw frames. The eighth round restored Impact frame, transitions, and all critters to author palettes, and made 230/244 effects render directly into a 320×240 target field at 2×: status/nature/spawn use the reference 6:5 canvas padding and solid fills in source pixel units; action/melee/hit/projectile and fire/explosion resample source coordinates; sci-fi/UI/pickup/transition scale the canvas and fill at the target resolution. Only critters, Impact frame, and Cartoon Pow retain a 1× fallback. The eleventh round added `pf_vfx_render_lab_cached` and gallery field-signature reuse: the gallery signature includes clarity, selected, seed, ids, cycle tick, and ended, and the selected cell is drawn last. The WASM single-entry cache invalidates on scratch generation, effect, seed, cycle tick, ended, and canonical dimensions; on a hit, the inspector card still redraws at the exact `timeMs`, so stale cursors or event labels are never reused.
- **VFX Frame-level Interface and Regression**: `pf.vfx.frame` always outputs the canonical 160×120. `pf.vfx.frameAt({ effect, timeMs, seed, scale })` can request native 1× or 2× frames directly and returns the actual dimensions. At 2×, only target-aware recipes are re-rendered at 320×240; native-pixel fallbacks remain 160×120. The current frame exposes `indices / pixels / light / displayPixels / coverage / debug`; `fieldDisplay()` returns the raw field display before compositing, and `generation()` records the monotonic generation of successful scratch stores. Failed renders do not advance it, and a successful same-size store updates the existing view in place. Raw `pf_vfx_render_lab_cached` reuses only the canonical effect field and always redraws the card at the exact `timeMs`; the high-level `pf.vfx.renderLab` retains non-cached semantics. Regression scripts hash index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation and freeze 244 effects, 21 categories, and 2054 frames. The coverage policy is separate from authorization; golden `timeMs` values are only aliases of canonical ticks, and the manifest stores per-frame before/after data and all SHAs. `vfx_contract_wbtest.mbt` covers A→B→A, same-size reuse, 1×/2× interleaving, clarity/selected/ids/time switching, failed renders, and live-view; `vfx_regression_wbtest.mbt` retains only the JS backend Holy loader.

Existing performance acceptance record (`bench.mjs`, not part of this run's final gate summary): one 500-frame measurement was approximately **9.0–37.4 ms/frame (26.8–110.8 FPS)**, varying with machine load. The 10 microbenchmarks in `--suite=performance --frames=200 --rounds=5` cover long-contour Fourier, fully offscreen transmittance, scale=4 stack, HQ 2x/3x/4x, and static/dynamic rig outlined/plain, and output median/p95. The main optimizations come from hoisting stack-rasterization loop work, clipping, direct framebuffer writes, per-frame reuse of camera basis vectors, clearing/scanning/drawing/compositing outlines only within the entity's projected bounding box +1 (no full-screen clear/scan/blit), direct blit writes to the target clip region, polygon scanline storage reuse, a dynamic flood-fill stack, the 27-vector normal LUT, the visual-hull output stack doubling as an occupancy buffer, offscreen-transmittance early exit/direction reuse/per-voxel caching, HQ three-row YUV caching and direct fills for cells without corner cuts, stack voxel shading caching, rig pose/painter-order reuse, clip-then-direct-write blend-mode fill/blit, single-pass compositing for thick-line row spans, and handle-pool preflight before Surface/HQ allocation. All optimizations passed pixel-golden-hash regression at 0/1000/2000ms across 30 native/showcase surfaces and 12 single-scene DSL scenes, plus multi-scene reuse/cross-file library/nested-library scenes. Only FieldKit/NoiseCore intentionally updated the corresponding `field/warp/grid/math` golden hashes. Indexed Art was accepted separately with `--suite=art --frames=300 --rounds=5`: 256×224 static cold generation median 8.96ms / p95 18.50ms, animated cold generation median 8.42ms / p95 12.78ms, and static/animated hot cache approximately 0.0002ms. Index/RGBA hashes for 24 static profiles/variants and animated tick0/tick12 were exactly identical before and after optimization. Creature Foundry was accepted with `--suite=creature`: looping native frames median 0.66ms / p95 0.68ms, 3× HD frames 3.47ms, stage + pipeline card 9.41ms, and action sheet + palette card 15.80ms; fixed-tick action frames (including the target) median 1.36ms, and action + effect card 1.94ms (values vary with machine load). The Holy pillar's `engine/scripts/vfx-holy-bench.mjs` is only an auxiliary report comparator, not an approved performance gate. The only approved gate is `engine/scripts/vfx-gallery-bench.mjs`: same-process AB/BA interleaving for 5 rounds, nearest-rank median/p95, WASM memory high-water mark, and per-frame pixel sequences for gallery/card/lab/selected-seed. Any pixel or budget difference fails, and the old WASM must be retained separately.

Final VFX performance results (2026-12-23): gallery bench used same-process AB/BA interleaving for 5 rounds; all 4 workload pixel sequences were identical, and WASM memory high-water-mark growth was **0 bytes**.

| Workload | Baseline Median | Candidate Median | Baseline p95 | Candidate p95 |
|---|---:|---:|---:|---:|
| gallery | 3106.853ms | 2794.399ms | 3192.825ms | 2850.630ms |
| card | 410.588ms | 338.694ms | 428.916ms | 344.506ms |
| lab | 3609.946ms | 3256.605ms | 3811.245ms | 3355.893ms |
| selected-seed | 6233.399ms | 5068.160ms | 6346.027ms | 5203.094ms |

Holy A/B auxiliary results (effect 145, 30 frames + 5 warmup frames per workload, `failures=[]`, 0 bytes memory growth):

| Scale | Inspector Native median/p95 | Inspector Card median/p95 | Gallery median/p95 | Gallery Pixel Hash |
|---|---:|---:|---:|---|
| 1× | 4.529 / 4.862ms | 4.958 / 5.136ms | 3.376 / 3.452ms | `3aa73238c1c0ed5ec19259a18c401f492f16b1ab5aef4bda77b1befb54d6b85d` |
| 2× | 16.572 / 17.022ms | 4.932 / 5.061ms | 12.851 / 13.487ms | `81726916d9688c47dc3acd377b7f8afddf4bc07cbd1de787b9e7541b61d0f3f8` |

The final statistics for the Holy auxiliary report comparison are **total=42, improve=41, regress=0**, with aggregate `before2=82.682345ms → after2=63.755557ms` and ratio **0.771090** (approximately 22.89% lower). Detailed Holy A/B results for 1× / 2× are shown above; Holy remains an auxiliary report, and the approved gate remains gallery bench.

Existing full-browser acceptance record: unified single-page verification confirmed normal loading, switching among six tabs, legacy URL compatibility, WASM/script 404s, request-hang timeouts, late-arriving success, and the `file://` HTTP notice. Only one WASM instance is created, only one rAF runs, and hidden tabs pause rendering. The native panel draws its first frame synchronously to prevent `requestAnimationFrame` throttling from being mistaken for an engine hang. A DSL single-scene 404 marks only that canvas, while the other 16 scenes continue rendering. Indexed Art verification covers autoplay, pause freezing, restart at tick0, seek hashes, and resuming playback. Creature Foundry uses real sliders to set turns to 0/90/180/270/360°, switches to koi idle + antialiasing + three tone steps, and seeks each creature to the contact frame of all ten actions. In-page readbacks of loop cards, action/target cards, and four body-state cards match Node results with the same parameters one by one; action cards for the five new creature bases also match their goldens individually, and cards for the six pure-function effects at hero event frames match Node goldens individually. The page reports `6 / 6` canvases ready with no errors. VFX Foundry reports `2 / 2` ready, with 12 default critters. Search/category/full-catalog pagination/click selection were verified; Signal flare and Egg hatch inspector interactions worked correctly, and restoring defaults returned to Bat. No failure/timeout/late-arrival case produced an unhandled rejection. The final VFX-specific smoke additionally covered 1×/2× dimensions, category/pagination/search, Snake selection, seed 23→24, lazy display, and browser–Node pixel consistency between three consecutive 1× gallery/lab frames and same-parameter 2× samples. The visible error flag was normal and the result was `approved=true`; browser capabilities did not provide console/log/exception reading, so console errors were not collected, and a normal visible error flag is not treated as proof that no console errors occurred.

## 6. Demo Pages

- **`demo/index.html`**: unified showcase entry point, with top tabs for Labs / `.pxs` DSL / Native 3D / Indexed Art / Creature Foundry / VFX Foundry. It shares `demo/demo.css`, `demo/unified-app.js`, one WASM instance, and one render loop; hidden tabs pause.
- **`demo/dsl.html`**: compatibility entry point that redirects to `index.html#dsl`. The DSL panel contains 15 cards / 17 scene canvases (`2d_garden`, `2.5d_harbor`, `3d_studio`, `3d_bouncer`, `3d_rig`, `3d_orrery`, `3d_gallery`, `reuse_duo` with two scenes, `3d_library` with two scenes, `3d_nested_library`, `3d_material_matrix`, `3d_solar`, `3d_atmosphere`, `3d_city`, `3d_rotunda`).
- **`demo/showcase.html`**: compatibility entry point that redirects to `index.html#showcase`. The native panel contains 8 autoplay canvases compiled into wasm.
- **Labs panel**: 22 canvases, with Pixel HQ as a static comparison: Drawing Primitives, Slices, Sprites, Forge, Rig, Palette/Blend, Pattern, Snapshot, Animation, Mathematical Graphics, FieldKit, WarpGraph, CurveCore, SDF Atlas, SlicePBR, Slice Transmittance, Fourier Contour, GrammarTurtle 3D, Grid Laplacian, Projective Geometry, Fractal Flames, Pixel HQ.
- **Indexed Art panel**: 9 canvases (three 256×224 16/32/64-color heroes + six 128×112 palette/ramp/dither A/B previews). Keyframes are generated from fixed-seed material/light/depth fields and mapped to IndexedSurface through ColorRamp and Bayer. Heroes deterministically play walking, scarf, sandstorm, flying-bird, fog, and sunlight animations at 12fps, with pause/restart/seek support; static previews remain cached.
- **Creature Foundry panel**: 6 canvases composited by WASM. The current roster contains 10 creature bases (37 / 31 / 31 / 24 / 34 / 32 / 27 / 27 / 28 / 38 bones). The stage shows native 1×, 2× nearest-neighbor enlargement, and 3× antialiased re-render of the same pose, plus BODY / OUTLINE / AA / ORPHANS / COLORS / INK / BONES metrics. The pipeline shows 10 stage views of the same frame. The action sheet shows an 8-frame action + 8-direction turns. The palette shows each OKLab ramp and the underlying facts. Actions/effects show the attacker, grass-target reaction, emission light layer, and fixed-tick timeline. Pure-function effects show indexed colors, independent emission, and the named-event timeline. Users can select a creature and action, toggle outline/antialiasing/orphan-color cleanup, choose 3/4/5 tone steps, set the turn angle, and pause/seek. Rendering reruns at the 12fps pose tick, with one engine and one rAF. Actions and pure-function effects have independent play/seek clocks; effects run at 30fps.
- **VFX Foundry panel**: 2 canvases composited by WASM. The 960×540 gallery displays 15 filtered effects per page in a 5×3 card grid, using the reference 1× display by default, with an optional enlarged 2× view (3×3, 9 items per page). Weather/water/ice/lightning/arcane/holy/shadow, along with status/nature/spawn, action/melee/hit/projectile, fire/explosion, and sci-fi/UI/pickup/transition, re-render into 320×240 target fields in 2× mode (230/244 effects). Only the 12 critters, Impact frame, and Cartoon Pow fall back to nearest-neighbor enlargement. Inspector colour/emission is 1×. The style of native capability showcases is unaffected by this switch. Name/category search, 21-category filtering, pagination, pause/restart, seed, and click selection are supported, with critters shown by default. All thumbnails and frames are drawn inside WASM; JS only manages the DOM and `putImageData`. The gallery skips duplicate draws based on field signatures, and the inspector reuses the canonical field through raw `pf_vfx_render_lab_cached`, but the card always redraws at the exact `timeMs`.

## 7. Boundaries and Follow-up

- No GPU / WebGPU / WebGL / triangle meshes / real-time path-traced PBR / volumetric ray tracing. SlicePBR is an optional CPU pixel-shading path and does not replace legacy materials. There are no chapter or protocol recreations of other 3D engines.
- No interactive editor/timeline GUI; the DSL is text source.
- Already implemented in the DSL: the `physics` block, hierarchical `rig` binding declarations, the `particle` particle block, the `effect` screen post-processing block, background operations `clouds / water / rain / snow`, multi-color `gradient colors=(...)`, multi-scene source-file asset reuse, named palette ramps, and `legacy/indexed/indexed_dither/rgb565` output profiles.
- DSL project wrap-up is complete: nested library imports, multi-error aggregation, and optional CLI preflight. Native `showcase_studio`, `showcase_solar`, `showcase_atmosphere`, `showcase_city`, and `showcase_gallery` have been migrated to `3d_material_matrix.pxs` / `3d_solar.pxs` / `3d_atmosphere.pxs` / `3d_city.pxs` / `3d_rotunda.pxs`; `showcase_blackhole` remains native because its per-pixel gravitational-lensing path is not yet part of the declarative `.pxs` capability set.

## 8. Roadmap Alignment for Mathematical and Graphical Depth

| Direction | Current Status | Next Step |
|---|---|---|
| Line / circle / ellipse coordinate equations | ✅ Bresenham, midpoint circles/ellipses, equation-based lines | Add unified conic sampling and numerical robustness tests |
| Parabola / cardioid / rose curve | ✅ Parametric/polar sampling and rasterization | Add implicit-function marching squares and curvature-adaptive sampling |
| Bézier / B-spline | ✅ de Casteljau, clamped cubic B-spline (de Boor) | Rational Bézier, NURBS, curve evaluation/subdivision/arc-length parameterization |
| Fourier contours | ✅ Legacy DFT reference + radix-2 FFT, periodic resampling, low-pass, morph, epicycle | Frequency-domain textures, adaptive frequency bands, interactive coefficient editing |
| Fractals | ✅ Koch, Mandelbrot | Julia, Sierpinski, IFS, fractal terrain and LOD |
| L-system | ✅ Deterministic expansion, turtle 2D, 3D orientation frames, branch width/leaves/tropism, derivation-step growth | Stochastic L-systems, wind fields, surface metrics |
| Procedural textures / clouds / terrain | ✅ value noise, fBm, Perlin/Simplex, FieldKit polynomial height fields, WarpGraph/domain warping, marble/wood/stone | Worley, erosion and biogeography |
| 3D modeling / lighting / rendering | ✅ Slice stacks, normals, Blinn material, soft shadows, painter's ordering, opt-in metallic-roughness/coat PBR, light-side transmittance atlas, 3D grammar geometry, SDF soft shadows, IBL glints, geometric algebra tools | Tangent space and more advanced material representations |
| Pixels / vectors / filters / antialiasing | ✅ Software pixel pipeline, vector curves, basic post-processing, coverage AA, SDF Atlas, Pixel HQ2x/3x/4x edge enlargement | Distance-field fonts, programmable filters, supersampling |

Principle: all mathematical layers remain **deterministic, testable, and GPU-independent**; advanced effects must be built on readable pure functions and explicit discretization rules.

See [`docs/RESEARCH-DIRECTIONS.md`](docs/RESEARCH-DIRECTIONS.md) for in-depth arXiv research and paper mapping. Sprint 1, FieldKit, WarpGraph, CurveCore, SDF Atlas, SlicePBR, Slice Transmittance, FFT/Fourier Contour, 3D GrammarTurtle, Grid Laplacian, and the P2 enhancements have landed: coverage AA, device-space adaptive Bézier, Perlin/Simplex NoiseCore, D2M1N3 polynomial height fields, analytic terrain normals, marble/wood/stone, forward-mode AD, static warp graphs, arc length/resampling/offset/dash, L∞ Fréchet simplification, SDF baking/sampling/atlas, GGX/Smith/Fresnel and dielectric coat, light-side depth atlas, Beer-Lambert, 4/8-direction visibility-sampled soft shadows and premultiplied compositing, radix-2 FFT, periodic contour filtering/morph/epicycle, Vec3/Rodrigues and deterministic 3D grammar turtle, cotangent/grid Laplacian and geometric cleanup, homogeneous/Plücker join-meet and light frustum, fixed-sample Fractal Flames, Pixel HQ edge-aware enlargement, deterministic IBL glints, and low-resolution SDF soft shadows. DSL nested library imports, multi-error diagnostics, and optional CLI preflight are also complete. Neural shading and full volumetric rendering remain research references only.

Third-party pixel-art performance / VFX references and MIT attribution are documented in `docs/THIRD-PARTY-NOTICES.md`.
