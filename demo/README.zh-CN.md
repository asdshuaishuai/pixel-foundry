# Pixel Foundry 演示

[English](README.md) · 中文

Pixel Foundry 引擎的静态浏览器演示。该演示没有构建步骤，也没有运行时依赖；它从 `../engine/pkg/` 加载自包含的 WASM 包。

## 运行

在仓库根目录执行：

```bash
npm run demo
```

打开 <http://127.0.0.1:8898/demo/index.html>。

在线演示：<https://asdshuaishuai.github.io/pixel-foundry/demo/index.html>。

本地服务器以仓库根目录为服务根目录，因此 `demo/` 和 `engine/pkg/` 均可访问。可通过设置 `PORT` 或 `HOST` 覆盖默认值。

## 面板

- Engine Labs（引擎实验室）
- `.pxs` DSL 画廊
- 原生 3D 展示
- Indexed Art（索引艺术）
- Creature Foundry（生物工坊）
- VFX Foundry（特效工坊）

有关控件、清晰度模式、种子/搜索、临时缓冲区（scratch）的生命周期和故障排除，请参阅 [`docs/USAGE.md`](../docs/USAGE.md)。
