///|
/// Indexed-art palettes, perceptual colour conversion and deterministic
/// quantization. Packed colours use the same 0xAABBGGRR layout as `Surface`.
pub struct IndexedPalette {
  colors : FixedArray[Int32]
}

///|
pub struct ColorRamp {
  palette : IndexedPalette
  indices : FixedArray[Int32]
}

///|
#derive(Eq)
pub enum DitherMode {
  DitherNone
  DitherBayer4
  DitherFloydSteinberg
}

///|
pub struct IndexedLint {
  unique_colors : Int32
  off_palette_pixels : Int32
  max_error : Double
}

///|
/// Precomputed OKLab coordinates. This is package-private so whole-surface
/// conversion does not repeat the palette transform for every pixel.
priv struct PaletteOklab {
  lab : FixedArray[(Double, Double, Double)]
}

///|
let bayer4 : FixedArray[Int32] = FixedArray::from_array([
  0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5,
])

///|
pub fn IndexedPalette::new(colors : FixedArray[Int32]) -> IndexedPalette {
  { colors, }
}

///|
pub fn IndexedPalette::length(self : IndexedPalette) -> Int32 {
  self.colors.length()
}

///|
/// Out-of-range lookup is transparent, matching `Surface::get_pixel`.
pub fn IndexedPalette::color(self : IndexedPalette, index : Int32) -> Int32 {
  if index < 0 || index >= self.colors.length() {
    TRANSPARENT
  } else {
    self.colors[index]
  }
}

///|
pub fn ColorRamp::new(
  palette : IndexedPalette,
  indices : FixedArray[Int32],
) -> ColorRamp {
  { palette, indices, }
}

///|
/// Sample a piecewise-linear index ramp. Endpoints are inclusive, values
/// outside [0, 1] clamp, and an empty ramp safely returns index zero.
pub fn ColorRamp::sample_index(self : ColorRamp, t : Double) -> Int32 {
  let count = self.indices.length()
  if count == 0 {
    return 0
  }
  if count == 1 || t.is_nan() || t <= 0.0 {
    return self.indices[0]
  }
  if t >= 1.0 {
    return self.indices[count - 1]
  }
  let position = t * (count - 1).to_double()
  let lower = @math.floor(position).to_int()
  let fraction = position - lower.to_double()
  let index = if fraction < 0.5 { lower } else { lower + 1 }
  self.indices[index]
}

///|
fn srgb_to_linear(channel : Int32) -> Double {
  let value = channel.to_double() / 255.0
  if value <= 0.04045 {
    value / 12.92
  } else {
    @math.pow((value + 0.055) / 1.055, 2.4)
  }
}

///|
fn linear_to_srgb(value : Double) -> Double {
  let clamped = if value <= 0.0 {
    0.0
  } else if value >= 1.0 {
    1.0
  } else {
    value
  }
  if clamped <= 0.0031308 {
    clamped * 12.92
  } else {
    1.055 * @math.pow(clamped, 1.0 / 2.4) - 0.055
  }
}

///|
/// Convert packed sRGB to OKLab. Alpha is deliberately not part of the
/// perceptual distance; packed-colour equality still includes alpha.
pub fn srgb_to_oklab(color : Int32) -> (Double, Double, Double) {
  let r = srgb_to_linear(red_of(color))
  let g = srgb_to_linear(green_of(color))
  let b = srgb_to_linear(blue_of(color))
  let l = @math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  let m = @math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  let s = @math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  )
}

///|
/// Convert OKLab to opaque packed sRGB, clamping out-of-gamut channels.
pub fn oklab_to_srgb(l : Double, a : Double, b : Double) -> Int32 {
  let lc = l + 0.3963377774 * a + 0.2158037573 * b
  let mc = l - 0.1055613458 * a - 0.0638541728 * b
  let sc = l - 0.0894841775 * a - 1.2914855480 * b
  let l3 = lc * lc * lc
  let m3 = mc * mc * mc
  let s3 = sc * sc * sc
  let r = linear_to_srgb(
    4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3,
  )
  let g = linear_to_srgb(
    -1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3,
  )
  let b3 = linear_to_srgb(
    -0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3,
  )
  rgb(
    @math.floor(r * 255.0 + 0.5).to_int(),
    @math.floor(g * 255.0 + 0.5).to_int(),
    @math.floor(b3 * 255.0 + 0.5).to_int(),
  )
}

///|
fn PaletteOklab::new(palette : IndexedPalette) -> PaletteOklab {
  let lab : FixedArray[(Double, Double, Double)] = FixedArray::make(
    palette.length(),
    (0.0, 0.0, 0.0),
  )
  for i in 0..<palette.length() {
    lab[i] = srgb_to_oklab(palette.color(i))
  }
  { lab, }
}

///|
/// Returns (index, squared OKLab distance, exact packed-colour hit).
fn nearest_cached(
  palette : IndexedPalette,
  lut : PaletteOklab,
  color : Int32,
) -> (Int32, Double, Bool) {
  let mut best_index = 0
  let mut best_distance = 1.0 / 0.0
  let (l, a, b) = srgb_to_oklab(color)
  for i in 0..<palette.length() {
    if palette.color(i) == color {
      return (i, 0.0, true)
    }
    let (pl, pa, pb) = lut.lab[i]
    let dl = l - pl
    let da = a - pa
    let db = b - pb
    let distance = dl * dl + da * da + db * db
    // Strict comparison preserves the lower index on an exact tie.
    if distance < best_distance {
      best_index = i
      best_distance = distance
    }
  }
  (best_index, best_distance, false)
}

///|
/// Nearest packed colour by squared OKLab distance. Exact hits win first and
/// equal distances choose the lowest index. An empty palette returns zero.
pub fn nearest_palette_index(palette : IndexedPalette, color : Int32) -> Int32 {
  let lut = PaletteOklab::new(palette)
  nearest_cached(palette, lut, color).0
}

///|
fn dither_channel(channel : Int32, offset : Double) -> Int32 {
  let value = @math.floor(channel.to_double() + offset + 0.5)
  if value <= 0.0 {
    0
  } else if value >= 255.0 {
    255
  } else {
    value.to_int()
  }
}

///|
fn quantize_index_cached(
  palette : IndexedPalette,
  lut : PaletteOklab,
  color : Int32,
  x : Int32,
  y : Int32,
  mode : DitherMode,
) -> Int32 {
  let (index, _, exact) = nearest_cached(palette, lut, color)
  if exact || mode != DitherBayer4 {
    return index
  }
  // A one-step ordered perturbation in sRGB, using the same 4x4 matrix as
  // `dither_rect`. Exact palette colours above remain untouched.
  let offset = (bayer4[(y & 3) * 4 + (x & 3)].to_double() - 7.5) / 7.5
  let dithered = rgba(
    dither_channel(red_of(color), offset),
    dither_channel(green_of(color), offset),
    dither_channel(blue_of(color), offset),
    alpha_of(color),
  )
  nearest_cached(palette, lut, dithered).0
}

///|
/// Quantize one colour. Bayer4 uses absolute pixel coordinates. The stateless
/// FloydSteinberg case falls back to nearest; whole-surface conversion in
/// `indexed_output.mbt` performs the actual error diffusion. Alpha-zero
/// policy belongs to the surface/output APIs, which know the transparent index.
pub fn quantize_index(
  palette : IndexedPalette,
  color : Int32,
  x : Int32,
  y : Int32,
  mode : DitherMode,
) -> Int32 {
  let lut = PaletteOklab::new(palette)
  quantize_index_cached(palette, lut, color, x, y, mode)
}

///|
/// Lint packed RGBA pixels against a palette. Unique colours include alpha and
/// fully transparent pixels are not special-cased here. `max_error` is the
/// largest nearest-colour OKLab distance; an empty palette gives infinity for
/// non-empty surfaces. The input surface is never modified.
pub fn lint_surface(surface : Surface, palette : IndexedPalette) -> IndexedLint {
  let values : Array[Int32] = []
  for i in 0..<surface.pixels.length() {
    values.push(surface.pixels[i])
  }
  values.sort()
  let mut unique_colors = 0
  let mut previous = 0
  for i in 0..<values.length() {
    if i == 0 || values[i] != previous {
      unique_colors += 1
      previous = values[i]
    }
  }
  let lut = PaletteOklab::new(palette)
  let mut off_palette_pixels = 0
  let mut max_error = 0.0
  for i in 0..<surface.pixels.length() {
    let (_, distance, exact) = nearest_cached(palette, lut, surface.pixels[i])
    if !exact {
      off_palette_pixels += 1
    }
    let error = distance.sqrt()
    if error > max_error {
      max_error = error
    }
  }
  { unique_colors, off_palette_pixels, max_error, }
}
