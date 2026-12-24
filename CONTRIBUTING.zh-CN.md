# 为 Pixel Foundry 贡献

[English](CONTRIBUTING.md) · 中文

感谢你的贡献。Pixel Foundry 是一个确定性的 CPU 软件渲染器；请确保变更与像素引擎基线保持一致。

## 开发环境搭建

1. 安装 MoonBit 和 Node.js 22+。
2. 在仓库根目录运行 `npm run verify`。
3. 运行 `npm run demo`，然后打开 <http://127.0.0.1:8898/demo/index.html>。

## 仓库结构

- `engine/`：MoonBit 引擎、公共/内部 WASM 包、测试和验证脚本。
- `demo/`：无依赖的浏览器演示；扁平清单 `demo/pxs-manifest.js` 生成单个 69 卡片画廊，由通用 `demo/pxs-app.js` 控制器驱动。懒加载最多同时保留 24 个活动场景，并销毁离屏或被过滤的卡片。
- `docs/`：唯一 DSL 规范、公共使用指南、内部 ABI 与研究文档。
- `screenshots/`：生成的视觉验收证据。

## 贡献准则

- 确保每个 MoonBit `.mbt` 文件不超过 500 行。
- 保持确定性输出以及调色板/索引契约。
- 不要向引擎添加 GPU/WebGPU/WebGL、运行时神经推理、外部资产或运行时依赖。
- 公共包只暴露 `loadPixelFoundry`、`pf.version` 与 `pf.dsl`。不要重新加入已删除的 facade，也不要向公共包添加 raw `pf.raw` / `pf.memory`。
- `.pxs` 是唯一对外创作/渲染 DSL。`docs/DSL.md` 是唯一规范，`docs/DSL.en.md` 必须对齐；不要把解析或场景绘制移到 JS。
- generator 的操作/字段契约与 typed 资产 stage 集合必须保持闭集。公开 Art 使用 typed `art` 资产与普通 2D 实体，而不是 `generator indexed_art` 路径。修改时同步更新唯一 DSL 规范、公共用法示例及中英文版本。
- raw ABI 指南集中在 `docs/INTERNAL-ABI.md`，生成的 raw 类型位于 `engine/wasm-pkg/raw.d.ts`。`engine/build.sh` 会在复制 WASM 后重新生成这些类型；不要手工编辑生成的标记区。
- 仅通过经过审阅的候选（candidate）/差异（diff）/清单（manifest）/晋升（promote）生命周期，更新相关的回归黄金基准。
- 提交拉取请求前运行 `npm run api:check`、`npm run docs:check`、
  `npm run demo:contract`、`npm run demo:check`、`npm run accept:pxs`、
  `npm run art:accept` 与 `npm run verify`。`accept:pxs` 覆盖 69 张唯一卡片与
  235 次冻结黄金比较。`demo:contract`、`demo:check`、`accept:pxs` 与
  `art:accept` 也包含在 `verify` / `verify:ci` 中；`demo:check` 紧随
  `demo:contract`，`art:accept` 在 `accept:pxs` 之后运行，是组合式 Art 回归门禁。
- 保持文档和示例与 `engine/pkg/index.d.ts` 同步。

## 许可证

贡献按 Apache License 2.0 授权。请参阅 [`LICENSE`](LICENSE)。
