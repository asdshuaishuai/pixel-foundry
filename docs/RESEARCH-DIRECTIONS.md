# arXiv Research → Pixel Foundry Directions

> 调研日期：2026-12-18
> 目标：从计算机图形学、数学与程序化生成论文中提炼可落地方向，持续深化 Pixel Foundry 的数学与图形学内核。
> 约束：确定性、CPU 软件渲染、MoonBit → 单文件 WASM、零运行时 GPU/神经网络依赖、人类可读、可测试。

## 1. 结论摘要

本轮调研覆盖四条主线：

1. **栅格化、抗锯齿、SDF 与矢量图形**
2. **程序化噪声、地形、域扭曲、L-system 与分形**
3. **曲线/样条、Fourier、FFT、几何简化与 Laplace 几何**
4. **3D 材质、光照、软阴影、切片体渲染与图形线性代数**

最值得立即进入项目主线的是四个方向：

- **Coverage-Aware Raster**：整数跨度扫描 + 边界覆盖抗锯齿，保持像素艺术 crisp 模式。
- **NoiseCore / FieldKit**：Perlin/Simplex + 多项式高度场 + 解析法线，替代仅靠 value noise 的程序化层。
- **Adaptive CurveCore**：自适应 Bézier 扁平化、弧长参数化、局部 Fréchet 简化。
- **SlicePBR / Transmittance**：双 microfacet 涂层材质 + 光线侧切片透射率图，直接强化现有 sprite-stacking 渲染。

Fourier/FFT、SDF atlas、3D L-system、domain warping 作为第二批；Laplacian、geometric algebra、fractal flames、IBL glints 作为第三批；神经阴影仅保留研究参考，不进入运行时。

## 2. 论文目录与工程映射

### 2.1 栅格化 / 抗锯齿 / SDF / 矢量

| 论文 | 理论核心 | Pixel Foundry 方向 | 优先级 |
|---|---|---|---|
| John Whitington, *Two Dimensional Hidden Surface Removal with Frame-to-frame Coherence*, 2024, [arXiv:2411.00131](https://arxiv.org/abs/2411.00131) | 基于集合/跨度的前后向可见性；边界覆盖积分；correlated matte | 整数 span 光栅核、边界-only coverage AA、premultiplied alpha | P0 |
| A. Cengiz Öztireli, *A Comprehensive Theory and Variational Framework for Anti-aliasing Sampling Patterns*, 2019, [arXiv:1902.08228](https://arxiv.org/abs/1902.08228) | 采样功率谱与重建误差的谱公式；采样模式变分优化 | 内置 4/8/16-spp 确定性采样模式，用于网格、斜线、纹理 | P1 |
| A. Roosing et al., *Fast Distance Fields for Fluid Dynamics Mesh Generation on Graphics Hardware*, 2019, [arXiv:1903.00353](https://arxiv.org/abs/1903.00353) | Characteristic/Scan Conversion、窄带 SDF、角度加权伪法线 | 2D 专用 contour→SDF baker，运行时采样 | P1 |
| Fei Hou et al., *Poisson Vector Graphics (PVG) and Its Closed-Form Solver*, 2017, [arXiv:1701.04303](https://arxiv.org/abs/1701.04303) | Dirichlet 颜色边界 + Poisson 方程 + harmonic B-spline 稀疏求解 | 仅作离线矢量场烘焙参考，不直接进入运行时 | P2 |

### 2.2 程序化生成 / 噪声 / 地形 / L-system / 分形

| 论文 | 理论核心 | Pixel Foundry 方向 | 优先级 |
|---|---|---|---|
| Ian McEwan et al., *Efficient computational noise in GLSL*, 2012, [arXiv:1204.1461](https://arxiv.org/abs/1204.1461) | 无表 Perlin/Simplex、几何梯度、模 289 哈希 | `NoiseCore`: perlin2/3、simplex2/3、周期噪声、ridged/turbulence | P0 |
| Yann Thorimbert, Bastien Chopard, *Polynomial methods for Procedural Terrain Generation*, 2016/2018, [arXiv:1610.03525](https://arxiv.org/abs/1610.03525) | 单元内多项式高度场、导数约束、低开销 fBm | `FieldKit`: 三次高度场、解析法线、山脊/量化地形/纹理节点 | P0 |
| Dave Pagurek van Mossel, *Vertex Shader Domain Warping with Automatic Differentiation*, 2024, [arXiv:2405.07124](https://arxiv.org/abs/2405.07124) | 域扭曲 Jacobian 与解析法线，替代有限差分 | `WarpGraph`: 2D 域扭曲 + 前向 AD/手写 Jacobian | P1 |
| Christophe Godin, Frédéric Boudon, *Riemannian L-systems*, 2024/2025, [arXiv:2404.03270](https://arxiv.org/abs/2404.03270) | 字符串重写 + turtle；曲面度量、测地线、平行输运 | `GrammarTurtle`: 确定性 D0L、2D/3D turtle、生长阶段；曲面 L-system 后置 | P1/P2 |
| Jordan J. Bannister, Derek Nowrouzezahrai, *Learnable Fractal Flames*, 2024/2025, [arXiv:2406.09328](https://arxiv.org/abs/2406.09328) | 可微 IFS、混沌游戏、log-density 色调映射 | 仅移植推理核：固定 seed、固定样本数、低分辨率预览 | P2 |

### 2.3 曲线 / 样条 / Fourier / FFT / 几何处理

| 论文 | 理论核心 | Pixel Foundry 方向 | 优先级 |
|---|---|---|---|
| J. Li, T. J. Peters, J. A. Roulier, *Isotopic Equivalence from Bezier Curve Subdivision*, 2012/2013, [arXiv:1211.0354](https://arxiv.org/abs/1211.0354) | de Casteljau 细分、控制网二阶差分、拓扑保持界 | 设备空间自适应 Bézier 扁平化与 cusp 处理 | P0 |
| Gudrun Albrecht et al., *Pythagorean-Hodograph B-Spline Curves*, 2016, [arXiv:1609.07888](https://arxiv.org/abs/1609.07888) | PH 导数、弧长本身为 B-spline、偏移为 NURBS | 弧长表、恒速描边、dash/offset；PH 曲线作为高级原语 | P1 |
| Yiqin Zhu et al., *Fourier Contour Embedding for Arbitrary-Shaped Text Detection*, 2021, [arXiv:2104.10442](https://arxiv.org/abs/2104.10442) | 周期复轮廓 Fourier 系数、低频截断、epicycle 重建 | Fourier 轮廓平滑、morph、epicycle 可视化 | P1 |
| Steven G. Johnson, Matteo Frigo, *Implementing FFTs in Practice*, 2026 arXiv / 2008 chapter, [arXiv:2602.23525](https://arxiv.org/abs/2602.23525) | Cooley–Tukey、twiddle、cache/递归/混合基 | 固定 plan 的确定性 radix-2 FFT，不引入 FFTW 式规划器 | P1 |
| Sabine Storandt, Johannes Zink, *Polyline Simplification under the Local Fréchet Distance*, 2022/2023, [arXiv:2201.01344](https://arxiv.org/abs/2201.01344) | 局部 Fréchet 最优简化，L∞ 下 O(n²) | 像素空间 L∞ 简化、LOD、矢量资产压缩 | P1 |
| Xianfeng David Gu et al., *Discrete Laplace-Beltrami Operator Determines Discrete Riemannian Metric*, 2010, [arXiv:1010.4070](https://arxiv.org/abs/1010.4070) | cotangent Laplacian、离散热核、度量互定 | 小网格平滑、曲率感知描边、几何清理 | P2 |

### 2.4 3D 材质 / 光照 / 阴影 / 切片体 / 线性代数

| 论文 | 理论核心 | Pixel Foundry 方向 | 优先级 |
|---|---|---|---|
| Héloïse de Dinechin, Laurent Belcour, *Rendering Layered Materials with Diffuse Interfaces*, 2022, [arXiv:2203.11835](https://arxiv.org/abs/2203.11835) | 双 microfacet lobe、透射/漫反射/内反射压缩表 | `SlicePBR`: GGX + coated diffuse，替代简单 Lambert+spec | P0/P1 |
| Tom Kneiphof, Reinhard Klein, *Real-Time Image-based Lighting of Glints*, 2025, [arXiv:2527.02674](https://arxiv.org/abs/2527.02674) | 离散 NDF、亮度区域概率、层次采样 | CPU 友好 roughness mip + 少量亮度通道；后置 | P2 |
| Yu Wei Tan et al., *RTSDF: Real-time Signed Distance Fields for Soft Shadow Approximation in Games*, 2022, [arXiv:2210.06160](https://arxiv.org/abs/2210.06160) | jump flooding SDF + sphere tracing + 面积光采样 | 低分辨率 64³/128³ contact-shadow volume；后置 | P1/P2 |
| Dening Luo, *Interactive volume illumination of slice-based ray casting*, 2020, [arXiv:2008.06134](https://arxiv.org/abs/2008.06134) | light-side slice attenuation、front-to-back 透射率合成 | 与现有 SliceStack 最匹配：shadow slice atlas + premultiplied alpha | P0 |
| Charles G. Gunn, *Geometric Algebra for Computer Graphics*, 2020, [arXiv:2002.04509](https://arxiv.org/abs/2002.04509) | PGA 点/线/面统一表示、join/meet、sandwich 变换 | 仅用于切片平面、光视锥、裁剪与工具几何；不替换热路径矩阵 | P2 |

## 3. 理论综合：四条共同主线

### 3.1 采样与重建

- 覆盖率 AA 回答“一个像素被形状覆盖了多少”。
- Fourier/FFT 回答“如何用有限频率重建轮廓与纹理”。
- 采样模式谱优化回答“有限采样点如何最小化混叠”。

项目方向：建立统一的 `Sampling` 层，提供 crisp、coverage、固定采样模式三种策略；所有策略共享同一套确定性坐标与舍入规则。

### 3.2 几何与微积分

- Bézier 细分提供可控误差与拓扑保持。
- 弧长参数化把几何从“参数速度”变成“恒定物理速度”。
- Jacobian/AD 让域扭曲、法线与变形保持解析一致。
- Laplace 算子把平滑、曲率与谱描述统一起来。

项目方向：建立 `GeometryCore`，包含曲线求值、细分、弧长、法线、简化和稀疏 Laplace。

### 3.3 概率与迭代生成

- Perlin/Simplex/fBm 是受控随机场。
- L-system 是确定性字符串重写 + turtle 几何。
- IFS/fractal flame 是压缩的迭代函数系统。

项目方向：所有生成器都必须满足“seed + 参数 + 算法版本 → 完全相同输出”，并把随机数限制在显式局部 PRNG。

### 3.4 线性代数与光传输

- 切片栈本质是有序半透明层。
- 光线侧透射率图把阴影从逐像素光线查询变为切片查找。
- GGX/双 lobe 材质把光照从经验亮度变为可解释的 BRDF。

项目方向：先做解析、低成本、可测试的光传输，再考虑随机采样与复杂环境光。

## 4. 项目方向与验收设计

### P0-A Coverage-Aware Raster

**理论**：整数跨度扫描划分内部与边界；内部常量 run 直接填充；边界按子像素覆盖积分；透明层使用 premultiplied alpha。

**模块**：`raster_core.mbt`、`coverage.mbt`、`surface.mbt`。

**API**：

```js
pf.canvas.lineAA(...);
pf.canvas.polygonAA(...);
pf.canvas.bezierAA(...);
pf.raster.mode = 'crisp' | 'coverage';
```

**验收**：

- crisp 模式与现有黄金哈希完全一致。
- coverage 模式斜线无阶梯断裂，透明度合成无黑边。
- 边界-only 处理，内部 run 不触发子像素循环。
- 1920×1080 全屏透明填充与 blit 有明确性能预算。

### P0-B NoiseCore / FieldKit

**理论**：无表 Perlin/Simplex + 多项式单元高度场 + fBm/ridged + 解析梯度。

**模块**：`noise_core.mbt`、`field_kit.mbt`。

**API**：

```js
pf.noise.perlin2(x, y, seed);
pf.noise.simplex3(x, y, z, seed);
pf.field.terrain({ seed, octaves, persistence, lacunarity });
pf.field.normal(x, y, seed);
```

**验收**：

- 固定 seed 的向量与整图哈希跨 native/WASM 一致。
- 负坐标、周期边界、极大坐标不回绕异常。
- 地形法线来自解析梯度，不使用有限差分。
- 2D 多项式内核每像素操作数有测试/基准。

### P0-C SlicePBR / Slice Transmittance

**理论**：GGX + 第二 diffuse-derived lobe；light-side slice atlas 保存每层透射率；front-to-back 合成。

**模块**：`slice_pbr.mbt`、`slice_transmittance.mbt`、`stack_lighting.mbt`。

**验收**：

- 无光、单方向光、面积光、自发光四种路径都有黄金图。
- 透明切片顺序与 alpha 合成保持确定性。
- 阴影 atlas 分辨率独立于屏幕分辨率。
- 材质参数与光照方向均有单元测试。

### P1-A Adaptive CurveCore

**理论**：设备空间 flatness 容差 + de Casteljau 递归细分 + cumulative arc length + L∞ local Fréchet。

**模块**：`curve_flatten.mbt`、`arc_length.mbt`、`polyline_simplify.mbt`。

**验收**：

- 曲线到设备折线的最大误差 ≤ 容差。
- 弧长采样的点间距近似恒定。
- 简化前后局部 Fréchet 距离 ≤ 阈值。
- cusp、重复点、闭合曲线、极端控制点不回退崩溃。

### P1-B WarpGraph

**理论**：小型静态 warp 图 + forward-mode AD / 手写 Jacobian + 解析法线。

**模块**：`warp_graph.mbt`、`warp_presets.mbt`。

**方向**：marble、cloud、stone、swirl、terrain 预设；图结构可序列化。

**验收**：解析法线与高精度有限差分参考一致；奇异 Jacobian 有稳定回退。

### P1-C Fourier / FFT

**理论**：固定 radix-2 plan、预计算 twiddle、DFT 轮廓系数、低频截断重建。

**模块**：`fft.mbt`、`fourier_contour.mbt`。

**验收**：与朴素 DFT 在误差容限内一致；轮廓 morph 保持周期闭合；高频截断有明确 ringing 测试。

### P1-D SDF Atlas

**理论**：2D contour 精确点段距离 + winding sign + 固定点距离场 + bilinear 采样。

**模块**：`sdf_bake.mbt`、`sdf_sample.mbt`。

**方向**：图标、字体 strike、描边、glow、collision mask。

**验收**：薄特征不丢失；距离误差与 atlas 分辨率关系明确；crisp 与 SDF 模式可切换。

### P1-E GrammarTurtle 3D

**理论**：D0L 重写 + 3D turtle + branch stack + growth stage；曲面测地线仅作为研究扩展。

**模块**：`grammar_turtle.mbt`、`plant_modules.mbt`。

**验收**：grammar/seed/derivation step 完全确定；字符串爆炸有硬上限；生长动画不依赖墙钟。

### P2 方向

- **Laplacian geometry**：小网格平滑、曲率感知线宽、几何清理。
- **Geometric algebra**：切片平面、光视锥、join/meet 工具几何。
- **Fractal flames**：固定 seed、固定样本、log-density、低分辨率预览。
- **IBL glints**：roughness mip + 少量亮度区域，不引入随机闪烁。

### P3 / 暂缓

- 神经阴影映射：可参考其输入特征设计，但 CPU 推理成本高，不进入近期主线。
- 完整 Gabor 体积渲染：复杂度和采样成本与当前像素引擎规模不匹配。
- 完整 FFTW 式 planner、完整三角网格 PBR 引擎、路径追踪：明确非目标。

## 5. 首批实施顺序

> 以下 Sprint 状态是历史实施记录。文中的标签、面板、栏目与 canvas 数量描述当时演示，不代表当前单画廊；当前演示为 73 张唯一卡片，详见 [`demo/README.zh-CN.md`](../demo/README.zh-CN.md)。

### Sprint 1：渲染质量与曲线地基

1. `Coverage-Aware Raster`：crisp/coverage 双模式。
2. `Adaptive Bézier Flattening`：设备空间误差容差。
3. `NoiseCore`：Perlin/Simplex + 周期哈希。

> 状态：Sprint 1 已实现并通过 55 项 MoonBit 测试、18 个原生表面黄金哈希与数学 canvas 端到端测试。crisp 光栅路径保持不变，AA 与 NoiseCore 作为增量能力接入。

### Sprint 2：程序化场景与矢量资产

1. `FieldKit`：多项式高度场、解析法线、ridged terrain。
2. `WarpGraph`：2D 域扭曲与解析法线。
3. `SDF Atlas`：图标/字体/描边/glow。

> 状态：FieldKit、WarpGraph 与 SDF Atlas 已完成并通过 170 项 MoonBit 测试、30 个原生表面黄金哈希与浏览器 22-canvas 验收；WarpGraph Jacobian 已与有限差分逐预设校验，SDF 符号/采样/atlas 均有单测。

### Sprint 3：光传输与频谱

1. `SlicePBR`：✅ GGX/Smith/Fresnel + dielectric coat 已完成。
2. `Slice Transmittance`：✅ 光侧 depth atlas、Beer-Lambert、4/8 样本面积光与 premultiplied 合成已完成。
3. `FFT + Fourier Contour`：✅ radix-2 FFT、周期重采样、低通、morph 与 epicycle 已完成。

### Sprint 4：生成与几何处理

1. `GrammarTurtle 3D`：✅ Vec3 朝向帧、branch stack、枝宽/叶片/tropism 与 derivation-step 生长已完成。
2. `Polyline Simplification` 与弧长参数化：✅ CurveCore 已完成。
3. `Laplacian` 小网格处理：✅ cotangent/grid 权重、固定平滑、曲率描边与几何清理已完成。

> 状态：CurveCore、GrammarTurtle 3D 与 Grid Laplacian 已完成并通过 170 项 MoonBit 测试、30 个原生表面黄金哈希与浏览器 22-canvas 验收；P2 增强与 DSL 工程收尾均已完成。

### Sprint 5：P2 增强

1. `Geometric Algebra`：✅ 齐次点、Plücker 直线、平面 join/meet、slice plane 与 light/view frustum 已完成。
2. `Fractal Flames`：✅ 固定 seed/样本、log-density、低分辨率预览已完成。
3. `IBL glints`：✅ 确定性环境高光，roughness 控制指数，默认关闭。
4. `SDF soft shadows`：✅ 低分辨率 contact-shadow atlas + 确定性 box blur，默认关闭。

> 状态：P2 四项已实现并通过 202 项 MoonBit 测试、30 个原生表面黄金哈希与浏览器 22-canvas 验收；DSL 嵌套导入、多错误诊断与 CLI preflight 已完成。

### Sprint 6：DSL 与工程收尾

1. `Nested Library Imports`：✅ load-order flatten、自导入/未知依赖诊断、命名材质复用。
2. `Multi-error Diagnostics`：✅ 独立声明/实体/导入错误聚合为多行 `line:col`。
3. `CLI Preflight`：✅ `engine/scripts/preflight.mjs --all` 递归加载库、逐场景编译并渲染全部 `.pxs`（支持缩进/行尾注释的 `library`/`import`）。
4. `Native Scene Migration`：✅ 新增 `3d_nested_library.pxs` 演示嵌套库与粒子/effect；`3d_material_matrix.pxs`、`3d_solar.pxs`、`3d_atmosphere.pxs`、`3d_city.pxs`、`3d_rotunda.pxs` 与 `3d_blackhole.pxs` 从原生场景迁移而来，保留为 DSL 示例/画廊内容，不是像素精确原生替代。当时原生 Showcase 面板由 `showcase_native.pxs` 的 `showcase_studio/gallery/orrery/physics/atmosphere/solar/city` 闭集操作保留冻结原生像素，黑色黑洞场景复用 `blackhole`。

### Sprint 7：Pixel HQ 像素艺术放大

1. `HQ2x/HQ3x/HQ4x Edge Scaling`：✅ 整数 YUV 相似度（Manhattan 阈值 48）+ alpha 保护；对角边子像素三角角切、水平/垂直边与孤立像素保持 crisp、1px 线不扩散；支持 2x/3x/4x、确定性混色与 4096 尺寸保护。当前通过 Labs 的 `.pxs` `generator pixel_hq` 展示；内部 SDK 不属于公共 npm API。
2. 状态：该阶段新增 6 项单测（当前累计 170 项）、30 个原生表面黄金哈希与 22-canvas 浏览器验收。

### Sprint 8：规范、性能与安全收尾（不扩展能力）

1. 演示页共享 cache-busted 经典启动脚本，消除静态 module 缓存失败与重复启动代码；导航不再维护固定版本号。
2. HQ 热路径复用中心比较、无角切 cell 直填；Surface 混合模式填充/blit 先裁剪再直写；粗线按行 span 每像素只混合一次；Surface/HQ 分配前检查句柄池容量。
3. DSL 表达式按完整 AST 深度校验；slices/carve 复用 256×256×64 预算；雨滴循环裁剪到可见行；重复 physics/effect 报错；天气 count=0 真正关闭效果；JS 固定 scratch 超限/奇数点列抛 RangeError，TypeScript 声明对齐运行时。
4. 数学正确性：Fourier Nyquist 复指数统一、闭合轮廓重采样降为 O(N+M)、FieldKit 张量 smoothstep 恢复 C1 连续、SDF Atlas 量化重标定、齐次几何有限性/相对退化检查、绘图噪声有符号到单位区间映射；仅 `field/warp/grid/math` 黄金哈希按有意语义变化更新。
5. 安全与性能：Int64 checked 面积/体积、256 MiB DSL 编译/常驻预算与 128 MiB 生成峰值、成功/失败解析缓存、背景/天气/粗线/巨大椭圆可见区域裁剪、透射离屏早退与方向复用、stack voxel 着色缓存、HQ 三行 YUV 缓存、Rig pose/顺序复用、Surface 引用身份描边别名保护。
6. 工程收敛：所有顶层 MoonBit 文件 ≤500 行；raw ABI 由 `#export_name`/`.mbti`/WASM 导出表交叉校验；preflight/bench 支持多时间点与 performance suite；浏览器启动器在加载前启动 watchdog、首帧同步绘制并隔离单场景失败。
7. 状态：170 项测试、30 个原生表面与 12 个 DSL 场景黄金哈希、17 个 `.pxs` 文件 / 51 次 0/1000/2000ms preflight、统一单页三标签浏览器正常/404/超时/晚到/`file://` 回归均通过。

### Sprint 9：Indexed Art Core 与纯编码关键帧

1. `IndexedPalette / ColorRamp / IndexedSurface`：✅ sRGB↔OKLab、最近色量化、4/8bpp packed 索引、Bayer/Floyd–Steinberg、off-palette lint 与 RGBA 往返。
2. DSL 艺术输出：✅ `legacy/indexed/indexed_dither/rgb565` profile、`color_budget`、`quantization`、命名 palette ramp、显式 `scene.palette` 作用域；最终量化严格在 effect 之后，旧 RGBA 黄金保持不变。
3. 程序化美术：✅ 固定 seed 1337 的 256×224 沙丘遗迹关键帧，material/light/depth 场 → 4/8 段 ramp → IndexedSurface；16/32/64 色 hero 与 palette/ramp/dither A/B preview，静态缓存、不逐帧重算。
4. 状态：202 项测试、30 个原生表面与 12 个 DSL 场景黄金哈希、18 个 `.pxs` 文件 / 21 场景 / 63 次 0/1000/2000ms preflight、四标签 / 56 canvas 浏览器回归均通过；Indexed Art 冷生成 median 7.74ms / p95 8.76ms，24 个 profile/variant 哈希在优化前后不变。后续方向是角色动画、tilemap/视差、材质 ramp 光照与电影化大气，而不是继续增加孤立算法面板。

### Sprint 10：Indexed Art 确定性角色动画

1. `ART_VARIANT_ANIMATED`（bit3）：✅ variant 0..7 保持静态，8..15 使用 `floor(time_ms*12/1000)` 量化 tick；frame cache key 包含 tick，支持乱序 seek 与同 tick 命中。
2. 角色表演：✅ 8 帧行走、身体/头部起伏、交替腿臂、8 段围巾次级运动、16 个沙尘粒子、3 只扑翼飞鸟、漂移 haze 与呼吸日光晕；全部由纯数学公式驱动。
3. 演示控制：✅ Art hero 使用 animated variant，提供播放/暂停、重启与 0–20s seek；静态 preview 保持缓存，当时统一 rAF 只渲染当前标签。
4. 状态：210 项测试通过；静态 M1 黄金全部保持，animated tick0/tick12 黄金、backward seek、palette/ramp/dither A/B 验收通过。animated 冷生成 median 8.42ms / p95 12.78ms，热缓存约 0.0002ms。下一步转向 tilemap/视差、材质 ramp 光照与电影化大气。

### Sprint 11：Creature Foundry — 骨骼驱动的程序化生物

1. 核心管线：✅ 骨骼树（锥形胶囊 / 圆角盒 / 截面半厚）→ 谐波 clip 前向运动学 → 绕静止轮廓中心的 yaw 正交投影（端面椭球在屏幕两方向的支撑函数；指向观察者时退化为自身截面；圆胶囊与视角无关）→ 逐行骨骼分桶的深度缓冲 SDF 扫描（Quilez round cone、一次横轴缩放的椭圆扫掠、多项式 smin 关节、随视角开合的剪切开口）→ 2.5D 光照与骨骼空间图案（SOLID / TIP / BELLY / BANDS / EYE / SCALES / FLECKS / FACE / HEM / PATCHES / RAYS / FEATHERS / SEAM）→ 色阶 / 选择性描边 / 边缘光 / AA 环 → RGBA + 调色板索引。
2. 生物库：✅ 旅人（独立头脸 / 鼻口、兜帽开口、双肩披风、腰带 / 袍摆镶边、三段手臂 / 靴子，IDLE + WALK，眨眼）、狐狸（胸 / 腰 / 臀、楔形头、颊毛、关节四肢，IDLE + RUN）、飞鸟（独立头颈、上下喙、覆羽 / 飞羽、扇尾，IDLE + FLY）、锦鲤（宽阔头部、锥形躯干、鳃盖 / 口唇 / 触须、鳍射线、IDLE + SWIM）、甲虫（前胸背板 / 头部、鞘翅中缝、三节足、棒状触角，IDLE + WALK）。每只都有近远双眼；`splayed(z)` 让鳍 / 足沿骨长向观察者展开，眼睛统一为 2×2 暗珠 + 单像素高光。
3. 可观测性：✅ 当时 Creature Foundry 标签 `#creatures`，6 张 WASM 合成卡片（舞台：同一姿态的原生 1× 与 3× HD 重渲染及帧度量；管线：同一帧的 10 个阶段视图；动作表：8 帧 + 8 向转身；调色板：OKLab ramp 与事实；动作 / 特效：颜色层、emission 光层、固定 tick 时间线；纯函数特效：索引色、emission 与命名事件时间线）；生物 / 循环动作 / 特写动作 / 特效选择、描边 / 抗锯齿 / 孤立色清理、3/4/5 阶色阶、转身、暂停 / 定位。当前由 `creature_foundry.pxs` 的 `generator creature_lab` 全屏集成，控件元数据来自 `pf.dsl.describe`。
4. 验收驱动的修复：✅ 验收探针先后暴露并修掉了 7 个真实缺陷——三阶色阶下描边用了色阶网格之外的 stop（色数预算泄漏）；JS 门面把角度当毫弧度传给 ABI（转身滑块实际最多约 20°）；卡片的角度与循环秒数格式化错误；指向观察者的骨骼投影出现 0/0（锦鲤 / 甲虫正面几乎消失）；盒体端面重复计入圆角；转轴取在根关节导致 180° 时狐狸鼻尖被裁；透明度为 0 的 AA 像素携带调色板索引；随后又修正眼睛高光被描边 / 接触阴影压暗、正面眼睛埋入头部、锦鲤 180° 鼻尖出框，以及管线 / 动作表标题溢出；最新一轮又修正压扁胶囊正面退化为圆形的投影错误、眨眼眼线消失、甲虫触角转身出帧，并为动作表每格加入裁剪隔离。
5. 性能：✅ 光栅化改为逐行骨骼分桶、无元组热路径（MoonBit 元组是堆分配：单次扫描的距离查询 260µs → 44µs）与精确椭圆包围盒；本轮循环原生帧 median 0.66ms / p95 0.68ms、3× HD 3.47ms、舞台 + 管线 9.41ms、动作表 + 调色板 15.80ms，固定 tick 动作帧（含目标） median 1.36ms、动作 + 特效卡片 1.94ms（随机器负载波动）。
6. 状态：256 项测试通过；`engine/scripts/creature-acceptance.mjs` 校验调色板精确、色数预算、循环至少三个不同帧、四分之一转收窄、整圈还原、展厅卡片确定性与"确实画了这只生物"；`engine/scripts/creature-action-acceptance.mjs` 校验 10 个固定 tick 动作的接触 / 冻结 / 恢复边界、草靶弹簧反应 / 闪光 / 颤振 / 碎草、4 种身体状态、调色板精确、颜色 / 光缓冲独立性与任意 seek 确定性；smoke 固定 10 只生物 × 原生 / 3× HD 黄金、4 张循环卡片与 10 个动作 / 目标黄金与 4 个身体状态黄金；浏览器内循环卡片、动作 / 目标卡片和 4 种状态卡片均与 Node 端逐张一致。
7. 下一步：(a) 在当前 `generator creature_lab` 全屏路径之上，规划类型化 `creature` 资产声明与 Stage entity dispatch（骨骼、clip、光照 / 阴影 / 描边）；(b) 用引擎生物替换 Indexed Art 关键帧里的小旅人；(c) 多目标 / 连击组合、状态持续时间与叠加规则、次级动力学（围巾 / 尾巴的弹簧-阻尼链）；(d) 更多动作（卧 / 跳 / 转身过渡）与动作混合；(e) tilemap / 视差与电影化大气。Pixelfx 的表演 / VFX 参考与 MIT attribution 见 `docs/THIRD-PARTY-NOTICES.md`。

### Sprint 12：Pixelfx 审计与纯函数特效迁移

1. 完整审计：✅ 逐文件阅读 Pixelfx `src/core`、共享 helper、21 类 / 244 个效果，以及 docs、authoring contract、QA、gallery、plugin/skill、packaging 与 licensing；视觉检查 Fire / Ice / Lightning / Weather / Critters 分类。
2. 技术判断：✅ 最值得迁移的是“时间即原料”、命名事件、30 fps 效果时钟与 12 fps 姿态时钟分离、颜色 / additive light 分离、解析粒子、事件对齐 QA 与视觉迭代；不迁移 cadence 依赖的模拟、loop 边界事件缺陷、有损 rig cache、不安全 seek、弱 manifest 校验与 packaging/licensing 缺口。
3. 首批落地：✅ `creature_effect_*.mbt` 实现 6 个 palette-local 纯函数特效与 24 个命名事件；160×120 字段、30 fps 整数 tick、独立 emission、结束帧为空、任意 seek 确定。当前由 `generator creature_lab` 的 `view=effect` 场景与独立播放 / 定位时钟集成，公共入口仍只有 `pf.dsl`。
4. 验收驱动修复：✅ 事件接触表暴露并修正剑闪把弧长当结束角、闪电 leader 在 reveal=0 时空白、冰霜释放帧过暗 / 量化 spread 卡住、冰霜 hold 已进入 melt、火花 release 比 impact 更亮等问题；新增单测固定这些语义。
5. 状态：256 项 MoonBit 测试通过；`engine/scripts/creature-effect-acceptance.mjs` 校验 6 个配方 / 24 个事件、30 fps 对齐、调色板精确、光缓冲、空结束帧、seed 与 seek 确定性，并导出 `creature_effect_<n>_<name>_events.png` 与 `creature_effects_roster.png`；smoke 固定 6 个特效黄金；浏览器内 6 张特效卡片与 Node 端 hero 事件帧逐张一致，统一页 62 canvas、Creature Foundry `6 / 6` 就绪。
6. 下一步：继续迁移严格 manifest / validator、版本化 export schema、lazy gallery / inspector、act / rig composition 与 property tests；保持 Pixel Foundry 的零 import 单 WASM、CPU 软件渲染与像素精灵基线。

### Sprint 13：Pixelfx 生物基座迁移

1. 审计：✅ 盘点 Pixelfx 12 类专用 critter、人形 stock actor / 3D IK、植物 / 孢子 / 根 / 藤蔓体系与天气生物层；结论是以轮廓层级、固定关节、相位滞后次级运动、少量表情和硬色阶为可迁移技术，不导入 JavaScript、位图数组或调色板。
2. 首批基座：✅ 幼苗（32 骨，树干 / 分枝 / 根 / 卷须 / 花芽，新增 `CREATURE_LEAF` 骨骼空间叶脉）、溪蟒（27 骨，11 段行进波脊柱 / 背鳍 / 舌）、沼泽跳兽（27 骨，喉囊 gain / 折叠后肢 / 蹼趾）、幕蛾（28 骨，前后翅 / 翅脉 / 眼斑 / 爆发—滑翔）、角守卫（38 骨，重甲 / 角 / 獠牙 / 三段手臂 / 装甲尾）。
3. 表演：✅ 五个基座各含 IDLE + 运动 clip，以及 SEED SHOT / STRIKE / CROAK / WING SLASH / GROUND SLAM 固定 tick 动作；沿用接触冻结、独立草靶、身体锚点 VFX 与 emission。
4. 验收驱动修复：✅ 修正幼苗根节点重复偏移、溪蟒正面过薄、幕蛾正面眼睛被遮挡、角守卫远眼高光丢失；植物测试改为允许 0/2 眼，动物仍严格验证双眼与高光。
5. 状态：256 项 MoonBit 测试通过；10 生物 / 20 clips / 8 yaw 验收通过；10 动作接触 / 冻结 / 目标反应验收通过；smoke 固定 10 生物原生 / HD 与 10 动作黄金；浏览器 picker 为 10，五个新动作卡片与 Node 端逐张一致；新展厅 sheet / roster 已导出。
6. 下一步：第二批迁移蛾 / 蝙蝠之外的滑翔与游泳群体、黏液 / 水母 / 幽灵所需的 alpha 与径向 yaw 策略、植物 effect pack（花 / 根 / 孢子 / 藤蔓 / 叶雨）以及非生物 VFX 的严格 manifest / export schema。

### Sprint 14：VFX Foundry — 参考项目全量目录独立复刻

1. 架构：✅ 当时新增独立 `#vfx` 栏目；244 个参考项目效果条目编译为 21 类原始 MoonBit recipe，保留稳定 id、名称、类别、variant、duration、fps、loop 与源尺寸。当前演示由 `vfx_foundry.pxs` 的 `generator vfx_gallery` 与 `generator vfx_inspector` 全屏集成；原始帧与缓存 ABI 仅保留给内部回归/benchmark。
2. 渲染：✅ 160×120 / 30 fps 纯时间帧、6 条 5 阶 palette-local ramp、独立 emission、共享索引绘制工具与 3×5 字体；循环精确回绕，一次性效果在 duration 处为空。第三轮增加独立 `display` RGBA 合成缓冲，主视图叠加 additive light，覆盖透明度改为 4×4 ordered Bayer，VFX/critter 使用无偏色 ramp。第五轮增加独立 `coverage` 显示缓冲，QA 保留 ordered Bayer，主视图使用连续覆盖与连续天空渐变，消除放大后的规则网格。
3. 内容：✅ moves / fire / explosions / water / ice / lightning / scifi / melee / impacts / projectiles / spawn / arcane / holy / shadow / status / nature / weather / ui / pickups / transitions / critters 全部类别均有专门实现；生物、动作、道具、转场和天气都复用同一注册表。第二轮 fidelity 重做移除通用占位，改为 53 个专用源配方文件，并修正降序循环、天气视口裁剪、信号弹构图与拾取物坐标映射。
4. 产品面：✅ 960×540 WASM 画廊以 5×3 卡片每页 15 项、原生 1× 帧缩放显示，清晰度可切换到放大 2×（3×3、每页 9 项），并新增 320×240 真正重采样路径（天气 / 水 / 冰 / 闪电 / 奥术 / 神圣 / 暗影），其余分类回退最近邻放大；第七轮还为自然、灵火、科幻、UI、转场、近战、冲击、投射物、状态、生成与神圣接入逐配方调色板。支持搜索、类别、分页、暂停 / 重启、seed 与点击选片；480×300 检查器以 1× 显示最终合成色、emission、规范事件和元数据。JS 不绘制帧。
5. 验收：✅ 256 项 MoonBit 测试；`engine/scripts/vfx-acceptance.mjs` 逐一检查 244 效果 / 732 事件、调色板精确、循环接缝、空结束帧、seek 确定性与 244 个唯一 hero 帧；smoke 固定 21 类别与 12 个 critter 的 index / RGBA / light / display / card 黄金；21 张类别接触表与完整 roster 已导出。浏览器 `2 / 2` 就绪，默认 critters 12 项，切到全目录 15 格分页完整；搜索 / 类别 / 分页 / 2× 清晰度 / 点击选片均验证，`vfxGallery` 标题与分页容量同步，one-shot 在画廊按完整时长 + 0.45s 停留循环播放。第六轮清晰度审查后修复水 / 冰 / 闪电视窗原点、三 critter 描边快照、画廊 12→15 截断、display source-over、critter / 天气 / 拾取物 / 彩纸配方调色板、生物专属辉光色、眼球绿色虹膜与神经坐标、蝴蝶翅斑与飞颅火焰色阶，以及 2× 标签放大与窄屏画布回退。
6. 下一步：增加严格 manifest / 版本化 export schema、更多属性测试与性能 p95 预算；在现有全量目录上继续提高造型精度，而不是再建第二套运行时。

## 6. 确定性契约

- 所有 seed、sample count、subdivision depth、FFT plan、solver iteration 显式固定。
- 热路径无运行时随机、无无序容器、无并行 reduction。
- 几何计算以 `Double` 为参考实现；显示缓冲才量化。
- 像素网格 predicates 尽量整数/定点精确。
- 每个算法版本记录 golden vector 与整图哈希。
- 不允许用跨运行时 `sin/cos/exp/log/pow` 的末位差异破坏资产兼容；必要时使用多项式近似或容差。

## 7. 明确非目标

- 运行时神经网络推理。
- GPU/WebGPU/WebGL 依赖。
- 完整 FFTW planner、完整网格 PBR、路径追踪。
- 为了“先进”而牺牲像素艺术 crisp 模式。
- 无语义的可配置节点框架；优先静态、可读、可序列化的预设。
