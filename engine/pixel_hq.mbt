///|
/// Deterministic edge-directed pixel-art upscaling (HQ2x / HQ3x / HQ4x).
/// Neighbour similarity uses integer YUV Manhattan distance, so decisions are
/// identical across runtimes. Each source pixel expands into an s×s block;
/// diagonal edges cut subpixel corner triangles toward the matching neighbour
/// region, while horizontal/vertical edges and isolated pixels stay crisp.
const HQ_FACTOR_MIN : Int32 = 2

///|
const HQ_FACTOR_MAX : Int32 = 4

///|
const HQ_MAX_DIM : Int32 = 4096

///|
const HQ_YUV_THRESHOLD : Int32 = 48

///|
const HQ_ALPHA_THRESHOLD : Int32 = 16

///|
priv struct HqYuv {
  y : Int32
  u : Int32
  v : Int32
}

///|
fn hq_abs(v : Int32) -> Int32 {
  if v < 0 {
    -v
  } else {
    v
  }
}

///|
fn hq_yuv(color : Int32) -> HqYuv {
  let r = red_of(color)
  let g = green_of(color)
  let b = blue_of(color)
  {
    y: (299 * r + 587 * g + 114 * b) / 1000,
    u: (-147 * r - 289 * g + 436 * b) / 1000,
    v: (615 * r - 515 * g - 100 * b) / 1000,
  }
}

///|
/// True when two pixels belong to the same visual region for HQ edge tests.
pub fn hq_similar(a : Int32, b : Int32) -> Bool {
  if a == b {
    return true
  }
  let alpha_a = alpha_of(a)
  let alpha_b = alpha_of(b)
  if alpha_a == 0 && alpha_b == 0 {
    return true
  }
  if hq_abs(alpha_a - alpha_b) > HQ_ALPHA_THRESHOLD {
    return false
  }
  let ca = hq_yuv(a)
  let cb = hq_yuv(b)
  hq_similar_yuv(a, b, ca, cb)
}

///|
fn hq_similar_yuv(a : Int32, b : Int32, ca : HqYuv, cb : HqYuv) -> Bool {
  if a == b {
    return true
  }
  let alpha_a = alpha_of(a)
  let alpha_b = alpha_of(b)
  if alpha_a == 0 && alpha_b == 0 {
    return true
  }
  if hq_abs(alpha_a - alpha_b) > HQ_ALPHA_THRESHOLD {
    return false
  }
  hq_abs(ca.y - cb.y) + hq_abs(ca.u - cb.u) + hq_abs(ca.v - cb.v) <=
  HQ_YUV_THRESHOLD
}

///|
fn hq_at(src : Surface, x : Int32, y : Int32) -> Int32 {
  let cx = if x < 0 { 0 } else if x >= src.width { src.width - 1 } else { x }
  let cy = if y < 0 { 0 } else if y >= src.height { src.height - 1 } else { y }
  src.pixels[cy * src.width + cx]
}

///|
/// Corner cut data for one source pixel. Each cut is enabled when the cell
/// lies on a diagonal colour boundary and the adjacent side neighbours agree.
priv struct HqCuts {
  mut nw : Bool
  mut ne : Bool
  mut sw : Bool
  mut se : Bool
  mut col_nw : Int32
  mut col_ne : Int32
  mut col_sw : Int32
  mut col_se : Int32
}

///|
fn hq_yuv_row(src : Surface, y : Int32) -> FixedArray[HqYuv] {
  let row = FixedArray::make(src.width, hq_yuv(0))
  let cy = if y < 0 { 0 } else if y >= src.height { src.height - 1 } else { y }
  let base = cy * src.width
  for x in 0..<src.width {
    row[x] = hq_yuv(src.pixels[base + x])
  }
  row
}

///|
fn hq_cell(
  src : Surface,
  x : Int32,
  y : Int32,
  prev : FixedArray[HqYuv],
  curr : FixedArray[HqYuv],
  next : FixedArray[HqYuv],
) -> (Int32, HqCuts) {
  let c = hq_at(src, x, y)
  let n = hq_at(src, x, y - 1)
  let s = hq_at(src, x, y + 1)
  let w = hq_at(src, x - 1, y)
  let e = hq_at(src, x + 1, y)
  let wx = if x <= 0 { 0 } else { x - 1 }
  let ex = if x >= src.width - 1 { src.width - 1 } else { x + 1 }
  let cuts : HqCuts = {
    nw: false,
    ne: false,
    sw: false,
    se: false,
    col_nw: c,
    col_ne: c,
    col_sw: c,
    col_se: c,
  }
  // A diagonal separator must cross both the vertical and horizontal axes.
  // Reuse each center comparison instead of recomputing it for every corner.
  if !hq_similar_yuv(n, s, prev[x], next[x]) &&
    !hq_similar_yuv(w, e, curr[wx], curr[ex]) {
    let n_diff_c = !hq_similar_yuv(n, c, prev[x], curr[x])
    let w_diff_c = !hq_similar_yuv(w, c, curr[wx], curr[x])
    let s_diff_c = !hq_similar_yuv(s, c, next[x], curr[x])
    if n_diff_c && hq_similar_yuv(n, w, prev[x], curr[wx]) {
      cuts.nw = true
      cuts.col_nw = mix(n, w, 0.5)
    }
    if n_diff_c && hq_similar_yuv(n, e, prev[x], curr[ex]) {
      cuts.ne = true
      cuts.col_ne = mix(n, e, 0.5)
    }
    if w_diff_c && hq_similar_yuv(w, s, curr[wx], next[x]) {
      cuts.sw = true
      cuts.col_sw = mix(w, s, 0.5)
    }
    if s_diff_c && hq_similar_yuv(s, e, next[x], curr[ex]) {
      cuts.se = true
      cuts.col_se = mix(s, e, 0.5)
    }
  }
  (c, cuts)
}

///|
/// Choose the winning corner cut for subpixel (fx, fy) in doubled-integer
/// coordinates (centres are 1, 3, ..., 2*s-1; cell span is 2*s). A cut owns
/// the corner triangle fx+fy < 2*s measured from its corner. Nearest corner
/// wins when two adjacent cuts overlap; ties stay deterministic in NW/NE/SW/SE order.
fn hq_subpixel(
  cuts : HqCuts,
  center : Int32,
  fx : Int32,
  fy : Int32,
  factor : Int32,
) -> Int32 {
  let span = factor * 2
  let mut color = center
  let mut best = span * 2
  if cuts.nw {
    let d = fx + fy
    if d < span && d < best {
      best = d
      color = cuts.col_nw
    }
  }
  if cuts.ne {
    let d = span - fx + fy
    if d < span && d < best {
      best = d
      color = cuts.col_ne
    }
  }
  if cuts.sw {
    let d = fx + (span - fy)
    if d < span && d < best {
      best = d
      color = cuts.col_sw
    }
  }
  if cuts.se {
    let d = span - fx + (span - fy)
    if d < span && d < best {
      best = d
      color = cuts.col_se
    }
  }
  color
}

///|
/// Upscale `src` by factor 2, 3 or 4 using edge-aware HQ subpixel corner cuts.
/// Returns None for unsupported factors or result dimensions over 4096.
pub fn hq_scale(src : Surface, factor : Int32) -> Surface? {
  if factor < HQ_FACTOR_MIN || factor > HQ_FACTOR_MAX {
    return None
  }
  if src.width <= 0 || src.height <= 0 {
    return None
  }
  let out_w = src.width * factor
  let out_h = src.height * factor
  if out_w > HQ_MAX_DIM || out_h > HQ_MAX_DIM {
    return None
  }
  let out = Surface::new(out_w, out_h)
  let mut prev = hq_yuv_row(src, -1)
  let mut curr = hq_yuv_row(src, 0)
  let mut y = 0
  while y < src.height {
    let next = hq_yuv_row(src, y + 1)
    let mut x = 0
    while x < src.width {
      let (center, cuts) = hq_cell(src, x, y, prev, curr, next)
      let has_cuts = cuts.nw || cuts.ne || cuts.sw || cuts.se
      let mut sy = 0
      while sy < factor {
        let fy = sy * 2 + 1
        let base = (y * factor + sy) * out_w + x * factor
        let mut sx = 0
        while sx < factor {
          let color = if has_cuts {
            hq_subpixel(cuts, center, sx * 2 + 1, fy, factor)
          } else {
            center
          }
          out.pixels[base + sx] = color
          sx += 1
        }
        sy += 1
      }
      x += 1
    }
    prev = curr
    curr = next
    y += 1
  }
  Some(out)
}
