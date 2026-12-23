///|
/// Conversion between regular RGBA surfaces and palette-indexed output.
pub struct IndexedOutput {
  frame : IndexedSurface
  palette : IndexedPalette
  lint : IndexedLint
}

///|
fn valid_transparent_index(
  palette : IndexedPalette,
  capacity : Int32,
  index : Int32,
) -> Int32 {
  if palette.length() > 0 &&
    index >= 0 &&
    index < palette.length() &&
    index < capacity {
    index
  } else {
    0
  }
}

///|
fn add_error(
  target : (Double, Double, Double),
  residual : (Double, Double, Double),
  weight : Double,
) -> (Double, Double, Double) {
  (
    target.0 + residual.0 * weight,
    target.1 + residual.1 * weight,
    target.2 + residual.2 * weight,
  )
}

///|
fn floyd_steinberg_indices(
  src : Surface,
  palette : IndexedPalette,
  lut : PaletteOklab,
  transparent_index : Int32,
  output : FixedArray[Int32],
) -> Unit {
  let width = src.width
  let height = src.height
  let mut current = FixedArray::make(width, (0.0, 0.0, 0.0))
  let mut next = FixedArray::make(width, (0.0, 0.0, 0.0))
  for y in 0..<height {
    for x in 0..<width {
      next[x] = (0.0, 0.0, 0.0)
    }
    let base = y * width
    for x in 0..<width {
      let color = src.pixels[base + x]
      // Transparent pixels neither absorb nor propagate quantization error.
      if alpha_of(color) == 0 {
        output[base + x] = transparent_index
        continue
      }
      let (l, a, b) = srgb_to_oklab(color)
      let (el, ea, eb) = current[x]
      let adjusted = oklab_to_srgb(l + el, a + ea, b + eb)
      let chosen = nearest_cached(palette, lut, adjusted).0
      output[base + x] = chosen
      let (pl, pa, pb) = lut.lab[chosen]
      let residual = (l + el - pl, a + ea - pa, b + eb - pb)
      if x + 1 < width {
        current[x + 1] = add_error(current[x + 1], residual, 7.0 / 16.0)
      }
      if y + 1 < height {
        if x > 0 {
          next[x - 1] = add_error(next[x - 1], residual, 3.0 / 16.0)
        }
        next[x] = add_error(next[x], residual, 5.0 / 16.0)
        if x + 1 < width {
          next[x + 1] = add_error(next[x + 1], residual, 1.0 / 16.0)
        }
      }
    }
    let previous = current
    current = next
    next = previous
  }
}

///|
fn quantize_indices(
  src : Surface,
  palette : IndexedPalette,
  mode : DitherMode,
  transparent_index : Int32,
) -> FixedArray[Int32] {
  let output = FixedArray::make(src.pixels.length(), 0)
  if palette.length() == 0 {
    return output
  }
  let lut = PaletteOklab::new(palette)
  if mode == DitherFloydSteinberg {
    floyd_steinberg_indices(src, palette, lut, transparent_index, output)
    return output
  }
  for y in 0..<src.height {
    let base = y * src.width
    for x in 0..<src.width {
      let color = src.pixels[base + x]
      output[base + x] = if alpha_of(color) == 0 {
        transparent_index
      } else {
        quantize_index_cached(palette, lut, color, x, y, mode)
      }
    }
  }
  output
}

///|
/// Pure RGBA-to-indexed conversion. Alpha-zero pixels map to
/// `transparent_index`; callers should point that index at an alpha-zero
/// palette entry to preserve transparency. Invalid transparent indices fall
/// back to zero. Invalid bpp/palette capacity or allocation failure yields an
/// empty frame. Lint describes the original RGBA source before quantization.
pub fn index_surface(
  src : Surface,
  palette : IndexedPalette,
  bpp : Int32,
  mode : DitherMode,
  transparent_index : Int32,
) -> IndexedOutput {
  let lint = lint_surface(src, palette)
  let transparent = valid_transparent_index(
    palette,
    index_capacity(bpp),
    transparent_index,
  )
  match IndexedSurface::try_new(src.width, src.height, bpp, palette) {
    Some(frame) => {
      frame.transparent_index = transparent
      let indices = quantize_indices(src, palette, mode, transparent)
      for y in 0..<src.height {
        let base = y * src.width
        for x in 0..<src.width {
          frame.set_index(x, y, indices[base + x])
        }
      }
      { frame, palette, lint, }
    }
    None => { frame: IndexedSurface::empty(), palette, lint, }
  }
}

///|
/// Final DSL/output path: replace every RGBA pixel with its palette colour,
/// ignoring the source clip. Returns source lint, not post-quantization lint.
/// Alpha-zero input expands to the palette's `transparent_index` entry, so that
/// entry should itself be transparent; other pixels inherit palette alpha.
pub fn quantize_surface_in_place(
  src : Surface,
  palette : IndexedPalette,
  mode : DitherMode,
  transparent_index : Int32,
) -> IndexedLint {
  let lint = lint_surface(src, palette)
  let transparent = valid_transparent_index(
    palette,
    palette.length(),
    transparent_index,
  )
  let indices = quantize_indices(src, palette, mode, transparent)
  for i in 0..<src.pixels.length() {
    src.pixels[i] = palette.color(indices[i])
  }
  lint
}

///|
/// Count distinct packed RGBA values, including alpha. The input is unchanged.
pub fn unique_rgba_colors(surface : Surface) -> Int32 {
  let values : Array[Int32] = []
  for i in 0..<surface.pixels.length() {
    values.push(surface.pixels[i])
  }
  values.sort()
  let mut count = 0
  let mut previous = 0
  for i in 0..<values.length() {
    if i == 0 || values[i] != previous {
      count += 1
      previous = values[i]
    }
  }
  count
}
