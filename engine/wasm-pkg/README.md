# pixel-foundry-wasm

Raw Pixel Foundry WebAssembly artifact and minimal loader. 面向高级/内部集成者的
原始 WASM 产物；普通使用者应选择 `pixel-foundry` 包与 `.pxs` DSL。

## Load / 加载

```js
import { loadRawPixelFoundry } from 'pixel-foundry-wasm';

const { raw, memory } = await loadRawPixelFoundry();
```

The package also exports `./pixel_foundry.wasm` directly. 完整 raw ABI 类型见
`raw.d.ts`，仅用于内部测试、benchmark、ABI 契约与高级宿主。指针、内存所有权、
句柄生命周期与调用顺序见源码仓库的
[Internal ABI guide](../../docs/INTERNAL-ABI.md)；该链接不包含在 npm 包内。

## Verify / 验证

```bash
node engine/scripts/check-raw-abi.mjs
```

The public `pixel-foundry` package does not expose `raw` or `memory`.
公共 `pixel-foundry` 包不暴露 `raw` 或 `memory`。`pf_art_*` raw 导出仅作为 Indexed Art
内部回归 / benchmark oracle；公开创作使用 `.pxs` 的 typed `art` 资产与普通 2D 实体。
