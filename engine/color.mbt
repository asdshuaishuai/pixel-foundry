///|
/// Colours are packed 32-bit ints laid out as 0xAABBGGRR, so that in the
/// little-endian WebAssembly linear memory their bytes read [R, G, B, A]
/// (exactly what Canvas ImageData expects).
pub const TRANSPARENT : Int32 = 0

///|
pub fn rgba(r : Int32, g : Int32, b : Int32, a : Int32) -> Int32 {
  ((a & 0xFF) << 24) | ((b & 0xFF) << 16) | ((g & 0xFF) << 8) | (r & 0xFF)
}

///|
pub fn rgb(r : Int32, g : Int32, b : Int32) -> Int32 {
  rgba(r, g, b, 255)
}

///|
pub fn alpha_of(c : Int32) -> Int32 {
  (c >> 24) & 0xFF
}

///|
pub fn red_of(c : Int32) -> Int32 {
  c & 0xFF
}

///|
pub fn green_of(c : Int32) -> Int32 {
  (c >> 8) & 0xFF
}

///|
pub fn blue_of(c : Int32) -> Int32 {
  (c >> 16) & 0xFF
}

///|
pub fn with_alpha(c : Int32, a : Int32) -> Int32 {
  (c & 0xFFFFFF) | ((a & 0xFF) << 24)
}

///|
fn round_int(x : Double) -> Int32 {
  @math.floor(x + 0.5).to_int()
}

///|
/// Source-over composite of straight-alpha colours.
pub fn blend(src : Int32, dst : Int32) -> Int32 {
  let sa = alpha_of(src)
  if sa == 0 {
    return dst
  }
  if sa == 255 {
    return src
  }
  let da = alpha_of(dst)
  if da == 0 {
    return src
  }
  let sw = sa.to_double()
  let dw = da.to_double() * (255.0 - sw) / 255.0
  let out_a = sw + dw
  if out_a <= 0.0 {
    return TRANSPARENT
  }
  let r = round_int(
    (red_of(src).to_double() * sw + red_of(dst).to_double() * dw) / out_a,
  )
  let g = round_int(
    (green_of(src).to_double() * sw + green_of(dst).to_double() * dw) / out_a,
  )
  let b = round_int(
    (blue_of(src).to_double() * sw + blue_of(dst).to_double() * dw) / out_a,
  )
  rgba(r, g, b, round_int(out_a))
}

///|
/// Source-over composite when the destination is known to be opaque. This is
/// the integer form of `blend` for da == 255, including its round-half-up
/// channel rounding, and always returns an opaque colour.
pub fn blend_over_opaque(src : Int32, dst : Int32) -> Int32 {
  let sa = alpha_of(src)
  if sa == 0 {
    return dst
  }
  if sa == 255 {
    return src
  }
  let inverse = 255 - sa
  let r = (red_of(src) * sa + red_of(dst) * inverse + 127) / 255
  let g = (green_of(src) * sa + green_of(dst) * inverse + 127) / 255
  let b = (blue_of(src) * sa + blue_of(dst) * inverse + 127) / 255
  rgb(r, g, b)
}

///|
pub fn mix(c1 : Int32, c2 : Int32, t : Double) -> Int32 {
  let k = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
  let r = round_int(
    red_of(c1).to_double() + (red_of(c2) - red_of(c1)).to_double() * k,
  )
  let g = round_int(
    green_of(c1).to_double() + (green_of(c2) - green_of(c1)).to_double() * k,
  )
  let b = round_int(
    blue_of(c1).to_double() + (blue_of(c2) - blue_of(c1)).to_double() * k,
  )
  let a = round_int(
    alpha_of(c1).to_double() + (alpha_of(c2) - alpha_of(c1)).to_double() * k,
  )
  rgba(r, g, b, a)
}

///|
/// Layer blend modes for `blend_with_mode` / `Surface::set_pixel_mode`.
pub const BLEND_NORMAL : Int32 = 0

///|
pub const BLEND_ADD : Int32 = 1

///|
pub const BLEND_MULTIPLY : Int32 = 2

///|
pub const BLEND_SCREEN : Int32 = 3

///|
/// Composite straight-alpha `src` over `dst` using a blend mode.
/// Non-normal modes keep destination alpha (falling back to normal when the
/// destination is transparent) and scale the source contribution by its alpha.
pub fn blend_with_mode(src : Int32, dst : Int32, mode : Int32) -> Int32 {
  if mode == BLEND_NORMAL {
    return blend(src, dst)
  }
  let sa = alpha_of(src)
  if sa == 0 {
    return dst
  }
  let da = alpha_of(dst)
  if da == 0 {
    return blend(src, dst)
  }
  let k = sa.to_double() / 255.0
  let sr = red_of(src).to_double()
  let sg = green_of(src).to_double()
  let sb = blue_of(src).to_double()
  let dr = red_of(dst).to_double()
  let dg = green_of(dst).to_double()
  let db = blue_of(dst).to_double()
  let mut rr = dr
  let mut rg = dg
  let mut rb = db
  if mode == BLEND_ADD {
    rr = dr + sr * k
    rg = dg + sg * k
    rb = db + sb * k
  } else if mode == BLEND_MULTIPLY {
    rr = dr + (dr * sr / 255.0 - dr) * k
    rg = dg + (dg * sg / 255.0 - dg) * k
    rb = db + (db * sb / 255.0 - db) * k
  } else if mode == BLEND_SCREEN {
    let tr = 255.0 - (255.0 - dr) * (255.0 - sr) / 255.0
    let tg = 255.0 - (255.0 - dg) * (255.0 - sg) / 255.0
    let tb = 255.0 - (255.0 - db) * (255.0 - sb) / 255.0
    rr = dr + (tr - dr) * k
    rg = dg + (tg - dg) * k
    rb = db + (tb - db) * k
  } else {
    return blend(src, dst)
  }
  let cr = if rr < 0.0 { 0 } else if rr > 255.0 { 255 } else { round_int(rr) }
  let cg = if rg < 0.0 { 0 } else if rg > 255.0 { 255 } else { round_int(rg) }
  let cb = if rb < 0.0 { 0 } else if rb > 255.0 { 255 } else { round_int(rb) }
  rgba(cr, cg, cb, da)
}
