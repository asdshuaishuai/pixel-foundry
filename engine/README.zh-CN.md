# Pixel Foundry 引擎

[English](README.md) · 中文

MoonBit 引擎、`.pxs` DSL 运行时、Creature Foundry、VFX Foundry，以及单个自包含的 WebAssembly 产物。

## 构建

在仓库根目录执行：

```bash
npm run build
```

或直接执行：

```bash
moon -C engine build --target wasm --release
bash engine/build.sh
```

发布产物为 `engine/pkg/pixel_foundry.wasm`；JS/TypeScript 封装为 `engine/pkg/index.js` / `engine/pkg/index.d.ts`。

## 验证

```bash
npm run check
npm test
npm run abi
npm run smoke
npm run preflight
npm run test:vfx
npm run test:js
```

`npm run verify` 会基于本地全新构建的发布版本运行完整验证序列。
CI 使用 `npm run verify:ci`：先编译发布源码，再校验已提交的 WASM，以执行哈希冻结的契约，避免 MoonBit 编译器版本漂移使已审阅的黄金基准失效。MoonBit 源文件保持在 500 行以内；渲染采用确定性的 CPU 软件光栅化，不使用 GPU、运行时神经推理、外部资产或运行时依赖。

## 目录结构

- `*.mbt`：引擎、DSL、演示界面和白盒测试。
- `pkg/`：可发布的 `pixel-foundry-wasm` 包。
- `scripts/`：冒烟测试、验收、ABI、回归和基准测试工具。
- `examples/`：极简 JS SDK 示例。

有关完整用法，请参阅仓库根目录的 [`README.md`](../README.md) 和 [`docs/USAGE.md`](../docs/USAGE.md)。
