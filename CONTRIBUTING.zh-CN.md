# 为 Pixel Foundry 贡献

[English](CONTRIBUTING.md) · 中文

感谢你的贡献。Pixel Foundry 是一个确定性的 CPU 软件渲染器；请确保变更与像素引擎基线保持一致。

## 开发环境搭建

1. 安装 MoonBit 和 Node.js 22+。
2. 在仓库根目录运行 `npm run verify`。
3. 运行 `npm run demo`，然后打开 <http://127.0.0.1:8898/demo/index.html>。

## 仓库结构

- `engine/`：MoonBit 引擎、WASM 包、测试和验证脚本。
- `demo/`：无依赖的浏览器演示。
- `docs/`：DSL、使用文档和研究文档。
- `screenshots/`：生成的视觉验收截图。

## 贡献准则

- 确保每个 MoonBit `.mbt` 文件不超过 500 行。
- 保持确定性输出以及调色板/索引契约。
- 不要向引擎添加 GPU/WebGPU/WebGL、运行时神经推理、外部资产或运行时依赖。
- 仅通过经过审阅的候选（candidate）/差异（diff）/清单（manifest）/晋升（promote）生命周期，更新相关的回归黄金基准。
- 提交拉取请求前运行 `npm run verify`。
- 保持文档和示例与 `engine/pkg/index.d.ts` 同步。

## 许可证

贡献按 Apache License 2.0 授权。请参阅 [`LICENSE`](LICENSE)。
