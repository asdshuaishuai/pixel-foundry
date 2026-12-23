# Pixel Foundry `.pxs` DSL

[中文](#) · [English](DSL.en.md)

`.pxs` 是 Pixel Foundry 的专属文本 DSL：用它声明调色板、像素精灵、切片模型、材质、动画片段以及 **2D / 2.5D / 3D 场景**。解析、校验、编译、求值和正常渲染全部在 MoonBit 编写的单个 `engine/pkg/pixel_foundry.wasm` 内完成；JS 只负责把 `.pxs` 源码字节写进 wasm 缓冲区并读取 RGBA 帧缓冲，不做任何 DSL 解析或正常帧绘制（加载失败时仅绘制可见错误占位图）。

> 按任务加载 wasm、渲染场景、读取 scratch 或运行验证：[使用指南](USAGE.md)。本文件只规定 DSL 语法与 raw 导出。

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
- [`demo/scenes/3d_material_matrix.pxs`](../demo/scenes/3d_material_matrix.pxs) — 原生 `showcase_studio` 的 DSL 迁移：金属/介质 roughness 扫掠、实体级材质覆盖、清漆环与投影阴影。
- [`demo/scenes/3d_solar.pxs`](../demo/scenes/3d_solar.pxs) — 原生 `showcase_solar` 的 DSL 迁移：八行星倾角轨道、太阳/月球/土星环与粒子尘埃。
- [`demo/scenes/3d_atmosphere.pxs`](../demo/scenes/3d_atmosphere.pxs) — 原生 `showcase_atmosphere` 的 DSL 迁移：云海浮岛、树木、日落光晕与瀑布粒子。
- [`demo/scenes/3d_city.pxs`](../demo/scenes/3d_city.pxs) — 原生 `showcase_city` 的 DSL 迁移：暮色港口、梯田山城、灯塔、游船、浮岛与瀑布/萤火/灯笼粒子。
- [`demo/scenes/3d_rotunda.pxs`](../demo/scenes/3d_rotunda.pxs) — 原生 `showcase_gallery` 的 DSL 迁移：暗色柱廊圆厅、发光窗棂、透视地缝、抛光台座、悬浮玻璃球与三颗环绕自发光灯笼球。
- [`demo/scenes/indexed_profile.pxs`](../demo/scenes/indexed_profile.pxs) — indexed 输出示例：同一构图分别使用 `legacy`、`indexed_dither`（16 色）、`indexed`（32 色）与 `rgb565` profile，展示命名 ramp、palette 作用域与最终颜色预算。`indexed16_profile` / `indexed32_profile` 是场景名，不是 profile token。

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
- 场景显式写 `palette=<name>` 时，backdrop、particle、effect tint、实体与默认描边的场景直接颜色只从所选 palette 解析；找不到键会报错。sprite/model 仍按各自资产规则编译，不会被 scene palette 自动重着色。
- palette 可定义命名 ramp，供渐变或后续材质色阶使用：

```text
palette journey {
  ink #101426  night #1b1f3a  plum #3d3a63  sand #d98b6a  sun #ffd58a
  ramp sky = (ink, night, plum, sand, sun)
}
```

`ramp` 至少需要两个 stop，只能引用同一 palette 内的颜色键；旧写法 `ramp #rrggbb` 仍可作为普通颜色键解析。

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
- 一个 `.pxs` 源文件可包含**多个 `scene`**（至少一个）；顶层 `palette / sprite / model / rig / clip / material` 资产在所有场景间共享复用。`pf_dsl_load` 默认加载第 0 个场景，`pf_dsl_load_at(len, scene_index, w, h)` 按 0-based 索引加载任意场景，`pf_dsl_scene_count(len)` 返回场景数量。
- 场景语句用换行分隔；顺序即绘制顺序（`backdrop`/`layer` 先绘制，随后按空间模式绘制实体）。

### 7.1 相机 `camera`

```text
camera orbit origin=160,112 yaw="0.12+0.38*sin(t*0.34)" elevation="0.72+0.025*sin(t*0.47)" zoom=1 target=0,4
camera oblique origin=160,112 elevation=0.62 zoom=1 target=0,0
```

- 模式词（可选）：`orbit` / `oblique` / `flat` / `iso`（都使用同一套正交 `OrbitCamera` 投影；模式词用于语义标注/默认值）。
- 字段：`origin=x,y`（屏幕原点）、`target=x,y`（世界目标）、`yaw`（绕垂直轴）、`elevation`（地面垂直压扁，0.6~0.8 为典型 3/4 俯视）、`zoom`（地面 x/y 世界单位→像素；`z` 与切片层抬升保持像素高度单位，不随 `zoom` 缩放）。
- `yaw` / `elevation` / `zoom` / `origin` / `target` 都接受表达式（可用 `t` / `tick` 驱动转台/推拉）。
- 投影：`x = origin_x + rx*zoom`、`y = origin_y + ry*elevation*zoom - wz`（`rx/ry` 为 `target` 平移并按 `yaw` 旋转后的世界 x/y）。画家深度主键是 `ry`（朝向视者的世界 y 分量），同一主键时按世界 `z` 次级排序（`z` 大者后画/在上）。
- **`2d` 场景忽略 camera**：实体 `x/y` 是屏幕像素坐标。`2.5d` / `3d` 场景使用 camera 投影整个世界。

### 7.2 灯光 `light`

```text
light dir=(-0.42,-0.25,0.85) ambient=0.42
```

- `dir=(x,y,z)`（指向光源的方向，内部归一化）或 `x=/y=/z=`；`ambient` 为未受光面的亮度下限。
- `Stage` 在构建时归一化光方向（零向量回退 `(0,0,1)`）；光照、透射与阴影偏移只依赖归一化方向，因此把 `dir` 整体缩放不改变像素输出。
- 用于 `lit=true` 的切片实体：法线随 yaw 旋转后做 Lambert 光照，叠加 `StackMaterial` 的 specular / rim / bands 与 emissive。

### 7.3 背景操作 `backdrop`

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

### 7.4 视差层 `layer`

```text
layer far parallax=0.3 {
  backdrop glow cx="40+t*7" cy=50 rx=30 ry=9 color=plum alpha=95
}
```

- `layer <name> parallax=<number> { backdrop ... }`：层内所有 `backdrop` 操作的时间变量被缩放为 `t * parallax`（因此表达式/滚动/闪烁随视差速度变化）；静态操作不受影响。
- 层在源码出现位置绘制；`backdrop` 与 `layer` 共用同一有序绘制队列。

### 7.5 实体 `entity`

```text
entity plinth model=plinth at=(0,4,0) scale=2 spacing=1 sort_bias=-10000 shadow=0 outline=false
entity gold0 model=gold_orb at=(-48,-22,4.5) scale=2 spacing=0.82 shadow=10 specular=0.55 shine=12 rim=0.18 bands=0
entity hero clip=hero_walk at=(14,14,0) scale=3 shadow=7 lit=false
```

字段：

- 引用：`model=<name>`（切片模型）、`sprite=<name>`（billboard 单帧）、`clip=<name>`（sprite clip → billboard 动画，或 model clip → 切片帧动画）、`rig=<name>`（层级绑定切片体，2.5D/3D）。
- 坐标：`at=(x,y[,z])`、`at=(x=..., y=..., z=...)`，或独立 `x= y= z=`；均为表达式/数值。
- 变换：`yaw= pitch= roll= sway_x= sway_phase=`（表达式）；`pitch/roll` 仅对切片模型生效（逐片倾斜），billboard 用 `sway_x*sin(sway_phase)*scale` 水平摆动。
- 缩放：`scale=`（表达式，取整后 ≥1）、`spacing=`（切片逐层抬升，2D 忽略）。
- 阴影：`shadow=<半径>`（世界像素单位，随 `zoom` 投影）、`shadow_alpha=0..255`；2.5D/3D 下在实体 base 高度绘制两层投影椭圆（在实体之前绘制）。偏移沿归一化光方向的落地投影 `(-n.x/n.z, -n.y/n.z)`，因此只取决于光方向而非向量长度。
- 层级：`sort_bias=<数>` 加到画家深度主键（`ry`）上；地面/台座用很大负值（如 `-10000`）保证先绘制。主键相同时按世界 `z` 次级排序，`z` 大者后画/在上；同主键同 `z` 时保持声明顺序（稳定排序）。
- 光照/描边：`lit=true|false`、`outline=true|false`（`outlined` 同义）、`outline_color=<color>`。实体级 `outline_color` 在 2D/2.5D/3D 均生效；3D 实体未指定时回退场景默认 ink 色。
- 2D 额外：`flip_x=true|false`；2D 的 `x,y` 是 sprite 左上角屏幕坐标；`lit/shadow/pitch` 不使用。

空间模式：
- **`space=2d`**：实体必须是 `sprite` 或 sprite `clip`；屏幕空间按声明顺序绘制；`outline` 使用 1px 外描边并合成。
- **`space=2.5d`**：斜视/顶视/iso `Stage`：切片模型与 billboard 精灵共享世界坐标、画家深度排序、投影阴影；billboard 以投影落地点为底部中心、像素朝向屏幕。
- **`space=3d`**：同样的 `Stage`，通常配合 `camera orbit` 转台 + `StackMaterial` 光照。

### 7.6 时间线事件 `track`

```text
track hero events { 0 "WALK" 1 1 "STEP" 2 }
```

- `track <entity> events { <frame> "<name>" <value> ... }`：为某实体的当前 clip 帧绑定事件；`frame` 为 clip 帧索引，`value` 为整数负载。
- 事件是**无状态**求值的：任意时刻 `time` 先按 `frame_at(time, durations, loop_mode)` 得到实体当前帧，再激活该帧上的事件；`event_text` 背景操作绘制当前激活事件名（多个 track 时最后一个生效）。
- 引擎级有状态事件队列/回调仍由 `timeline.mbt` 的 `Timeline` / `AnimTrack` 提供；`.pxs` v0 的 `track` 是声明式、可随机访问 time 的帧事件视图。

### 7.7 表达式

实体/相机/背景中需要动态值的参数可以写成带引号的表达式字符串，或直接数值：

- 字面量/常量：数字、`pi`；
- 变量：`t`（秒，Double）、`tick`（60Hz 整数 tick，`floor(t*60)`）；
- 运算：`+ - * /` 与括号（优先级 `* /` > `+ -`，支持一元 `+ -`）；
- 函数：`sin cos tan abs floor sqrt min max clamp(x,lo,hi) pow(x,y)`；
- 除零求值为 0；未知变量/函数在解析时给出带位置错误。

例：`"0.12 + 0.38 * sin(t * 0.34)"`、`"146 + 42 * sin(t * 0.8)"`、`"107 - abs(sin(t * 3.0)) * 11"`。

### 7.8 物理 `physics` 块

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
- 固定步长 `dt = 1/60s`；每个已加载场景句柄的物理状态独立：
  - 第一次渲染先预演 120 tick（2 秒），让首帧就有运动；
  - 后续 `pf_dsl_render(handle, time_ms)` 按时间差推进固定步，单次最多推进 8 步（时间差上限 0.1s）；
  - 同一时间重复渲染不再推进；渲染按绝对时间先后顺序调用时结果确定。
- 物理实体在 `Stage` 中的位置每帧被写为 `(ball.x, ball.y, ball.z - radius*0.85)`；实体的 `yaw/pitch/roll/scale/spacing/sway/shadow/lit/材质` 仍照常由表达式求值；实体的 `x/y/z` 表达式仅用于确定初始球心。

### 7.9 粒子 `particle` 块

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

### 7.10 屏幕后期 `effect` 块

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

### 7.11 Indexed 输出 profile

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
- 量化后 `pf_dsl_pixels()` 仍返回兼容 RGBA 视图；`pf_dsl_indices()` 返回 packed 4/8bpp 索引，`pf_dsl_palette()` / `pf_dsl_palette_count()` 返回活动调色板，`pf_dsl_unique_colors()` 返回最终唯一 RGBA 数。
- legacy 或无效 handle 的 indexed 查询返回空/0。

### 7.12 跨文件资产库 `library` / `import`

资产库文件以 `library <name>` 开头，只包含顶层 `palette / sprite / material / model / rig / clip`，不包含 `scene`：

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

- 宿主先用 `pf_dsl_library_load(len)` 编译库，得到 1..32 库句柄；再用 `pf_dsl_load_with_library` / `pf_dsl_load_at_with_library` 编译场景。
- `import` 名称必须与库句柄的 `library <name>` 完全一致；未提供库或名称不匹配会给出 `line:col` 诊断。
- 库资产在场景编译时复制引用到当前 Compiler；场景可继续声明本地资产。导入资产与本地资产共用命名空间，重名会报错。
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

高层门面调用（承接已经通过 `loadPixelFoundry()` 初始化的 `pf`）：

```js
const common = pf.dsl.loadLibrary(commonSource);
const leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
const scene = pf.dsl.load(sceneSource, { libraries: [leaf] });
```

## 8. 错误诊断与限制

- 语法/校验错误带 `line:col: message`（1-based）；加载失败时 wasm 错误缓冲区保存诊断文本。
- 编译器会聚合独立的声明重名、导入名称与实体重名错误，每条诊断占一行；词法/语法仍 fail-first。
- 可选 CLI preflight：`node engine/scripts/preflight.mjs --all` 递归加载库依赖，对每个 `demo/scenes/**/*.pxs` 逐场景编译、渲染并销毁句柄（支持缩进/行尾注释的 `library`/`import`），输出文件数、场景数与库数；也可传入文件路径。
- 限制：单源文件缓冲区 65536 字节；同时最多 32 个已加载场景句柄与 32 个资产库句柄；表达式按完整 AST 深度限制 128 层（含一元/左结合二元链）；slices/carve 与内置形状共用 256×256×64 分配预算；雨滴 `step` 只遍历可见行；天气 `count=0` 关闭效果；源文件可含多个 `scene`（各自独立尺寸/空间/相机/实体/物理状态，共享顶层资产）；分辨率 1..2048；仅支持上述声明式语句（无用户函数/条件/循环；跨文件资产通过 `library/import` 显式加载）。
- 分配安全：编译器累计记账上限 256 MiB，单个资产/场景生成峰值上限 128 MiB；已加载场景与资产库的常驻记账合计上限 256 MiB，销毁句柄时归还。解析缓存最多 16 项 / 2 MiB，可缓存成功或失败结果，但只复用不可变 AST；场景、Stage、相机、物理世界与帧缓冲始终重新创建。
- 安全限制：切片形状最大 `256x256x64`；背景 stars/rain/snow/clouds 数量 `0..4096`；pattern scale/thickness `1..64`；particle count `1..4096`、size `1..64`、halo `0..64`；物理球直径必须小于 bounds 最小跨度。
- 表达式函数严格检查参数个数，嵌套深度上限 128；超大维度字面量会报错而不是整数回绕。
- 顶层资产名与场景实体名必须唯一，重复声明给出 `line:col` 诊断。
- 表达式只依赖 `t` / `tick`，无隐藏时钟；同一时间重复渲染结果一致。

## 9. WASM 导出与调用顺序

最终引擎产物是单个自包含 `engine/pkg/pixel_foundry.wasm`（零 import，导出 `memory`）：

| 导出 | 说明 |
|---|---|
| `pf_dsl_buffer() -> i32` | 指向 65536 字节 UTF-8 源输入缓冲区的指针 |
| `pf_dsl_buffer_cap() -> i32` | 输入缓冲区容量 |
| `pf_dsl_load(len, width, height) -> i32` | 从输入缓冲区解析/编译 `.pxs` 的**场景 0**；`width/height` > 0 覆盖场景尺寸；成功返回 1..32 句柄，失败返回 0 并写错误缓冲区 |
| `pf_dsl_load_at(len, scene_index, width, height) -> i32` | 多场景源文件按 0-based `scene_index` 编译加载；场景索引越界/解析错误返回 0 并写错误缓冲区 |
| `pf_dsl_library_load(len) -> i32` | 将当前输入编译为 `library <name>` 资产库，返回 1..32 库句柄；自动使用已加载库解析嵌套导入 |
| `pf_dsl_library_scratch() -> i32` | 指向最多 32 个库句柄的 scratch 数组 |
| `pf_dsl_library_load_with_libraries(len, count) -> i32` | 用 scratch 中的依赖句柄编译资产库 |
| `pf_dsl_library_destroy(handle) -> i32` | 释放资产库句柄 |
| `pf_dsl_load_with_library(len, library_handle, width, height) -> i32` | 编译场景 0，并注入指定资产库；源文件需 `import <library-name>` |
| `pf_dsl_load_at_with_library(len, library_handle, scene_index, width, height) -> i32` | 多场景源文件按索引编译，并注入指定资产库 |
| `pf_dsl_load_with_libraries(len, count, scene_index, width, height) -> i32` | 用 scratch 中的多个库句柄编译场景 |
| `pf_dsl_scene_count(len) -> i32` | 解析当前输入缓冲区的 `.pxs` 源，返回 `scene` 块数量（失败/无场景返回 0 并写错误缓冲区） |
| `pf_dsl_render(handle, time_ms) -> i32` | 在绝对时间 `time_ms`（毫秒）渲染；成功返回 1 |
| `pf_dsl_pixels(handle) -> i32` | 返回该场景 RGBA 帧缓冲指针（`0xAABBGGRR` 像素，内存字节顺序 `[R,G,B,A]`） |
| `pf_dsl_indices(handle) -> i32` | indexed 场景的 packed 4/8bpp 索引指针；legacy 返回空 |
| `pf_dsl_palette(handle) -> i32` | indexed 场景的活动调色板 RGBA 指针 |
| `pf_dsl_palette_count(handle) -> i32` | 活动调色板颜色数；legacy 返回 0 |
| `pf_dsl_unique_colors(handle) -> i32` | 最终帧唯一 packed RGBA 数；legacy 返回 0 |
| `pf_dsl_size(handle) / pf_dsl_height(handle)` | 帧缓冲宽高 |
| `pf_dsl_destroy(handle) -> i32` | 释放句柄槽位 |
| `pf_dsl_error_ptr() / pf_dsl_error_len()` | 最近一次加载失败的诊断文本字节缓冲区 |

Indexed Art 关键帧导出：

| 导出 | 说明 |
|---|---|
| `pf_art_render(profile, variant, time_ms) -> i32` | 生成/复用 256×224 关键帧；profile 0/1/2=16/32/64 色；variant bit0=palette A/B、bit1=ramp4/8、bit2=dither off/on、bit3=animated；animated 使用 12fps 量化 tick |
| `pf_art_pixels() -> i32` | 当前关键帧 RGBA 指针 |
| `pf_art_indices() -> i32` | 当前关键帧 8bpp 索引指针 |
| `pf_art_palette() -> i32` | 当前 profile 的调色板指针 |
| `pf_art_size() / pf_art_height()` | 固定为 256 / 224 |

JS 调用示意（浏览器模块，页面需包含 `<canvas id="output">`，且与 `demo/` 同源）：

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry(); // 默认加载 engine/pkg/index.js 同目录的 pixel_foundry.wasm
const raw = pf.raw;
const ctx = document.querySelector('#output').getContext('2d');

const src = new TextEncoder().encode(await (await fetch('./demo/scenes/3d_studio.pxs')).text());
if (src.length > raw.pf_dsl_buffer_cap()) throw new Error('scene source exceeds the 64 KiB DSL buffer');
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), src.length).set(src);

const handle = raw.pf_dsl_load(src.length, 0, 0);
if (!handle) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
}

try {
  if (!raw.pf_dsl_render(handle, performance.now())) throw new Error('DSL render failed');
  const w = raw.pf_dsl_size(handle), h = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), w * h * 4);
  ctx.putImageData(new ImageData(rgba, w, h), 0, 0); // rgba 是借用视图；跨帧保存需 rgba.slice()
} finally {
  raw.pf_dsl_destroy(handle);
}
```

跨文件资产库调用（承接上例已经初始化的 `pf` / `raw`；每次写入前重新获取缓冲区指针）：

```js
const libSrc = new TextEncoder().encode(await (await fetch('./demo/scenes/assets/common.pxs')).text());
if (libSrc.length > raw.pf_dsl_buffer_cap()) throw new Error('library source exceeds the 64 KiB DSL buffer');
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), libSrc.length).set(libSrc);
const library = raw.pf_dsl_library_load(libSrc.length);
if (!library) {
  const ptr = raw.pf_dsl_error_ptr(), len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
}

let handle = 0;
try {
  const sceneSrc = new TextEncoder().encode(await (await fetch('./demo/scenes/3d_library.pxs')).text());
  if (sceneSrc.length > raw.pf_dsl_buffer_cap()) throw new Error('scene source exceeds the 64 KiB DSL buffer');
  new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), sceneSrc.length).set(sceneSrc);
  handle = raw.pf_dsl_load_at_with_library(sceneSrc.length, library, 0, 0);
  if (!handle) {
    const ptr = raw.pf_dsl_error_ptr(), len = raw.pf_dsl_error_len();
    throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
  }
  if (!raw.pf_dsl_render(handle, performance.now())) throw new Error('DSL render failed');
} finally {
  if (handle) raw.pf_dsl_destroy(handle);
  raw.pf_dsl_library_destroy(library);
}
```
