语言：简体中文 · [English](THIRD-PARTY-NOTICES.md)

# 第三方声明

Pixel Foundry 本身采用 Apache License 2.0 许可；详见
[`../LICENSE`](../LICENSE)。下列第三方内容保留各自的许可证和署名信息。

Pixel Foundry 的生物表演与特效研究参考了以下采用 MIT 许可的作品。Pixel Foundry
中的实现是对文档所载技术的原创 MoonBit 适配，并非导入的 JavaScript 模块。

## Pixelfx

- 项目：https://github.com/patch-gg/pixelfx
- Copyright (c) 2026 Patch
- Copyright (c) 2026 Hugo Duprez

Pixel Foundry 的原创 MoonBit 特效库改编了以下文档化理念：纯时间驱动特效、具名事件时间线、独立的
30 fps 特效时钟、加性光照、解析粒子，以及与事件对齐的视觉质量检查。独立的 VFX Foundry
注册表通过原创且忠实于原作的 MoonBit 实现方案，重新实现了完整的公开特效目录，涵盖 21
个类别。生物画廊使用原创几何和配色移植了参考轮廓、场景层次和动作；项目不包含 Pixelfx
的精灵数组或 JavaScript 模块。

Pixel Foundry 的原创 MoonBit 生物基础形态改编了以下文档化理念：以轮廓为先的重叠形体、固定关节层级、沿脊柱传播的波动、存在相位滞后的次级运动、细微的面部动画，以及植物叶片和花瓣塑形。所有几何、动画关键帧、配色和
MoonBit 代码均为原创；项目不包含 Pixelfx 的精灵数组或 JavaScript 模块。

Pixelfx 注明，其 `src/core/sim.js` 和 `src/core/act.js` 改编自以下两个上游来源：

### Sprite Fusion 像素艺术 VFX

- https://www.spritefusion.com/pixel-art-vfx
- Copyright (c) 2026 Hugo Duprez
- 参考内容涉及粒子功能定位、光照衰减、冲击动作编排和模拟碎片。

### Hollow Crown

- https://github.com/rehan-remade/hollow-crown
- Copyright (c) 2026 rehan-remade
- 参考内容涉及 12 fps 姿态保持、命中定格、镜头震动和弹簧式目标反应。

## MIT 许可证（MIT License）

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
