# Pixel Foundry 引擎

[English](README.md) · 中文

MoonBit 引擎、`.pxs` 编译器/运行时、原生能力样例，以及单个自包含的 WebAssembly 产物。

## 公共包与内部包

- `pkg/`：公共 npm 包 `pixel-foundry`；只导出 `loadPixelFoundry`，加载结果只有
  `pf.version` 与 `pf.dsl`。
- `wasm-pkg/`：内部 npm 包 `pixel-foundry-wasm`；导出 `loadRawPixelFoundry`，返回
  `{ raw, memory }`，用于 ABI 测试、benchmark 与高级宿主。

`.pxs` 是唯一对外创作/渲染 DSL。正常应用使用 `pf.dsl`；raw 指针与内存不属于公共 API。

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

发布产物为 `engine/pkg/pixel_foundry.wasm`；公共 JS/TypeScript 封装为
`engine/pkg/index.js` / `engine/pkg/index.d.ts`。`engine/build.sh` 会把同一份 WASM 字节复制到
`engine/wasm-pkg/`，并通过 `check-raw-abi.mjs --write` 重新生成
`engine/wasm-pkg/raw.d.ts`，因此成功构建会让公共包与内部包保持一致。

## 验证

```bash
npm run check
npm test
npm run abi
npm run api:check
npm run docs:check
npm run demo:contract
npm run demo:check
npm run accept:pxs
npm run art:accept
npm run smoke
npm run preflight
npm run test:vfx
npm run test:js
```

`npm run verify` 会基于本地全新构建的发布版本运行完整验证序列，包括
`demo:contract`、紧随其后的 `demo:check`、`accept:pxs` 以及紧随 `accept:pxs`
运行的组合式 Art 门禁 `art:accept`。
CI 使用 `npm run verify:ci`：先编译发布源码，再校验已提交的 WASM，以执行哈希冻结的契约，避免 MoonBit 编译器版本漂移使已审阅的黄金基准失效。MoonBit 源文件保持在 500 行以内；渲染采用确定性的 CPU 软件光栅化，不使用 GPU、运行时神经推理、外部资产或运行时依赖。

## 目录结构

- `*.mbt`：引擎、DSL、演示 generator、原生样例和白盒测试。
- `pkg/`：公共 `pixel-foundry` 包。
- `wasm-pkg/`：内部 `pixel-foundry-wasm` 包与生成的 raw ABI 类型。
- `scripts/`：冒烟测试、验收、ABI/API/文档检查、回归和基准测试工具。
- `examples/`：极简 JS SDK 示例。

完整用法见仓库根目录的 [`README.md`](../README.md)、唯一
[`.pxs` DSL 规范](../docs/DSL.md) 与[使用指南](../docs/USAGE.md)。raw ABI 细节集中记录在
[`docs/INTERNAL-ABI.md`](../docs/INTERNAL-ABI.md)。
