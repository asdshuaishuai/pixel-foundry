# Pixel Foundry `.pxs` DSL

[中文](#) · [English](DSL.en.md)

`.pxs` 是 Pixel Foundry 的专属文本 DSL：用它声明调色板、像素精灵、组合式 Indexed Art 资产、切片模型、材质、动画片段以及 **2D / 2.5D / 3D 场景**。解析、校验、编译、求值和正常渲染全部在 MoonBit 编写的单个 `engine/pkg/pixel_foundry.wasm` 内完成；JS 只传递 `.pxs` 源码、读取 `describe` 元数据、调用 `setParams` 并读取帧缓冲，不做任何 DSL 解析或正常帧绘制（加载失败时仅绘制可见错误占位图）。

> 本文件是 `.pxs` 语法与语义的唯一规范。按任务安装、加载、参数化与渲染：[使用指南](USAGE.md)；原始 WASM 指针与 ABI：[内部 ABI](INTERNAL-ABI.md)。公共 npm 包 `pixel-foundry` 只暴露 `loadPixelFoundry`、`pf.version` 与 `pf.dsl`；`.pxs` 是唯一对外创作与渲染 DSL。

样例：
- [`demo/scenes/2d_garden.pxs`](../demo/scenes/2d_garden.pxs) — 2D 经典：视差层、pattern 地面、sprite clip、帧事件；
- [`demo/scenes/2.5d_harbor.pxs`](../demo/scenes/2.5d_harbor.pxs) — 2.5D 经典：斜视相机、y-sort、layer-sprite 切片小屋、四视图 carve、billboard 角色；
- [`demo/scenes/3d_studio.pxs`](../demo/scenes/3d_studio.pxs) — 3D 经典：切片球/环/柱/台座、`StackMaterial` 扫掠、OrbitCamera 转台；
- [`demo/scenes/3d_bouncer.pxs`](../demo/scenes/3d_bouncer.pxs) — 3D `physics` 块：8 颗切片球固定步长下落/碰撞/回弹；
- [`demo/scenes/reuse_duo.pxs`](../demo/scenes/reuse_duo.pxs) — 资源复用：同一源文件共享 palette/model/rig，声明两个独立 `scene`；
- [`demo/scenes/3d_orrery.pxs`](../demo/scenes/3d_orrery.pxs) — 3D 浑天仪：模型帧动画 `clip` + 表达式椭圆轨道 + `torus` 环仪 + `track` 事件 + 粒子/暗角。
- [`demo/scenes/3d_rig.pxs`](../demo/scenes/3d_rig.pxs) — 3D `rig` 层级绑定 + `particle` 火花 + `effect` 暗角/扫描线：多部件切片机器人，part yaw 表达式驱动动画。
- [`demo/scenes/3d_gallery.pxs`](../demo/scenes/3d_gallery.pxs) — 3D 像素光廊：柱廊、悬浮切片 artefacts、自发光、轨道相机与光尘。
- [`demo/scenes/assets/common.pxs`](../demo/scenes/assets/common.pxs) + [`demo/scenes/3d_library.pxs`](../demo/scenes/3d_library.pxs) — 跨文件资产库：`library common` 声明共享资产，`import common` 驱动两个独立场景。
- [`demo/scenes/assets/leaf.pxs`](../demo/scenes/assets/leaf.pxs) + [`demo/scenes/3d_nested_library.pxs`](../demo/scenes/3d_nested_library.pxs) — 嵌套资产库：`leaf` 导入 `common`，场景只导入 `leaf`。
- [`demo/scenes/3d_material_matrix.pxs`](../demo/scenes/3d_material_matrix.pxs) — 从原生 `showcase_studio` 迁移而来的 DSL 画廊示例：金属/介质 roughness 扫掠、实体级材质覆盖、清漆环与投影阴影；不是像素精确的原生替代。
- [`demo/scenes/3d_solar.pxs`](../demo/scenes/3d_solar.pxs) — 从原生 `showcase_solar` 迁移而来的 DSL 画廊示例：八行星倾角轨道、太阳/月球/土星环与粒子尘埃；不是像素精确的原生替代。
- [`demo/scenes/3d_atmosphere.pxs`](../demo/scenes/3d_atmosphere.pxs) — 从原生 `showcase_atmosphere` 迁移而来的 DSL 画廊示例：云海浮岛、树木、日落光晕与瀑布粒子；不是像素精确的原生替代。
- [`demo/scenes/3d_city.pxs`](../demo/scenes/3d_city.pxs) — 从原生 `showcase_city` 迁移而来的 DSL 画廊示例：暮色港口、梯田山城、灯塔、游船、浮岛与瀑布/萤火/灯笼粒子；不是像素精确的原生替代。
- [`demo/scenes/3d_rotunda.pxs`](../demo/scenes/3d_rotunda.pxs) — 从原生 `showcase_gallery` 迁移而来的 DSL 画廊示例：暗色柱廊圆厅、发光窗棂、透视地缝、抛光台座、悬浮玻璃球与三颗环绕自发光灯笼球；不是像素精确的原生替代。
- [`demo/scenes/showcase_native.pxs`](../demo/scenes/showcase_native.pxs) — 原生 Showcase 卡片族：`showcase_studio/gallery/orrery/physics/atmosphere/solar/city` 闭集操作保留冻结原生像素，黑色黑洞场景复用 `blackhole` 操作。
- [`demo/scenes/indexed_profile.pxs`](../demo/scenes/indexed_profile.pxs) — indexed 输出示例：同一构图分别使用 `legacy`、`indexed_dither`（16 色）、`indexed`（32 色）与 `rgb565` profile，展示命名 ramp、palette 作用域与最终颜色预算。`indexed16_profile` / `indexed32_profile` 是场景名，不是 profile token。
- [`demo/scenes/labs.pxs`](../demo/scenes/labs.pxs) — 22 个 Labs 场景，全部由闭集 `generator` 操作驱动；
- [`demo/scenes/3d_blackhole.pxs`](../demo/scenes/3d_blackhole.pxs) — `generator blackhole` 全屏引力透镜样例；
- [`demo/scenes/art_sand_ruins.pxs`](../demo/scenes/art_sand_ruins.pxs) — 闭集 typed `art` 资产与普通 2D `entity art=...` 的 16/32/64 色关键帧、动画与静态预览；
- [`demo/scenes/creature_foundry.pxs`](../demo/scenes/creature_foundry.pxs) — `generator creature_lab` 的舞台、管线、动作与纯函数特效；
- [`demo/scenes/vfx_foundry.pxs`](../demo/scenes/vfx_foundry.pxs) — `generator vfx_gallery` / `generator vfx_inspector` 的画廊与检查器。

## 1. 词法基础

- 源文件为 UTF-8 文本；注释使用 `//` 到行尾。
- 标识符：`[A-Za-z_][A-Za-z0-9_]*`。
- 数字：`123`、`0.22`、`-4.5`（负号可出现在数值前）。
- 字符串：双引号 `"..."`，支持 `\"`、`\\`、`\n` 转义；sprite 的每一行字符画是一个字符串，表达式也写成字符串。
- 颜色字面量：`#rrggbb` 或 `#rrggbbaa`。
- 尺寸 token：`320x180`（宽 x 高，整数）。
- 空间 tag：`2d`、`2.5d`、`3d`（词法上作为标识符）。
- 块用 `{ }`；括号 `( )`；逗号 `,`；赋值 `=`。
- **换行有意义**：块内每条语句/字段以换行或 `}` 结束；同一行内可用空格分隔列表项。

## 2. 调色板 `palette`

```text
palette sweetie16 {
  ink #1a1c2c  red #b13e53  orange #ef7d57  yellow #ffcd75
  white #f4f4f4
}
```

- 每个条目 `颜色键 颜色字面量`；一行可写多对。
- 精灵字符画使用调色板键（通常是单字符键，如 `k`、`w`、`r`）；场景/材质/背景的 `color=` 等颜色引用默认以**所有 palette 声明顺序**做全局查找，第一个匹配生效。
- sprite 也可以指定 `palette=<name>`，此时先在指定 palette 内查找，再退回全局表。
- 场景显式写 `palette=<name>` 时，backdrop、particle、effect tint、实体与默认描边的场景直接颜色只从所选 palette 解析；找不到键会报错。sprite/model 仍按各自资产规则编译，不会被 scene palette 自动重着色。含 `art` 实体的场景是例外：Art 自己提供活动 indexed palette，因此场景头部不得再写 `palette=`。
- palette 可定义命名 ramp，供渐变或后续材质色阶使用：

```text
palette journey {
  ink #101426  night #1b1f3a  plum #3d3a63  sand #d98b6a  sun #ffd58a
  ramp sky = (ink, night, plum, sand, sun)
}
```

`ramp` 至少需要两个 stop，只能引用同一 palette 内的颜色键；旧写法 `ramp #rrggbb` 仍可作为普通颜色键解析。

### 2.1 组合式 Indexed Art 资产 `art`

`art` 是顶层 typed 资产，把 `field` / `material` / `palette` / `ramp` /
`animation` / `dither` / `output` 七个闭集 stage 组合成可复用资源。它不是
generator，也不调用 raw `pf_art_*`。七个 stage 字段全部必填且各只能出现一次；
未知字段、重复字段或未知 typed 值会在加载时产生 `line:col` 诊断，字段值不是任意
表达式。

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

当前 `sand_ruins` 组合使用以下 stage 绑定：

| Stage 字段 | Typed 值 | 作用 |
|---|---|---|
| `field` | `sand_ruins` | 程序化场地几何 |
| `material` | `sand_ruins` | 材质、光照与深度配方 |
| `palette` | `sand_ruins` | 活动 indexed palette 身份 |
| `ramp` | `sand_ruins` | 命名色阶 |
| `animation` | `traveler` | 确定性行走 / 围巾 / 沙尘 / 飞鸟动画 |
| `dither` | `light_bayer4` | 确定性 Bayer4 抖动 |
| `output` | `indexed` | 输出精确 indexed 帧 |

- 实体语法为 `entity <name> art=<asset> at=(x,y) size=(w,h) profile=16|32|64 variant=<0..15> seed=<int>`。Art 实体仅支持 `space=2d`，并且不能同时引用 `model` / `sprite` / `clip` / `rig`；普通 2D `flip_x` 可用，`size` 宽高均为 1..2048。
- 实体 `profile` 是 16/32/64 色 palette tier，不是场景头部的输出 profile token；`variant` 选择 palette A/B、ramp 4/8、抖动与动画组合，`seed` 是显式确定性输入。
- `output=indexed` 要求场景使用 `quantization=palette` 或 `quantization=palette_bayer4`，产生最终 `IndexedSurface`：`pf.dsl.pixels(handle)` 仍返回兼容 RGBA，`indices(handle)` 返回 packed 4/8bpp 索引，`palette(handle)` / `paletteCount(handle)` 返回活动调色板，`uniqueColors(handle)` 返回最终唯一 RGBA 数；1..16 色为 4bpp，17..256 色为 8bpp。所有不透明像素必须属于活动 palette，且不超过场景 `color_budget`。
- 含 Art 实体的 indexed 场景可以省略头部 `palette=`，因为 Art 提供活动 palette；显式 `palette=` 与 Art 同时出现会被拒绝。
- 同一场景中的多个 Art 实体必须共享活动 palette 身份，即相同 profile tier 与 palette-B bit。静态不一致在编译期报错；由参数导致的动态不一致在渲染期报错。`ramp` / `dither` / `animation` 的 bit 不影响 palette 身份。
- `generator indexed_art` 已移除。raw `pf_art_*` 仅保留为内部回归 / benchmark oracle，不是公开创作或演示实现路径；公共 `pf.dsl` 不变。

## 3. 精灵 `sprite`

```text
sprite slime_a palette=art {
  ".........."
  "...gggg..."
  "..gllllg.."
  ".glkllklg."
  "..gggggg.."
}
```

- `sprite <name> palette=<palette> { "row0" "row1" ... }`
- 每个字符串是一行像素字符；`.` 与空格为透明像素；其它字符是 palette 键。
- 所有行必须等宽，至少一行；尺寸由行数与首行宽度决定。
- 行宽不一致、未定义调色板键都会给出带 `line:col` 的诊断。

## 4. 材质 `material`

```text
material gold {
  specular=0.62  shine=15  rim=0.18  bands=0
}
```

- 字段：`specular`（高光强度）、`shine`（高光指数，别名 `shininess`）、`rim`（侧面边缘补光）、`bands`（0=平滑光照，>1=漫反射色阶分层）。
- 也可在 `model` 内联写 `material specular=... shine=... rim=... bands=...`，或 `material=<named>` 引用命名材质。
- 实体内联 `specular=/shine=/rim=/bands=` 会整体覆盖该实体的材质（未写字段取默认 0/16/0/0）。

## 5. 模型 `model`

三种像素建模入口：**层精灵切片**、**四视图雕刻**、**内置切片形状**。

### 5.1 层精灵切片（layer sprites）

```text
model cottage {
  slices house0 house1 house2 house3
  normals
  emissive y 230
  material specular=0.15 shine=6 rim=0.15 bands=3
}
```

- `slices <sprite>...`：从底到顶的每一层是一张完整精灵，按 `stack_from_slice_sprites` 叠成 `SliceStack`；所有层必须同尺寸。
- `normals`：按体素占用生成法线贴图（光照/材质需要）。
- `emissive all <0..255>`：所有不透明体素自发光；`emissive <color> <0..255>`：把颜色等于该颜色的体素标为自发光（例如发光窗 `y`）。

### 5.2 四视图雕刻（sprite-stacking skill）

```text
model crate {
  carve top=crate_top side=crate_side front=crate_front back=crate_back
  normals
}
```

- 四张精灵视图符合 visual hull 约定：
  - `top`：宽 W × 长 L；
  - `side`：宽 L × 高 H；
  - `front` / `back`：宽 W × 高 H。
- 体素保留条件 `top ∩ side ∩ (front ∪ back)`；颜色按暴露面取视图颜色；尺寸不兼容会报错。

### 5.3 内置切片形状

```text
model gold_orb {
  sphere size=11 slices=11 colors=(orange,yellow,white,white) style=metal
  normals
  material specular=0.62 shine=15 rim=0.18
}

model roof {
  cone size=7 slices=3 colors=(red,orange,yellow,white)
  normals
}
```

- `sphere size= slices= colors=(c0,c1,c2,c3) style=...`
- `torus size= slices= major= minor= colors=(...)`
- `cylinder size= slices= colors=(...)`
- `box w= h= slices= colors=(...)`
- `cone size= slices= colors=(...)`
- 颜色角色按 `[shadow, base, highlight, bright]`；缺省项回退到最后一项；颜色引用可为 palette 键或 `#rrggbb`。
- `style`：`smooth`（默认）、`metal`、`dielectric`、`giant`、`earth`、`rock`。
- 形状生成器自带法线贴图；`normals` 对 slices/carve 生效。

### 5.4 层级绑定 `rig`

```text
model torso { box w=5 h=5 slices=4 colors=(ink,steel,steel,white) normals }
model head  { sphere size=5 slices=5 colors=(orange,yellow,white,white) style=metal normals }

rig bot {
  part body model=torso offset=(0,0,0) pivot=(0,0) yaw=0
  part cap  model=head  parent=body offset=(0,0,4) pivot=(0,0) yaw="t*2"
}
```

- `rig <name> { part ... }`：把多个已定义 `model` 组装成层级绑定体（每个 part 是一个 `SliceStack`）。
- `part <name> model=<model> [parent=<part>] offset=(x,y,z) pivot=(px,py) yaw=<expr|number>`：
  - `parent` 必须是**前面已声明**的 part 名（父先于子）；省略表示根部件。
  - `offset` 是该 part 枢轴点相对父坐标系的附着位置（世界单位）；根部件相对 rig 原点。
  - `pivot` 是枢轴在 part 自身局部坐标中的位置（绕竖直轴旋转）。
  - `yaw` 是 part 自身偏航表达式（可用 `t`/`tick`）；最终朝向 = `父朝向 + yaw`，并随 `OrbitCamera` 的 `camera yaw` 一起转动。
- 场景中用 `entity <name> rig=<rig> at=(...) ...` 放置（仅 `space=2.5d/3d`；2D 不支持 rig 实体）。
- 实体的 `material` / `material_ref` / 内联材质字段会整体覆盖 rig 各 part 的材质；`scale/spacing/shadow/outline/lit/sort_bias` 与普通切片实体一致。
- 每个实体持有 rig 的独立克隆（各自的 `yaw` 动画状态互不干扰）。

## 6. 动画片段 `clip`

```text
clip slime_hop {
  frames slime_a slime_b slime_c
  durations 0.22 0.10 0.15
  loop loop
}
```

- `frames <ident>...`：所有帧必须都是 sprite（→ 2D 帧动画 / billboard clip）或都是 model（→ 3D 切片帧动画）；不能混用。
- `durations`：与帧数一一对应，必须 > 0。
- `loop`：`loop` / `once` / `pingpong`，对应引擎 `LOOP_LOOP / LOOP_ONCE / LOOP_PINGPONG`。
- 采样使用确定性 `frame_at(time, durations, loop_mode)`。

## 7. 场景 `scene`

```text
scene harbor 320x180 space=2.5d {
  camera oblique origin=160,112 elevation=0.62 zoom=1 target=0,0
  light dir=(-0.42,-0.25,0.85) ambient=0.42

  backdrop gradient from=navy to=orange
  backdrop stars count=36 seed=5 y_max=48 color=ice
  layer far parallax=0.3 {
    backdrop glow cx="40+t*7" cy=50 rx=30 ry=9 color=plum alpha=95
  }

  entity cottage model=cottage at=(-96,-8,0) scale=3 spacing=0.85 shadow=8
  entity hero clip=hero_walk at=(14,14,0) scale=3 shadow=7 lit=false
  track hero events { 0 "WALK" 1 1 "STEP" 2 }
}
```

- 头部：`scene <name> <W>x<H> space=2d|2.5d|3d { ... }`（尺寸也可写两个整数）。
- 可选艺术输出字段：`profile=legacy|indexed|indexed_dither|rgb565`、`palette=<name>`、`color_budget=1..256`、`quantization=none|palette|palette_bayer4|rgb(r,g,b)`。缺省为 `legacy + none`，保持旧 RGBA 行为与黄金哈希不变。
- 一个 `.pxs` 源文件可包含**多个 `scene`**（至少一个）；顶层 `palette / art / sprite / model / rig / clip / material` 资产在所有场景间共享复用。`pf.dsl.load` 默认加载第 0 个场景，`pf.dsl.load(source, { sceneIndex })` 按 0-based 索引加载任意场景，`pf.dsl.sceneCount(source)` 返回场景数量。
- 场景语句用换行分隔；顺序即绘制顺序（`backdrop`/`layer` 先绘制，随后按空间模式绘制实体）。

### 7.1 场景参数与 UI 元数据 `params`

```text
scene demo 320x180 space=2d {
  params {
    number mass = 1.0 min=0.4 max=1.8 step=0.05
    enum mode = calm values=(calm,storm)
    bool enabled = true
  }
}
```

- 每个场景最多一个 `params` 块；每条参数声明独占一行。参数名在场景内唯一，且不得使用保留名 `t`、`tick`、`pi`。
- `number <name> = <default> [min=<n>] [max=<n>] [step=<n>]`：默认值可为数值、带引号表达式或**前面已声明**的参数名/表达式。`min`、`max`、`step` 必须有限，`min <= max`，`step > 0`；默认值必须在范围内。`step` 是 UI 步进提示，`setParams` 不会自动吸附或取整。
- `enum <name> = <member> values=(v0,v1,...)`：至少一个成员、成员不得重复，默认成员必须在列表内。
- `bool <name> = true|false`：默认值与 JS 更新值都使用布尔值。
- 参数可在场景表达式中按名称引用；数值参数直接参与运算，枚举与布尔在数值表达式中分别映射为选项索引与 `1/0`。内置 `t`、`tick`、`pi` 保持原语义。
- `pf.dsl.describe(handle)` 返回编译后的场景名、场景尺寸与按声明顺序排列的 typed descriptor：`number` 带 `defaultValue/min/max/step`，`enum` 带 `defaultValue/values`，`bool` 带布尔 `defaultValue`。宿主据此生成滑块、下拉框与复选框，不应自行解析 `.pxs`。
- `pf.dsl.setParams(handle, values)` 按名称批量更新，并在全部更新通过类型、未知名称、枚举成员与数值范围校验后原子提交。JS 中枚举传字符串成员，布尔传 `true/false`，数值传有限 `number`；失败时抛出错误，已提交参数保持不变。

### 7.2 相机 `camera`

```text
camera orbit origin=160,112 yaw="0.12+0.38*sin(t*0.34)" elevation="0.72+0.025*sin(t*0.47)" zoom=1 target=0,4
camera oblique origin=160,112 elevation=0.62 zoom=1 target=0,0
```

- 模式词（可选）：`orbit` / `oblique` / `flat` / `iso`（都使用同一套正交 `OrbitCamera` 投影；模式词用于语义标注/默认值）。
- 字段：`origin=x,y`（屏幕原点）、`target=x,y`（世界目标）、`yaw`（绕垂直轴）、`elevation`（地面垂直压扁，0.6~0.8 为典型 3/4 俯视）、`zoom`（地面 x/y 世界单位→像素；`z` 与切片层抬升保持像素高度单位，不随 `zoom` 缩放）。
- `yaw` / `elevation` / `zoom` / `origin` / `target` 都接受表达式（可用 `t` / `tick` 驱动转台/推拉）。
- 投影：`x = origin_x + rx*zoom`、`y = origin_y + ry*elevation*zoom - wz`（`rx/ry` 为 `target` 平移并按 `yaw` 旋转后的世界 x/y）。画家深度主键是 `ry`（朝向视者的世界 y 分量），同一主键时按世界 `z` 次级排序（`z` 大者后画/在上）。
- **`2d` 场景忽略 camera**：实体 `x/y` 是屏幕像素坐标。`2.5d` / `3d` 场景使用 camera 投影整个世界。

### 7.3 灯光 `light`

```text
light dir=(-0.42,-0.25,0.85) ambient=0.42
```

- `dir=(x,y,z)`（指向光源的方向，内部归一化）或 `x=/y=/z=`；`ambient` 为未受光面的亮度下限。
- `Stage` 在构建时归一化光方向（零向量回退 `(0,0,1)`）；光照、透射与阴影偏移只依赖归一化方向，因此把 `dir` 整体缩放不改变像素输出。
- 用于 `lit=true` 的切片实体：法线随 yaw 旋转后做 Lambert 光照，叠加 `StackMaterial` 的 specular / rim / bands 与 emissive。

### 7.4 背景操作 `backdrop`

每条 `backdrop <op> key=...` 按源码顺序绘制到帧缓冲；所有坐标/尺寸/相位参数都可写数值或带引号表达式（`t` / `tick`）。

| op | 字段 | 说明 |
|---|---|---|
| `gradient` | `[ramp=<name>] [from= to=] [colors=(c1,c2,...)] [x= y= w= h=] [alpha=]` | 竖向渐变；`ramp` 使用所选 palette 的命名色阶，也可用两色 `from/to` 或多色 `colors=(...)`；`ramp` 与 `colors/from/to` 互斥；缺省铺满整个场景 |
| `stars` | `[count=48] [seed=0] [y_max=40%H] [speed=0] [color=white]` | 确定性伪随机星点，按 `lt*speed` 水平循环滚动、闪烁 |
| `glow` | `cx= cy= rx= ry= color= [alpha=255]` | 6 层同心椭圆像素光晕 |
| `ellipse` | `cx= cy= rx= ry= color= [alpha=255]` | 填充椭圆 |
| `rect` | `x= y= w= h= color= [alpha=255]` | 填充矩形 |
| `line` | `x= y= x2= y2= color= [alpha=255] [thick=1]` | Bresenham 线 |
| `polygon` | `points=(x, y, x, y, ...) color= [alpha=255]` | even-odd 扫描线填充多边形 |
| `text` | `x= y= text="..." color= [alpha=255] [scale=1]` | 5×7 位图字体 |
| `event_text` | `x= y= color= [alpha=255] [scale=1]` | 绘制当前帧的 track 事件名（无事件显示 `--`） |
| `pattern` | `kind=checker\|stripes\|brick x= y= w= h= color= color2= [alpha=255] [scale=8] [speed=0]` | 程序化瓦片填充（`scale`=瓦片像素尺寸，`speed`=像素/秒偏移） |
| `clouds` | `[x= y= w= h=] color= [color2=] [count=5] [seed=0] [speed=0] [amp=8] [scale=14] [alpha=255]` | 程序化滚动云带：正弦叠加轮廓 + 确定性抖动，`speed` 水平滚动，`amp/scale` 控制起伏与厚度，`color2` 为云底阴影色 |
| `water` | `[x= y= w= h=] color= [color2=] [speed=0] [amp=2] [step=6] [seed=0] [alpha=255]` | 程序化像素水面：竖向渐变底色 + 正弦波纹高光行 + 少量闪烁，`color2` 为高光色，`step` 为波纹行距 |
| `rain` | `[x= y= w= h=] color= [count=90] [speed=90] [amp=18] [step=3] [seed=0] [alpha=180]` | 确定性雨滴：按 seed/hash 分布，`speed` 下落速度，`amp` 风向漂移，`step` 雨丝长度 |
| `snow` | `[x= y= w= h=] color= [count=70] [speed=18] [amp=0] [step=1] [seed=0] [alpha=220]` | 确定性飘雪：正弦摆动下落，`speed` 下落速度，`amp` 横向漂移，`step>1` 画成小圆点 |

颜色可以引用 palette 键或 `#rrggbb`。`alpha` 为 0..255。

### 7.5 视差层 `layer`

```text
layer far parallax=0.3 {
  backdrop glow cx="40+t*7" cy=50 rx=30 ry=9 color=plum alpha=95
}
```

- `layer <name> parallax=<number> { backdrop ... }`：层内所有 `backdrop` 操作的时间变量被缩放为 `t * parallax`（因此表达式/滚动/闪烁随视差速度变化）；静态操作不受影响。
- 层在源码出现位置绘制；`backdrop` 与 `layer` 共用同一有序绘制队列。

### 7.6 实体 `entity`

```text
entity plinth model=plinth at=(0,4,0) scale=2 spacing=1 sort_bias=-10000 shadow=0 outline=false
entity gold0 model=gold_orb at=(-48,-22,4.5) scale=2 spacing=0.82 shadow=10 specular=0.55 shine=12 rim=0.18 bands=0
entity hero clip=hero_walk at=(14,14,0) scale=3 shadow=7 lit=false
```

字段：

- 引用：`model=<name>`（切片模型）、`sprite=<name>`（billboard 单帧）、`clip=<name>`（sprite clip → billboard 动画，或 model clip → 切片帧动画）、`rig=<name>`（层级绑定切片体，2.5D/3D）、`art=<name>`（组合式 Indexed Art，仅 2D；与其它引用互斥）。
- Art 矩形：`size=(w,h)` 指定 2D 输出尺寸；`profile=16|32|64` 选择 palette tier，`variant` 与 `seed` 是确定性输入。完整契约见 [§2.1](#21-组合式-indexed-art-资产-art)。
- 坐标：`at=(x,y[,z])`、`at=(x=..., y=..., z=...)`，或独立 `x= y= z=`；均为表达式/数值。
- 变换：`yaw= pitch= roll= sway_x= sway_phase=`（表达式）；`pitch/roll` 仅对切片模型生效（逐片倾斜），billboard 用 `sway_x*sin(sway_phase)*scale` 水平摆动。
- 缩放：`scale=`（表达式，取整后 ≥1）、`spacing=`（切片逐层抬升，2D 忽略）。
- 阴影：`shadow=<半径>`（世界像素单位，随 `zoom` 投影）、`shadow_alpha=0..255`；2.5D/3D 下在实体 base 高度绘制两层投影椭圆（在实体之前绘制）。偏移沿归一化光方向的落地投影 `(-n.x/n.z, -n.y/n.z)`，因此只取决于光方向而非向量长度。
- 层级：`sort_bias=<数>` 加到画家深度主键（`ry`）上；地面/台座用很大负值（如 `-10000`）保证先绘制。主键相同时按世界 `z` 次级排序，`z` 大者后画/在上；同主键同 `z` 时保持声明顺序（稳定排序）。
- 光照/描边：`lit=true|false`、`outline=true|false`（`outlined` 同义）、`outline_color=<color>`。实体级 `outline_color` 在 2D/2.5D/3D 均生效；3D 实体未指定时回退场景默认 ink 色。
- 2D 额外：`flip_x=true|false`；2D 的 `x,y` 是 sprite 左上角屏幕坐标；`lit/shadow/pitch` 不使用。

空间模式：
- **`space=2d`**：实体必须是 `art`、`sprite` 或 sprite `clip`；屏幕空间按声明顺序绘制；`outline` 使用 1px 外描边并合成。
- **`space=2.5d`**：斜视/顶视/iso `Stage`：切片模型与 billboard 精灵共享世界坐标、画家深度排序、投影阴影；billboard 以投影落地点为底部中心、像素朝向屏幕。
- **`space=3d`**：同样的 `Stage`，通常配合 `camera orbit` 转台 + `StackMaterial` 光照。

### 7.7 时间线事件 `track`

```text
track hero events { 0 "WALK" 1 1 "STEP" 2 }
```

- `track <entity> events { <frame> "<name>" <value> ... }`：为某实体的当前 clip 帧绑定事件；`frame` 为 clip 帧索引，`value` 为整数负载。
- 事件是**无状态**求值的：任意时刻 `time` 先按 `frame_at(time, durations, loop_mode)` 得到实体当前帧，再激活该帧上的事件；`event_text` 背景操作绘制当前激活事件名（多个 track 时最后一个生效）。
- 引擎级有状态事件队列/回调仍由 `timeline.mbt` 的 `Timeline` / `AnimTrack` 提供；`.pxs` v0 的 `track` 是声明式、可随机访问 time 的帧事件视图。

### 7.8 表达式

实体/相机/背景中需要动态值的参数可以写成带引号的表达式字符串，或直接数值：

- 字面量/常量：数字、`pi`；
- 变量：`t`（秒，Double）、`tick`（60Hz 整数 tick，`floor(t*60)`）；
- 运算：`+ - * /` 与括号（优先级 `* /` > `+ -`，支持一元 `+ -`）；
- 函数：`sin cos tan abs floor sqrt min max clamp(x,lo,hi) pow(x,y)`；
- 除零求值为 0；未知变量/函数在解析时给出带位置错误。

例：`"0.12 + 0.38 * sin(t * 0.34)"`、`"146 + 42 * sin(t * 0.8)"`、`"107 - abs(sin(t * 3.0)) * 11"`。

### 7.9 物理 `physics` 块

```text
physics {
  gravity=120
  bounds=(-56,56,-38,38,0,92)
  ball entity=b0 radius=8 restitution=0.82 velocity=(18,12,6)
  ball entity=b1 radius=8 restitution=0.82 velocity=(-16,10,12)
}
```

- 仅 `space=2.5d` / `space=3d` 场景可用；每个场景最多一个 `physics` 块。
- `gravity=<number>`（默认 120，必须 ≥ 0）；`bounds=(xmin,xmax,ymin,ymax,zmin,zmax)`（默认 `(-60,60,-40,40,0,90)`，每轴 min < max）。
- `ball entity=<entity> radius=<r> restitution=<e> velocity=(vx,vy,vz)`：
  - 目标 entity 必须存在且为 2.5D/3D 实体；同一个实体只能声明一次。
  - 初始球心坐标取该实体 `at=(x,y,z)` 的表达式在 `t=0` 的值；初始速度在编译期求值。
  - `radius` 为世界单位碰撞半径（必须 > 0），`restitution` 为 0..1 回弹系数（超出会被夹取）。
  - 等质量 3D 球体：重力、与 6 面边界弹性碰撞、球-球分离与法向冲量（`PhysicsWorld`）。
- 固定步长 `dt = 1/60s`；每个已加载场景句柄的物理状态独立。物理按绝对时间从初始状态重放固定步，rewind 会重置并重放，而不是保留旧状态；同一绝对时间与参数得到确定结果。
- 物理实体在 `Stage` 中的位置每帧被写为 `(ball.x, ball.y, ball.z - radius*0.85)`；实体的 `yaw/pitch/roll/scale/spacing/sway/shadow/lit/材质` 仍照常由表达式求值；实体的 `x/y/z` 表达式仅用于确定初始球心。

### 7.10 粒子 `particle` 块

```text
particle fireflies {
  count=24
  seed=5
  life=2.4
  origin=(160,124)
  spawn=(72,18,0)
  velocity=(0,-3,0)
  spread=(8,7,0)
  gravity=(0,0,0)
  size=1
  halo=4
  color=yellow
  color2=lime
  alpha=210
  layer=front
}
```

- 场景级粒子发射器（`space=2d / 2.5d / 3d` 均可用）。粒子是**无状态闭式循环**：每个粒子 `i` 用确定性 hash 选相位（`age = (t + phase*life) mod life`）、出生抖动、速度抖动；任意时间 `t` 独立求值，同一时间重复渲染一致。
- 字段：
  - `count=1..4096`、`seed=<int>`、`life=<秒, >0>`、`size=1..64`（>1 时画成以投影点为中心的方块）、`halo=<像素 0..>`（>0 时叠加径向像素光晕）；
  - `origin=(x,y[,z])`：发射器中心（表达式，可用 `t/tick`）；2D 下是屏幕像素坐标，2.5D/3D 下是世界坐标并经当前 `OrbitCamera` 投影；
  - `spawn=(rx,ry,rz)` / `radius=(...)`：出生位置在 ±spawn 内确定性抖动；
  - `velocity=(vx,vy,vz)`、`spread=(sx,sy,sz)`：基础速度与确定性抖动范围；
  - `gravity=(ax,ay,az)`：恒定加速度（平抛/浮力/风）；
  - `color=` / `color2=`：随生命周期 `u` 从初色渐变到终色；`alpha=<0..255 表达式>`（再乘以 `sin(pi*u)` 淡入淡出）；
  - `layer=front|back`（默认 `front`）：`back` 层在实体之前绘制（可被实体遮挡），`front` 层在实体之后绘制。
- 位置公式：`pos = origin + spawn_jitter + (velocity + spread_jitter)*age + 0.5*gravity*age²`。

### 7.11 屏幕后期 `effect` 块

```text
effect {
  vignette=42
  scanlines=8
  tint=orange
  tint_alpha=30
}
```

- 每个场景最多一个 `effect` 块，在场景所有内容（含 front 粒子）绘制完成后逐像素应用。
- 字段均为表达式（可用 `t` 做呼吸/闪烁）：
  - `vignette=<0..255>`：径向暗角，按椭圆归一化半径 `r²=nx²+ny²`，从 `r²>0.35` 开始向外暗化，最大暗化 85%；
  - `scanlines=<0..255>`：隔行扫描线，奇数行按比例暗化（最大 55%）；
  - `tint=<color>` + `tint_alpha=<0..255>`：全屏向指定颜色混合；
- 保持原像素 alpha 不变；`alpha=0` 的像素跳过。

### 7.12 Indexed 输出 profile

```text
scene keyframe 256x224 space=2.5d
  profile=indexed_dither palette=journey color_budget=32 quantization=palette_bayer4 {
  backdrop gradient ramp=sky
  ...
}
```

- `legacy`：缺省值，不做最终量化，保持旧 RGBA 行为。
- `indexed`：渲染完成后映射到所选 palette；`indexed_dither` 使用确定性 Bayer4 抖动。
- `rgb565`：每通道 5/6/5 bit 量化，适合作为复古真彩输出路径。
- `color_budget` 是最终非透明像素唯一 RGB 的上限；`indexed` 的 palette 唯一颜色数不能超过该值。
- 量化严格发生在 `effect` 之后，因此 tint、vignette、scanline 也受最终颜色预算约束。
- 量化后 `pf.dsl.pixels(handle)` 仍返回兼容 RGBA 视图；`pf.dsl.indices(handle)` 返回 packed 4/8bpp 索引，`pf.dsl.palette(handle)` / `pf.dsl.paletteCount(handle)` 返回活动调色板，`pf.dsl.uniqueColors(handle)` 返回最终唯一 RGBA 数。`indices` 的位宽由活动调色板规模决定：1..16 色为 4bpp，17..256 色为 8bpp。
- `legacy` 没有 indexed 输出：`paletteCount` / `uniqueColors` 为 0，`palette` 为空；不要把 `indices` 当作 legacy 帧数据。所有 getter 返回借用视图，下一次渲染或 wasm memory 增长后需重新获取。

### 7.13 跨文件资产库 `library` / `import`

资产库文件以 `library <name>` 开头，只包含顶层 `palette / art / sprite / material / model / rig / clip`，不包含 `scene`：

```text
// assets/common.pxs
library common
palette theme { ink #1a1c2c cyan #41a6f6 white #f4f4f4 }
model orb {
  sphere size=7 slices=7 colors=(cyan,cyan,white,white)
  normals
}
```

场景文件声明 `import <name>`，随后即可引用库中的资产：

```text
// scene.pxs
import common
scene demo 160x120 space=3d {
  camera orbit origin=80,86 yaw="t*0.4" elevation=0.7 zoom=1 target=0,0
  light dir=(-0.4,-0.3,0.86) ambient=0.45
  backdrop gradient from=ink to=ink
  entity orb model=orb at=(0,0,8) scale=2 spacing=0.8 outline=true
}
```

- 宿主先用 `pf.dsl.loadLibrary(source)` 编译库，得到 1..32 库句柄；再用 `pf.dsl.load(source, { library })` 或 `pf.dsl.load(source, { libraries, sceneIndex })` 编译场景。依赖库必须先加载；`loadLibrary(source, { libraries })` 可注入已加载的嵌套依赖。
- `import` 名称必须与库句柄的 `library <name>` 完全一致；未提供库或名称不匹配会给出 `line:col` 诊断。
- 库资产在场景编译时复制引用到当前 Compiler；场景可继续声明本地资产。导入资产与本地资产共用命名空间，重名会报错。`art` 资产同样参与库快照与导入，按 document-wide 名称 / origin 校验，菱形依赖按资产身份去重。
- 支持嵌套导入：依赖库必须已经加载，新库编译时把依赖 flatten 为自身快照。循环与前向引用由加载顺序排除；自导入会报错。

```text
// assets/leaf.pxs
library leaf
import common
model bloom {
  sphere size=8 slices=8 colors=(cyan,cyan,white,white)
  normals
}
```

公共 API 调用（承接已经通过 `loadPixelFoundry()` 初始化的 `pf`）：

```js
const common = pf.dsl.loadLibrary(commonSource);
const leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
const scene = pf.dsl.load(sceneSource, { libraries: [leaf] });
```

### 7.14 闭集生成器 `generator`

`generator` 是场景内的全屏生成入口。操作名、字段名与字段类型构成闭集；未知操作、未知字段、缺失必填字段或类型不匹配都会在加载时产生 `line:col` 诊断。字段值使用 typed literal 或场景参数引用，不是任意表达式。

```text
scene blackhole 320x180 space=2d {
  params {
    number mass = 1.0 min=0.4 max=1.8 step=0.05
    number spin = 0.6 min=-1 max=1 step=0.05
    number seed = 17 min=0 max=9999 step=1
  }
  generator blackhole {
    mass = mass
    spin = spin
    seed = seed
  }
}
```

当前契约中的操作与字段：

| 文件 / 族 | 操作 | 字段 |
|---|---|---|
| `demo/scenes/labs.pxs` | `turntable`、`slice_lab`、`sprite_tokens`、`four_view_forge`、`rig_lab`、`palette_blend`、`pattern_lab`、`snapshot_lab`、`timeline_lab`、`math_graphics`、`field_kit`、`warp_graph`、`curve_core`、`sdf_atlas`、`slice_pbr`、`transmittance`、`fourier_contour`、`grammar_turtle`、`grid_laplacian`、`projective_geometry`、`fractal_flames`、`pixel_hq` | 均为 `seed: number`、`speed: number` |
| `demo/scenes/showcase_native.pxs` | `showcase_studio`、`showcase_gallery`、`showcase_orrery`、`showcase_physics`、`showcase_atmosphere`、`showcase_solar`、`showcase_city` | 均为 `speed: number`、`phase: number` |
| `demo/scenes/3d_blackhole.pxs`；Showcase 黑色黑洞场景复用 | `blackhole` | `mass: number`、`spin: number`、`seed: number` |
| `demo/scenes/creature_foundry.pxs` | `creature_lab` | `view`、`creature`、`clip`、`action`、`effect`、`yaw`、`style`、`tones`、`status`、`status_intensity`、`seed`，按 `view` 取适用字段 |
| `demo/scenes/vfx_foundry.pxs` | `vfx_gallery` | `category`、`page`、`selected`、`seed`、`clarity` |
| `demo/scenes/vfx_foundry.pxs` | `vfx_inspector` | `effect`、`seed` |

`showcase_*` 操作是原生 Showcase 卡片族保留冻结原生像素的闭集路径，`speed` 缩放时间、`phase` 增加时间偏移。`3d_material_matrix/3d_solar/3d_atmosphere/3d_city/3d_rotunda.pxs` 仍是 DSL 画廊示例，不是像素精确的原生替代。Showcase 黑色黑洞场景复用 `blackhole`，不引入 `showcase_blackhole` 操作。

`art_sand_ruins.pxs` 不再使用 generator；Indexed Art 由 [§2.1](#21-组合式-indexed-art-资产-art) 的 typed `art` 资产与普通 2D 实体组合。`generator indexed_art` 已移除。

`creature_lab` 的字段契约：

- `view = stage|pipeline|motion|palette|action|effect`。
- `creature = traveler|fox|bird|koi|beetle|sapling|serpent|mirehopper|veilwing|gatekeeper`。
- `clip = idle|walk`；`action = strike|pounce|dive|dash|charge|seed_shot|serpent_strike|croak|wing_slash|ground_slam`；`effect = hit_spark|sword_slash|shield_block|frost_nova|lightning|fire_pillar`。
- `yaw` 为角度；`style` 为 0..7；`tones` 为 2..5；`status` 为 0..4；`status_intensity` 为 0..1；`seed` 为整数。
- `stage` / `pipeline` 使用 `creature/clip/yaw/style/tones`；`motion` 使用 `creature/style/tones`；`palette` 使用 `creature`；`action` 使用 `creature/action/yaw/style/tones/status/status_intensity`；`effect` 使用 `effect/seed`。不适用的字段不应出现。

`vfx_gallery.category` 接受 `critters/fire/water/weather/ice/lightning/arcane/holy/shadow/nature/scifi/ui/transitions/moves/melee/impacts/projectiles/status/spawn/pickups/all`；`page` 为 0-based 页号，`selected` 与 `vfx_inspector.effect` 为 0..243 的效果 id，`seed` 为整数，`clarity` 为 `0`（参考 1×）或 `1`（放大 2×）。清晰度只改变 VFX 画廊布局与 VFX 显示模式，不改变其它原生能力样例的风格。

这些 generator 是 Labs、原生 Showcase、Creature 与 VFX 的全屏集成路径。Indexed Art 已改为 typed `art` 资产与 Stage entity dispatch；类型化 `creature/vfx` 资产声明仍为后续计划。

### 7.15 时间、seed 与确定性

- `pf.dsl.render(handle, timeMs)` 接收绝对毫秒时间；表达式中的 `t = timeMs / 1000`，`tick = floor(t * 60)`。渲染器不读取墙钟。
- 确定性语义按 generator 族定义，不能假设所有操作都是纯绝对时间函数。对同一场景、同一参数与 seed，按相同渲染调用顺序会得到相同结果；参数变化只通过 `setParams` 生效，seed 是显式输入，不是隐藏随机状态。
- `particle`、背景天气、表达式动画与 VFX/Creature 纯函数帧按绝对时间随机访问；同一 seed 与时间可复现。需要逐帧变化时由宿主递增 `timeMs`。
- DSL `physics` 按固定 1/60s 步从初始状态重放绝对时间；rewind 会重放固定步，而不是保留旧物理状态，因此确定性取决于绝对时间与参数。
- Labs `timeline` 刻意保留原生顺序状态语义：向前推进的 delta 上限为 0.05s，rewind 会重置状态。原生 Showcase 与 Labs 的时间语义按各自原生路径保留。
- Labs 与七个 `showcase_*` 操作的 `speed` 缩放生成器时间；这些操作的 `phase` 增加时间偏移。演示控制器可按场景设置 `fps` / `quantize`，但量化只影响何时重绘，不改变 WASM 接收到的绝对 `timeMs`。

## 8. 错误诊断与限制

- 语法/校验错误带 `line:col: message`（1-based）；加载失败时 wasm 错误缓冲区保存诊断文本。
- 编译器会聚合独立的声明重名、导入名称与实体重名错误，每条诊断占一行；词法/语法仍 fail-first。
- 参数校验：`params` 块与参数名不得重复；保留名、非有限数值、`min > max`、非正 `step`、空/重复枚举、枚举默认值不在列表内、未知参数引用均报错。`setParams` 的批量更新先完整校验再提交。
- generator 校验：操作与字段必须属于上述闭集；字段类型、枚举成员、数值范围与 `view` 的适用组合必须合法。不要用 JS 字符串拼接或正则解析 generator 字段。
- `.pxs` 的解析、校验、编译、表达式求值与正常渲染均在 MoonBit/wasm 内完成；JS 只传递源码、读取 `describe` 元数据、调用 `setParams` 并读取帧缓冲。
- 可选 CLI preflight：`node engine/scripts/preflight.mjs --all` 递归加载库依赖，对每个 `demo/scenes/**/*.pxs` 逐场景编译、渲染并销毁句柄（支持缩进/行尾注释的 `library`/`import`），输出文件数、场景数与库数；也可传入文件路径。
- 限制：单源文件缓冲区 65536 字节；同时最多 32 个已加载场景句柄与 32 个资产库句柄；表达式按完整 AST 深度限制 128 层（含一元/左结合二元链）；slices/carve 与内置形状共用 256×256×64 分配预算；雨滴 `step` 只遍历可见行；天气 `count=0` 关闭效果；源文件可含多个 `scene`（各自独立尺寸/空间/相机/实体/物理状态，共享顶层资产）；分辨率 1..2048；仅支持上述声明式语句（无用户函数/条件/循环；跨文件资产通过 `library/import` 显式加载）。
- 分配安全：编译器累计记账上限 256 MiB，单个资产/场景生成峰值上限 128 MiB；已加载场景与资产库的常驻记账合计上限 256 MiB，销毁句柄时归还。解析缓存最多 16 项 / 2 MiB，可缓存成功或失败结果，但只复用不可变 AST；场景、Stage、相机、物理世界与帧缓冲始终重新创建。
- 安全限制：切片形状最大 `256x256x64`；背景 stars/rain/snow/clouds 数量 `0..4096`；pattern scale/thickness `1..64`；particle count `1..4096`、size `1..64`、halo `0..64`；物理球直径必须小于 bounds 最小跨度。
- 表达式函数严格检查参数个数，嵌套深度上限 128；超大维度字面量会报错而不是整数回绕。
- 顶层资产名与场景实体名必须唯一，重复声明给出 `line:col` 诊断。
- 表达式只依赖 `t` / `tick`，无隐藏时钟；同一时间重复渲染结果一致。

## 9. 公共 API 与内部 ABI 边界

公共 npm 包 `pixel-foundry` 只导出 `loadPixelFoundry`（也可默认导入）。加载结果只有 `pf.version` 与 `pf.dsl`：

- `pf.dsl.loadLibrary(source, options?)` / `destroyLibrary(handle)`；
- `pf.dsl.load(source, options?)` / `sceneCount(source)`；
- `pf.dsl.describe(handle)` / `setParams(handle, values)`；
- `pf.dsl.render(handle, timeMs)`；
- `pf.dsl.pixels(handle)` / `indices(handle)` / `palette(handle)` / `paletteCount(handle)` / `uniqueColors(handle)`；
- `pf.dsl.size(handle)` / `imageData(handle)`；
- `pf.dsl.destroy(handle)` / `error()`。

`load` 与 `loadLibrary` 源码加载失败返回 `0`，随后调用 `error()` 取得诊断；`describe`、`setParams`、getter 与 `destroy` 的句柄语义见 [使用指南](USAGE.md)。公共包不提供 `pf.raw`、`pf.memory`、`pf.creature`、`pf.vfx` 或其它 facade。

原始 WASM 由独立内部包 `pixel-foundry-wasm` 提供：`loadRawPixelFoundry()` 返回 `{ raw, memory }`。raw 导出表、指针/内存所有权与调用顺序见 [内部 ABI](INTERNAL-ABI.md)，不属于公共应用 API。
