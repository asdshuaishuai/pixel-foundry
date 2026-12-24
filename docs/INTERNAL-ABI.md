# Pixel Foundry Internal ABI / 内部 ABI

[English](#english) · [中文](#中文) · [`.pxs` DSL standard](DSL.md)

> This document is for maintainers, ABI contracts, benchmarks, and advanced hosts.
> Applications should use `pixel-foundry` and the public `pf.dsl` API described in
> [USAGE.en.md](USAGE.en.md). Nothing on this page expands the public API.

## English

### Package and artifact

`pixel-foundry-wasm` is the raw/internal package. It intentionally exposes no
high-level rendering facade:

```js
import { loadRawPixelFoundry } from 'pixel-foundry-wasm';

const { raw, memory } = await loadRawPixelFoundry();
```

`loadRawPixelFoundry(source?)` accepts the same WASM source forms as the public
loader: a URL/path string, `URL`, `ArrayBuffer`, or `ArrayBufferView`. By default
it loads `pixel_foundry.wasm` next to the loader. The package also exports
`./pixel_foundry.wasm` directly.

The source repository keeps the raw artifact and generated declarations in
`engine/wasm-pkg/`; the public package in `engine/pkg/` contains the same WASM
bytes behind `loadPixelFoundry`. Complete generated raw types live in
`engine/wasm-pkg/raw.d.ts` and are checked by:

```bash
node engine/scripts/check-raw-abi.mjs
```

After an intentional ABI change, run the normal `engine/build.sh` pipeline. It
copies the WASM into both packages and regenerates the raw marker block with
`node engine/scripts/check-raw-abi.mjs --write`, then the read-only check should
pass. Manual `--write` is exceptional recovery, not a routine build step. This
does not add raw types to `engine/pkg/index.d.ts`.

### Memory and lifetime rules

- The module is self-contained, has zero imports, and exports one `memory`.
- Raw functions return pointers or packed values into `memory`; there is no
  automatic ownership layer.
- Reacquire `memory.buffer` after any operation that may grow memory. Old typed
  array views become detached when memory grows.
- Framebuffer, index, palette, and debug views are borrowed. Copy with `.slice()`
  or hash immediately before the next render if data must survive it.
- Scene and library handles are 1-based slots, each limited to 32 live handles.
  Destroy scenes before libraries that depend on them, and destroy newer nested
  libraries before their dependencies.
- A `.pxs` source buffer is limited to 65,536 UTF-8 bytes. Reacquire the input
  pointer before each write.

### DSL raw exports

| Export | Purpose |
|---|---|
| `pf_dsl_buffer()` / `pf_dsl_buffer_cap()` | Input pointer and capacity for UTF-8 `.pxs` source bytes |
| `pf_dsl_load(len, width, height)` | Compile scene 0; positive `width`/`height` override scene dimensions |
| `pf_dsl_load_at(len, scene_index, width, height)` | Compile a scene by 0-based index |
| `pf_dsl_scene_count(len)` | Parse the current source and return its scene count |
| `pf_dsl_name_ptr(handle)` / `pf_dsl_name_len(handle)` | Compiled scene name pointer and byte length |
| `pf_dsl_library_load(len)` | Compile a `library <name>` source |
| `pf_dsl_library_scratch()` | Pointer to scratch space for up to 32 library handles |
| `pf_dsl_library_load_with_libraries(len, count)` | Compile a library with dependency handles from scratch |
| `pf_dsl_library_destroy(handle)` | Destroy a library handle |
| `pf_dsl_load_with_library(len, library, width, height)` | Compile scene 0 with one injected library |
| `pf_dsl_load_at_with_library(len, library, scene_index, width, height)` | Compile a scene by index with one injected library |
| `pf_dsl_load_with_libraries(len, count, scene_index, width, height)` | Compile a scene with dependency handles from scratch |
| `pf_dsl_render(handle, time_ms)` | Render at absolute milliseconds; returns 1 on success |
| `pf_dsl_pixels(handle)` | RGBA framebuffer pointer (`0xAABBGGRR`, bytes `[R,G,B,A]`) |
| `pf_dsl_indices(handle)` | Packed 4/8bpp indexed-output pointer |
| `pf_dsl_palette(handle)` / `pf_dsl_palette_count(handle)` | Active indexed palette pointer and color count |
| `pf_dsl_unique_colors(handle)` | Final unique packed RGBA count |
| `pf_dsl_size(handle)` / `pf_dsl_height(handle)` | Framebuffer dimensions |
| `pf_dsl_destroy(handle)` | Destroy a scene handle |
| `pf_dsl_error_ptr()` / `pf_dsl_error_len()` | Most recent diagnostic text pointer and byte length |

A minimal raw scene load, render, read, and destroy cycle:

```js
const source = new TextEncoder().encode(`scene hello 32x24 space=2d {
  backdrop gradient from=#101426 to=#41a6f6
}`);
if (source.length > raw.pf_dsl_buffer_cap()) throw new Error('source too large');
new Uint8Array(memory.buffer, raw.pf_dsl_buffer(), source.length).set(source);

const handle = raw.pf_dsl_load(source.length, 0, 0);
if (!handle) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(memory.buffer, ptr, len)));
}

try {
  if (!raw.pf_dsl_render(handle, 0)) throw new Error('raw render failed');
  const width = raw.pf_dsl_size(handle);
  const height = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(
    memory.buffer,
    raw.pf_dsl_pixels(handle),
    width * height * 4,
  );
  // Consume or copy rgba before another render.
} finally {
  raw.pf_dsl_destroy(handle);
}
```

### Parameter raw exports

Raw parameter setters validate one update at a time. Applications that need an
atomic multi-parameter update should use `pf.dsl.setParams`.

| Export | Purpose |
|---|---|
| `pf_dsl_param_count(handle)` | Number of declared scene parameters |
| `pf_dsl_param_name_ptr()` / `pf_dsl_param_name_len()` | Parameter name bytes |
| `pf_dsl_param_type(handle, index)` | `0=number`, `1=enum`, `2=bool`, `3=reserved string` |
| `pf_dsl_param_default(handle, index)` | Float64 default: number, enum option index, or bool `1/0` |
| `pf_dsl_param_min()` / `pf_dsl_param_max()` / `pf_dsl_param_step()` | Numeric metadata; unspecified values are NaN |
| `pf_dsl_param_value(handle, index)` | Current value in the same Float64 encoding |
| `pf_dsl_param_enum_count(handle, index)` | Enum member count |
| `pf_dsl_param_enum_name_ptr()` / `pf_dsl_param_enum_name_len()` | Enum member bytes |
| `pf_dsl_set_param_number(handle, index, value)` | Validate and set one finite in-range number |
| `pf_dsl_set_param_bool(handle, index, value)` | Validate and set one bool (`0` or `1`) |
| `pf_dsl_set_param_enum(handle, index, value_index)` | Validate and set one enum option index |

Failed setters return `0`, write the diagnostic buffer, and do not mutate the
parameter. The reserved string type has no writable public `.pxs` declaration.

### Indexed Art and VFX raw surfaces

Indexed Art raw exports remain available for internal golden and acceptance
workflows:

| Export | Purpose |
|---|---|
| `pf_art_render(profile, variant, time_ms)` | Generate/reuse a 256×224 keyframe; profile `0/1/2` means 16/32/64 colors; variant bits select palette A/B, ramp 4/8, dither off/on, and animation |
| `pf_art_pixels()` / `pf_art_indices()` / `pf_art_palette()` | Borrowed keyframe RGBA, 8bpp indices, and palette |
| `pf_art_size()` / `pf_art_height()` | Fixed at 256 / 224 |

These `pf_art_*` exports are the raw Indexed Art oracle for internal regression
and benchmark workflows. They are **not** the browser demo implementation path.
Public Art composition uses the closed typed `art` asset and an ordinary 2D
`entity art=<name>` in `.pxs`; the public `pf.dsl` surface is unchanged and no
`pf.art` facade is exposed. Raw profile numbers and variant bits remain internal
oracle encoding, not public DSL syntax.

VFX raw contracts include `pf_vfx_render_lab_cached`, `pf_vfx_field_display`,
and `pf_vfx_generation`. The cached lab export reuses only the canonical effect
field; inspector cards still redraw at the exact requested `timeMs`.
`fieldDisplay` is the pre-composition raw display buffer, and `generation`
advances only after a successful scratch store. These are internal regression
and benchmark surfaces, not public application methods.

## 中文

> 本页面向维护者、ABI 契约、benchmark 与高级宿主。应用应使用
> `pixel-foundry` 和 [USAGE.md](USAGE.md) 中的公共 `pf.dsl` API；本页不扩展公共 API。

### 包与产物

`pixel-foundry-wasm` 是原始/内部包，刻意不提供高层渲染 facade：

```js
import { loadRawPixelFoundry } from 'pixel-foundry-wasm';

const { raw, memory } = await loadRawPixelFoundry();
```

`loadRawPixelFoundry(source?)` 接受 URL/路径字符串、`URL`、`ArrayBuffer` 或
`ArrayBufferView`，默认加载与 loader 同目录的 `pixel_foundry.wasm`。也可直接导入
`./pixel_foundry.wasm`。

源码仓库的原始产物与生成声明位于 `engine/wasm-pkg/`；`engine/pkg/` 公共包通过
`loadPixelFoundry` 暴露同一份 WASM 字节。完整 raw 类型位于
`engine/wasm-pkg/raw.d.ts`，由以下命令校验：

```bash
node engine/scripts/check-raw-abi.mjs
```

只有有意修改 ABI 时才运行正常 `engine/build.sh` 构建流程。它会把 WASM 复制到两个包，
并用 `node engine/scripts/check-raw-abi.mjs --write` 重新生成 raw 标记区，随后只读检查应通过。
手工 `--write` 仅用于异常恢复，不是常规构建步骤。这不会向 `engine/pkg/index.d.ts` 添加 raw 类型。

### 内存与生命周期

- 模块自包含、零 import，只导出一个 `memory`。
- raw 函数返回指向 `memory` 的指针或 packed 值，没有自动所有权层。
- 任何可能增长 memory 的操作之后都要重新获取 `memory.buffer`；旧 typed-array 视图会失效。
- 帧缓冲、索引、调色板与 debug 视图都是借用视图；跨渲染保存需 `.slice()` 或立即哈希。
- 场景与库句柄均为 1-based，各自最多同时存在 32 个。先销毁依赖库的场景，再按新到旧销毁嵌套库。
- 单个 `.pxs` 源缓冲区最多 65,536 UTF-8 字节；每次写入前重新获取输入指针。

### DSL raw 导出

| 导出 | 用途 |
|---|---|
| `pf_dsl_buffer()` / `pf_dsl_buffer_cap()` | UTF-8 `.pxs` 源输入指针与容量 |
| `pf_dsl_load(len, width, height)` | 编译场景 0；正数 `width`/`height` 覆盖场景尺寸 |
| `pf_dsl_load_at(len, scene_index, width, height)` | 按 0-based 索引编译场景 |
| `pf_dsl_scene_count(len)` | 解析当前源并返回场景数 |
| `pf_dsl_name_ptr(handle)` / `pf_dsl_name_len(handle)` | 编译后的场景名指针与字节长度 |
| `pf_dsl_library_load(len)` | 编译 `library <name>` 源 |
| `pf_dsl_library_scratch()` | 最多 32 个库句柄的 scratch 指针 |
| `pf_dsl_library_load_with_libraries(len, count)` | 使用 scratch 中的依赖句柄编译库 |
| `pf_dsl_library_destroy(handle)` | 销毁库句柄 |
| `pf_dsl_load_with_library(len, library, width, height)` | 注入一个库并编译场景 0 |
| `pf_dsl_load_at_with_library(len, library, scene_index, width, height)` | 注入一个库并按索引编译场景 |
| `pf_dsl_load_with_libraries(len, count, scene_index, width, height)` | 使用 scratch 中的多个依赖库编译场景 |
| `pf_dsl_render(handle, time_ms)` | 按绝对毫秒时间渲染，成功返回 1 |
| `pf_dsl_pixels(handle)` | RGBA 帧缓冲指针（`0xAABBGGRR`，字节 `[R,G,B,A]`） |
| `pf_dsl_indices(handle)` | packed 4/8bpp indexed 输出指针 |
| `pf_dsl_palette(handle)` / `pf_dsl_palette_count(handle)` | 活动 indexed 调色板指针与颜色数 |
| `pf_dsl_unique_colors(handle)` | 最终唯一 packed RGBA 数 |
| `pf_dsl_size(handle)` / `pf_dsl_height(handle)` | 帧缓冲尺寸 |
| `pf_dsl_destroy(handle)` | 销毁场景句柄 |
| `pf_dsl_error_ptr()` / `pf_dsl_error_len()` | 最近诊断文本指针与字节长度 |

最小 raw 场景加载、渲染、读取与销毁流程：

```js
const source = new TextEncoder().encode(`scene hello 32x24 space=2d {
  backdrop gradient from=#101426 to=#41a6f6
}`);
if (source.length > raw.pf_dsl_buffer_cap()) throw new Error('source too large');
new Uint8Array(memory.buffer, raw.pf_dsl_buffer(), source.length).set(source);

const handle = raw.pf_dsl_load(source.length, 0, 0);
if (!handle) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(memory.buffer, ptr, len)));
}

try {
  if (!raw.pf_dsl_render(handle, 0)) throw new Error('raw render failed');
  const width = raw.pf_dsl_size(handle);
  const height = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(
    memory.buffer,
    raw.pf_dsl_pixels(handle),
    width * height * 4,
  );
  // 在下一次渲染前消费或复制 rgba。
} finally {
  raw.pf_dsl_destroy(handle);
}
```

### 参数 raw 导出

raw 参数 setter 一次只校验并更新一个参数。需要原子批量更新时使用
`pf.dsl.setParams`。

| 导出 | 用途 |
|---|---|
| `pf_dsl_param_count(handle)` | 场景参数数量 |
| `pf_dsl_param_name_ptr()` / `pf_dsl_param_name_len()` | 参数名字节 |
| `pf_dsl_param_type(handle, index)` | `0=number`、`1=enum`、`2=bool`、`3=保留 string` |
| `pf_dsl_param_default(handle, index)` | Float64 默认值：数值、枚举选项索引或布尔 `1/0` |
| `pf_dsl_param_min()` / `pf_dsl_param_max()` / `pf_dsl_param_step()` | 数值元数据；未指定时为 NaN |
| `pf_dsl_param_value(handle, index)` | 当前值，采用相同 Float64 编码 |
| `pf_dsl_param_enum_count(handle, index)` | 枚举成员数 |
| `pf_dsl_param_enum_name_ptr()` / `pf_dsl_param_enum_name_len()` | 枚举成员字节 |
| `pf_dsl_set_param_number(handle, index, value)` | 校验并设置一个有限范围内数值 |
| `pf_dsl_set_param_bool(handle, index, value)` | 校验并设置一个布尔值（`0` 或 `1`） |
| `pf_dsl_set_param_enum(handle, index, value_index)` | 校验并设置一个枚举选项索引 |

setter 失败返回 `0`，写入诊断缓冲且不修改参数。保留 string 类型没有可写的公共
`.pxs` 声明。

### Indexed Art 与 VFX raw 表面

Indexed Art raw 导出保留给内部黄金与验收工作流：

| 导出 | 用途 |
|---|---|
| `pf_art_render(profile, variant, time_ms)` | 生成/复用 256×224 关键帧；profile `0/1/2` 对应 16/32/64 色；variant bit 选择调色板 A/B、ramp 4/8、抖动开关与动画 |
| `pf_art_pixels()` / `pf_art_indices()` / `pf_art_palette()` | 借用关键帧 RGBA、8bpp 索引与调色板 |
| `pf_art_size()` / `pf_art_height()` | 固定为 256 / 224 |

这些 `pf_art_*` 导出是供内部回归与 benchmark 工作流使用的原始 Indexed Art
oracle，**不是**浏览器演示的实现路径。公开的 Art 构图使用闭集 typed `art` 资产与
`.pxs` 中普通 2D `entity art=<name>`；公共 `pf.dsl` 表面保持不变，也不暴露
`pf.art` facade。raw profile 数字与 variant bit 仍属于内部 oracle 编码，不是公开
DSL 语法。

VFX raw 契约包括 `pf_vfx_render_lab_cached`、`pf_vfx_field_display` 与
`pf_vfx_generation`。cached lab 只复用规范 effect field，检查器卡片仍按精确
`timeMs` 重绘。`fieldDisplay` 是合成前的 raw display 缓冲，`generation` 只在成功
写入 scratch 后递增。这些都是内部回归与 benchmark 表面，不是公共应用方法。
