# pixel-foundry

Pixel Foundry 的公共 JS 包。`.pxs` 是唯一对外创作与渲染 DSL。包只导出
`loadPixelFoundry`，加载结果只暴露 `pf.version` 与 `pf.dsl`；没有 `pf.raw`、
`pf.memory`、`pf.creature`、`pf.vfx`、`pf.art` 或单 Surface facade。

[English](README.en.md) · [中文](#) · [在线 Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

## 安装

```bash
npm install pixel-foundry
```

## 加载与渲染

```js
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
const canvas = document.querySelector('#output');
const ctx = canvas.getContext('2d', { alpha: false });

const source = `
palette p {
  ink #1a1c2c  sun #ffcd75  white #f4f4f4
}
sprite orb palette=p {
  "..kkk.."
  ".kyyuk."
  ".kywuk."
  ".kyyuk."
  "..kkk.."
}
scene demo 320x180 space=2d {
  params {
    number x = 160 min=0 max=320 step=1
    enum mode = calm values=(calm,storm)
    bool outlined = true
  }
  backdrop gradient from=ink to=sun
  entity orb sprite=orb at=(x,90) scale=2 outline=outlined
}
`;

const handle = pf.dsl.load(source);
if (!handle) throw new Error(pf.dsl.error());

try {
  const { size } = pf.dsl.describe(handle);
  canvas.width = size.width;
  canvas.height = size.height;
  ctx.imageSmoothingEnabled = false;

  // 枚举传字符串，布尔传布尔值；批量更新原子校验。
  pf.dsl.setParams(handle, { x: 220, mode: 'storm', outlined: false });
  if (!pf.dsl.render(handle, 1000)) throw new Error('dsl render failed');
  ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
} finally {
  pf.dsl.destroy(handle);
}
```

`loadPixelFoundry(source?)` 接受 WASM URL/路径、`URL`、`ArrayBuffer` 或
`ArrayBufferView`，默认加载相邻的 `pixel_foundry.wasm`。浏览器必须通过 HTTP 加载。
Node 没有 DOM `ImageData` 时使用 `pf.dsl.pixels(handle)`。

## 公共 `pf.dsl` 表面

- 加载：`loadLibrary`、`destroyLibrary`、`load`、`sceneCount`
- 元数据与参数：`describe`、`setParams`
- 渲染：`render`
- 输出：`pixels`、`indices`、`palette`、`paletteCount`、`uniqueColors`、`size`、`imageData`
- 生命周期与诊断：`destroy`、`error`

`describe(handle)` 返回编译后的场景名、尺寸与 typed parameter descriptor。Demo 据此生成滑块、
枚举下拉框与布尔控件；应用不应在 JS 中解析 `.pxs`。

## 输出通道

- `pixels(handle)`：RGBA `Uint8ClampedArray`。
- `indices(handle)`：indexed 输出的 packed 4/8bpp 索引。
- `palette(handle)`、`paletteCount(handle)`、`uniqueColors(handle)`：indexed 元数据。
- `size(handle)`、`imageData(handle)`：尺寸与浏览器 `ImageData`。
- 所有视图都是借用 WASM scratch；跨渲染保留需 `.slice()`。`legacy` 输出没有活动
  indexed 调色板。

## Indexed Art 组合

Indexed Art 通过 `.pxs` 的闭集 typed `art` 资产与普通 2D 实体创作，不使用
`generator indexed_art`，也没有 `pf.art` facade。七个 stage 字段
`field/material/palette/ramp/animation/dither/output` 全部必填；`output=indexed`
通过现有 `pixels/indices/palette/paletteCount/uniqueColors` getter 返回精确 indexed 帧。
含 Art 的场景由 Art 提供活动 palette，头部不得再写 `palette=`。完整语法见源码仓库的
[唯一 `.pxs` DSL 规范](../../docs/DSL.md#21-组合式-indexed-art-资产-art)。

## 资产库与多场景

```js
const common = pf.dsl.loadLibrary(commonSource);
if (!common) throw new Error(pf.dsl.error());

let handle = 0;
try {
  handle = pf.dsl.load(sceneSource, { library: common, sceneIndex: 1 });
  if (!handle) throw new Error(pf.dsl.error());
  pf.dsl.render(handle, 1000);
} finally {
  if (handle) pf.dsl.destroy(handle);
  pf.dsl.destroyLibrary(common);
}
```

多个或嵌套依赖使用 `{ libraries: [common, leaf] }`。先加载依赖，再销毁依赖库之前的场景。

源码仓库包含唯一 [`.pxs` DSL 规范](../../docs/DSL.md) 与
[使用指南](../../docs/USAGE.md)。这些链接不在 npm 包内。

## 原始 WASM 属于内部接口

```bash
npm install pixel-foundry-wasm
```

```js
import { loadRawPixelFoundry } from 'pixel-foundry-wasm';
const { raw, memory } = await loadRawPixelFoundry();
```

raw 包仅供内部测试、benchmark、ABI 契约与高级宿主使用，不是推荐应用入口。指针与
生命周期规则见源码仓库的[内部 ABI 指南](../../docs/INTERNAL-ABI.md)。
