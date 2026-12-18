# Pixel Foundry — 像素建模 / 场景 / 动画引擎 + `.pxs` DSL

> 目标：一套**面向像素创作的全栈引擎**。所有模型、场景、动画与演示内容都由 MoonBit 编写并编译进**单个自包含的 `pixel_foundry.wasm`**；`.pxs` 是配套 DSL，支持 2D / 2.5D / 3D 经典场景的声明式建模与渲染，降低像素建模、场景塑造、时间动画的门槛。

## 1. 定位与原则

- **像素建模**：sprite-stacking skill 是实现核心之一——四视图 → visual hull → 水平切片 → 叠层渲染；同时支持 layer sprite 切片、内置切片形状（sphere/torus/cylinder/box/cone）、字符画精灵、法线与自发光贴图、像素材质、整栈描边。
- **空间不止 2D**：2D（视差/瓦片/精灵动画）、2.5D（斜视/顶视 y-sort + billboard + 切片挤出物体）、3D（z 轴切片栈世界 + 正交轨道相机 + 材质光照/阴影/层级/物理）都是引擎一等场景模式。
- **专属 `.pxs` DSL**：可读块语法声明 palette / sprite / model / material / clip / scene / backdrop / layer / entity / track；解析、校验、编译、表达式求值、渲染全部在 MoonBit → wasm 内完成，JS 不解析 DSL、不绘图。
- **单 wasm 产物**：`./build.sh` 只产出 `pkg/pixel_foundry.wasm`（零 import，导出 `memory` 与渲染/DSL 函数）；不生成独立 JS 脚本/素材包/运行时解析器；浏览器页面只做极薄的加载与 `putImageData` 展示壳。
- **软件帧缓冲**：唯一真相是 `Surface` 里的 `0xAABBGGRR` RGBA 像素数组（小端内存字节即 `[R,G,B,A]`）；所有图元/精灵/切片/背景/效果均为软件最近邻光栅化。
- **确定性**：显式时间 `t`（秒）/ `tick`（60Hz 整数）；无状态 `frame_at`、闭式表达式、固定步长 `PhysicsWorld`；同一时间重复渲染结果一致。
- **零第三方依赖**：MoonBit 内核仅使用标准库 math，后端零 import。

## 2. 引擎分层与模块结构

```text
color.mbt          颜色打包/混合/mix/rgba（0xAABBGGRR）
surface.mbt        Surface 帧缓冲（clip、alpha、填充、blit/outline、混合模式）
raster.mbt         Bresenham 线/粗线、矩形、中点圆/椭圆、扫描线多边形、洪水填充、Bayer 抖动
font.mbt           5×7 ASCII 位图字体（68 字形，draw_text/text_width/centered）
sprite.mbt         Sprite2D / draw_sprite / slice_sheet / Animation / frame_at
palette.mbt        PaletteMap 调色板置换
pattern.mbt        PatternBrush 图案铺贴/盖印/图案线
snapshot.mbt       Snapshot 快照深拷贝 + RLE 编解码
stack.mbt          SliceStack、stack_from_slice_sprites、draw_stack / tilt / reveal /
                   outlined / lit、StackMaterial（specular/rim/toon bands）、normals、emissive、StackClip
slice_shapes.mbt   引擎级切片形状生成：slice_sphere / slice_torus / slice_column / slice_box / slice_cone
carve.mbt          FourViews / carve_four_views 四视图 visual hull
rig.mbt            RigPart / Rig / draw_rig / draw_rig_outlined 多部件层级铰接
timeline.mbt       FrameEvent / AnimTrack / Timeline（轨道/回调/事件队列）
                   + blend_rgba_linear / blend_sprites(_into) / blend_stacks
physics.mbt        PhysBall / PhysicsWorld 固定步长 3D 球体物理（重力/边界/碰撞冲量）
stage.mbt          OrbitCamera 正交轨道相机、ProjectedPoint、StageEntity（SliceStack clip +
                   billboard Sprite2D clip）、Stage 世界/深度排序/sort_bias/投影软影/render_stage
showcase_models.mbt  原生样例模型生成器与背景/glow/hash 辅助
showcase_*.mbt     原生 3D 能力样例场景（Studio/Gallery/Orrery/Physics/Atmosphere/Solar/City/Blackhole）
dsl_ast.mbt        .pxs AST/定义结构（表达式、palette/sprite/material/model/clip/scene/backdrop/entity/track）
dsl_expr.mbt       表达式递归下降解析 + 确定性求值（t/tick/pi/sin/cos/abs/floor/min/max/clamp/pow…）
dsl_parser.mbt     .pxs 词法 + 语法解析（换行语句、块、key=value、位置行列）
dsl_compile.mbt    palette/sprite/model/clip/scene 编译与校验（引用/尺寸/颜色/材质/切片/4 视图）
dsl_runtime.mbt    .pxs 渲染运行时：2D 实体、2.5D/3D Stage、backdrop ops、layers、pattern、event_text
sdk_dsl.mbt        WASM .pxs 句柄表/scratch 缓冲/错误缓冲：pf_dsl_* 导出
ffi.mbt            原生样例/画布/像素指针导出（pf_render_all / pf_render_showcase / pf_*_pixels…）
sdk_surface/sprite/stack.mbt  句柄式 Surface/Sprite/Animation/SliceStack/StackClip SDK 导出

## 3. 三种场景空间

| 空间 | 引擎路径 | 能力 |
|---|---|---|
| **2D** | `dsl_runtime` 2D 实体 + 有序 backdrop ops/layers | 屏幕坐标 sprite/clip 帧动画、视差 `layer`、pattern/tile、渐变/星星/光晕/多边形/文字/事件文本、外描边、`flip_x` |
| **2.5D** | `Stage` + 固定/斜视 `OrbitCamera` + billboard 实体 | y-sort 画家排序、billboard 精灵（clip 动画）与切片挤出模型混排、投影软影、视差层、`sort_bias` 地面分层 |
| **3D** | `Stage` + `OrbitCamera` 轨道相机 + `SliceStack` | z 轴水平切片世界、法线/自发光/`StackMaterial`（specular/rim/bands）、逐片 tilt/sway、转台、投影软影、整栈外描边、切片/四视图/形状建模、物理与时间轴 |

## 4. `.pxs` DSL 摘要

完整语法/字段/错误语义见 [`docs/DSL.md`](docs/DSL.md)。核心声明：

- `palette <name> { key #rrggbb ... }`
- `sprite <name> palette=<palette> { "row" ... }`
- `material <name> { specular= shine= rim= bands= }`
- `model <name> { slices ... | carve ... | sphere/torus/cylinder/box/cone ... ; normals; emissive ...; material ... }`
- `clip <name> { frames ... durations ... loop loop|once|pingpong }`
- `scene <name> WxH space=2d|2.5d|3d { camera … light … backdrop … layer … entity … track … physics … }`
- 背景操作：`gradient / stars / glow / ellipse / rect / line / polygon / text / event_text / pattern`
- 表达式：`t`、`tick`、`pi`、`+ - * /`、`sin cos tan abs floor sqrt min max clamp pow`
- 物理：`physics { gravity= bounds=(...) ball entity= radius= restitution= velocity=(...) }` 驱动固定步长 60Hz `PhysicsWorld`（2.5D/3D 实体）

编译/运行时全部在 wasm 内：`pf_dsl_load(len, w, h) -> handle`、`pf_dsl_render(handle, time_ms)`、`pf_dsl_pixels/size/height`、`pf_dsl_destroy`、`pf_dsl_error_ptr/len`；输入 scratch 缓冲 `pf_dsl_buffer()`（64 KiB）。

## 5. 验证

```bash
moon check --target wasm       # 0 warnings / 0 errors
moon test --target wasm        # 32 tests pass
./build.sh                     # single artifact pkg/pixel_foundry.wasm（约 238 KB，零 import）
node scripts/smoke.mjs         # 原生表面 + 句柄 SDK + .pxs 2d/2.5d/3d/physics 加载渲染/错误诊断
# 浏览器：python3 -m http.server 8898 → /demo/dsl.html（3 个 .pxs 场景）
```

测试覆盖（33 项）：颜色/裁剪/图元/洪水填充/抖动、精灵/翻转/切图、动画 loop/once/pingpong/step、切片层序/抬升/旋转、四视图 carving、外描边/blit/倾斜、slice-bloom、位图字体、法线/光照/自发光、层级 rig、混合模式、调色板、图案笔刷、快照 RLE、句柄 SDK、时间轴事件/回调/多轨/倍速、混合交叉淡化、`slice_shapes` 生成器、`Stage` billboard/y-sort/阴影/轨道相机投影、`PhysicsWorld` 重力/回弹/碰撞/确定性、`dsl_expr` 优先级/函数/错误、`pxs` 解析/编译诊断（行列号/未知引用/颜色键/行宽）、2D/2.5D/3D DSL 场景像素断言与 track 帧事件、DSL `physics` 块校验/固定步长模拟/边界约束、DSL `rig` 层级绑定解析/编译/动画偏航/诊断。

## 6. 演示页面

- **`demo/dsl.html`**：`.pxs` 展厅（5 个真实 `.pxs` 源码：`demo/scenes/2d_garden.pxs`、`2.5d_harbor.pxs`、`3d_studio.pxs`、`3d_bouncer.pxs`、`3d_rig.pxs`）；无交互自动播放，极薄内联壳从 wasm 读取帧缓冲。
- **`demo/showcase.html`**：原生 3D 能力样例（8 个编译进 wasm 的自动播放画布）。
- **`demo/index.html`**：引擎 Labs（绘图原语、切片、精灵、Rig、Palette/Blend、Pattern、Snapshot、Animation）。

## 7. 边界与后续

- 不做 GPU / WebGPU / WebGL / 三角网格 / PBR 着色器 / 体积光追；不做其它 3D 引擎的章节或协议复刻。
- 不做交互式编辑器/时间轴 GUI；DSL 是文本源。
- 已在 DSL 中实现：`physics` 块、`rig` 层级绑定声明（part/parent/pivot/yaw 表达式，2.5D/3D）、背景操作 `clouds` / `water` / `rain` / `snow`（云带/水面/天气层）、`gradient colors=(...)` 多色渐变。
- 后续可扩展 DSL：`particle` / `effect` 声明块、资源复用/导入、错误恢复多诊断、可选 Agent/CLI 预检。
