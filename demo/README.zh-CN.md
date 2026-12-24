# Pixel Foundry 演示

[English](README.md) · 中文 · [在线 Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

Pixel Foundry 引擎的静态浏览器演示。该演示没有构建步骤，也没有运行时依赖；它从
`../engine/pkg/` 加载自包含的公共 WASM 包。

## 运行

在仓库根目录执行：

```bash
npm run demo
```

打开 <http://127.0.0.1:8898/demo/index.html>。

本地服务器以仓库根目录为服务根目录，因此 `demo/` 和 `engine/pkg/` 均可访问。可通过设置
`PORT` 或 `HOST` 覆盖默认值。必须使用 HTTP，不能使用 `file://`。

## 单个 69 卡片画廊

演示是一个最小化的、仅用于演示的单一画廊。69 张唯一卡片来自扁平清单
[`pxs-manifest.js`](pxs-manifest.js)，按内容分类：

| 分类 | 卡片数 |
|---|---:|
| 角色、生物与机械 | 7 |
| 世界、建筑与空间 | 20 |
| 物件与材质研究 | 7 |
| 动画与物理 | 4 |
| 特效与动作 | 5 |
| 像素艺术与风格化 | 15 |
| 工具与技术 | 11 |

画廊包含 `indexed_profile.pxs` 的 4 张卡片，并排除重复的独立
`3d_blackhole.pxs` 卡片。旧六标签 / 六面板与营销式面板介绍已移除。

[`pxs-app.js`](pxs-app.js) 是通用控制器。它读取 `pf.dsl.describe`，生成参数与播放
控件，调用 `setParams` / `render`，再通过 `imageData` 显示；它不解析 `.pxs`，也不绘制
场景像素。一个 WASM 实例和一个渲染循环服务整个画廊。懒加载最多同时保留 24 个活动
场景；离屏或被过滤的卡片会被销毁，需要时再加载。VFX 画廊与检查器选片保持联动。

分类与搜索状态通过 `replaceState` 写入 `?category=<id>&q=<text>`。卡片标题使用
`#<card-id>` 深链接，打开后会显示、滚动并加载目标；过滤操作会清除失效的卡片 hash。
VFX `clarity` 只改变 VFX 画廊布局与 VFX 显示模式，不改变其它卡片。

卡片之间通过 `PFPxsApp.createLibraryCache` 共享 library handle，避免并发的
`common` / 嵌套 library 场景重复加载同一个库名。可见性刷新与首帧绘制不再只依赖
`requestAnimationFrame`；hash 深链、过滤、滚动和场景加载也会同步或通过定时器兜底刷新。

## WINDSONG：实时连续沙海朝圣

`scenes/windsong.pxs` 是自包含的 480×270 `.pxs` 源文件，将原创的《风之旅人》式沙海氛围做成一张实时宽卡片
`Windsong · 金色风中的朝圣`。清单中的 `sequence` 让通用控制器在同一画布上连续播放五个内部 2D scene：
`title`（3.0s）、`dune_run`（5.0s）、`ruins`（5.2s）、`gale`（5.2s）、`summit`（8.6s），总计 27 秒并自动循环。
控制器会为每个 scene 独立加载句柄、换算它的本地时钟并在边界无缝切换；整段不需要交互、不需要拆成多张卡片，
也不需要预先录制的 MP4。金色沙海、披风旅人、长围巾、布鳐、石拱符文、光门、风沙与光尘全部由引擎的
sprite、clip、layer、backdrop、particle 与 effect 原语绘制，不使用图片、字体、视频或音频素材。

卡片按内容归入「世界、建筑与空间」，使用 `layout: wide`、`transport: none`（自动播放，无交互控件）和
`loopMs: 27000`；所有像素来自公共 `pf.dsl` 的 `windsong.pxs`。源文件约 63.2 KiB，低于 65,536 字节上限；
它使用 legacy RGBA 渲染色板而非昂贵的索引量化，在 Chromium 与 Firefox 中单卡完整序列均可稳定 60fps 实时播放。

## 空间几何验证

Rig Lab 的车轮现在站立在车轮的 y/z 平面内：slice z 表示轮高，x 表示轮轴厚度，
轮轴沿车辆横向 x 从左侧穿到右侧。前轮转向与轮轴旋转分离，画家排序保证近侧车轮位于
车身前方，远侧车轮在相应转角被正确遮挡。Creature Stage 已检查 0°、45°、90° 转身下的
轮廓、肢体重叠与深度缓冲顺序。

![修正后的直立 Rig Lab 车轮，侧视图](../screenshots/rig-wheels.png)

![修正后的 Rig Lab 车轮，正视图](../screenshots/rig-wheels-front.png)

## 浏览器验证

画廊已在内置 Chromium 与便携版 Firefox 162.0.1 中实际测试。两者均加载全部 69 张卡片，
没有场景、控制台、页面或请求错误。Firefox 中 Indexed Art、Creature Stage、VFX 画廊与修正后
Rig Lab 车轮的 canvas SHA-256 均与预期黄金完全一致。搜索 `Windsong` 只显示一张宽卡片，五个内部
scene 按 27 秒连续自动播放并循环；Chromium 与 Firefox 无头模式下均采样到六个场景阶段，帧率约 60fps，
无交互控件且无报错。

![Firefox 162.0.1 中的 Windsong 连续单卡](../screenshots/windsong-gallery.png)

![Firefox 162.0.1 画廊验证](../screenshots/gallery-firefox.png)

公共 API、参数类型、输出生命周期与故障排除见 [`docs/USAGE.md`](../docs/USAGE.md)。
