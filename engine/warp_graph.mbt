///|
pub enum WarpOp {
  WarpTranslate(Double, Double)
  WarpScale(Double)
  WarpRotate(Double)
  WarpSwirl(Double, Double, Double, Double)
  WarpNoise(Double, Int32, Double)
}

///|
fn polynomial_dual_compose(
  x : Dual2,
  y : Dual2,
  scale : Double,
  seed : Int32,
) -> Dual2 {
  let (height, gx, gy) = polynomial_sample2(
    x.value / scale,
    y.value / scale,
    seed,
  )
  let nx = gx / scale
  let ny = gy / scale
  { value: height, dx: nx * x.dx + ny * y.dx, dy: nx * x.dy + ny * y.dy, }
}

///|
fn warp_apply(op : WarpOp, x : Dual2, y : Dual2) -> (Dual2, Dual2) {
  match op {
    WarpTranslate(tx, ty) =>
      (Dual2::add(x, Dual2::constant(tx)), Dual2::add(y, Dual2::constant(ty)))
    WarpScale(factor) => (Dual2::scale(x, factor), Dual2::scale(y, factor))
    WarpRotate(angle) => {
      let cosine = @math.cos(angle)
      let sine = @math.sin(angle)
      (
        Dual2::sub(Dual2::scale(x, cosine), Dual2::scale(y, sine)),
        Dual2::add(Dual2::scale(x, sine), Dual2::scale(y, cosine)),
      )
    }
    WarpSwirl(cx, cy, radius, strength) => {
      let dx = Dual2::sub(x, Dual2::constant(cx))
      let dy = Dual2::sub(y, Dual2::constant(cy))
      let radius_sq = if radius <= 0.000001 {
        0.000001
      } else {
        radius * radius
      }
      let r2 = Dual2::add(Dual2::mul(dx, dx), Dual2::mul(dy, dy))
      let falloff = Dual2::exp(Dual2::scale(r2, -1.0 / radius_sq))
      let angle = Dual2::scale(falloff, strength)
      let cosine = Dual2::cos(angle)
      let sine = Dual2::sin(angle)
      (
        Dual2::add(
          Dual2::constant(cx),
          Dual2::sub(Dual2::mul(dx, cosine), Dual2::mul(dy, sine)),
        ),
        Dual2::add(
          Dual2::constant(cy),
          Dual2::add(Dual2::mul(dx, sine), Dual2::mul(dy, cosine)),
        ),
      )
    }
    WarpNoise(scale, seed, strength) => {
      let safe_scale = if scale <= 0.000001 { 0.000001 } else { scale }
      let nx = polynomial_dual_compose(x, y, safe_scale, seed)
      let ny = polynomial_dual_compose(x, y, safe_scale, seed + 101)
      (
        Dual2::add(x, Dual2::scale(nx, strength)),
        Dual2::add(y, Dual2::scale(ny, strength)),
      )
    }
  }
}

///|
/// Evaluate a static warp graph and retain the full forward-mode Jacobian.
pub fn warp_eval(
  ops : FixedArray[WarpOp],
  x : Double,
  y : Double,
) -> (Dual2, Dual2) {
  let mut px = Dual2::variable(x, 1.0, 0.0)
  let mut py = Dual2::variable(y, 0.0, 1.0)
  for op in ops {
    let (next_x, next_y) = warp_apply(op, px, py)
    px = next_x
    py = next_y
  }
  (px, py)
}

///|
pub fn warp_jacobian(
  ops : FixedArray[WarpOp],
  x : Double,
  y : Double,
) -> (Double, Double, Double, Double) {
  let (px, py) = warp_eval(ops, x, y)
  (px.dx, px.dy, py.dx, py.dy)
}

///|
/// Transform a heightfield normal through the warp Jacobian. The heightfield is
/// sampled in warped coordinates; the chain rule brings its gradient back to
/// the original domain before normalization.
pub fn warp_normal(
  ops : FixedArray[WarpOp],
  x : Double,
  y : Double,
  seed : Int32,
  strength : Double,
) -> (Double, Double, Double) {
  let (px, py) = warp_eval(ops, x, y)
  let (_, gx, gy) = polynomial_sample2(px.value, py.value, seed)
  let du = gx * px.dx + gy * py.dx
  let dv = gx * px.dy + gy * py.dy
  let nx = -du * strength
  let ny = -dv * strength
  let nz = 1.0
  let length = (nx * nx + ny * ny + nz * nz).sqrt()
  if length <= 0.000001 {
    (0.0, 0.0, 1.0)
  } else {
    (nx / length, ny / length, nz / length)
  }
}

///|
fn warp_clip_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> (Int32, Int32, Int32, Int32) {
  if w <= 0 || h <= 0 {
    return (0, 0, 0, 0)
  }
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + w < surface.clip_x + surface.clip_w {
    x + w
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + h < surface.clip_y + surface.clip_h {
    y + h
  } else {
    surface.clip_y + surface.clip_h
  }
  (x0, y0, x1, y1)
}

///|
/// Render a deterministic domain-warped polynomial field into a rectangle.
pub fn draw_warped_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  ops : FixedArray[WarpOp],
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  if scale <= 0.0 {
    return
  }
  let (x0, y0, x1, y1) = warp_clip_rect(surface, x, y, w, h)
  for py in y0..<y1 {
    for px in x0..<x1 {
      let (wx, wy) = warp_eval(
        ops,
        px.to_double() / scale,
        py.to_double() / scale,
      )
      let n = polynomial2(wx.value, wy.value, seed)
      let t = if n < 0.0 { 0.0 } else if n > 1.0 { 1.0 } else { n }
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, t)
    }
  }
}
