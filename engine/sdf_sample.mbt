///|
fn sdf_clamp01(value : Double) -> Double {
  if value < 0.0 {
    0.0
  } else if value > 1.0 {
    1.0
  } else {
    value
  }
}

///|
fn sdf_smoothstep(edge0 : Double, edge1 : Double, value : Double) -> Double {
  let t = sdf_clamp01((value - edge0) / (edge1 - edge0))
  t * t * (3.0 - 2.0 * t)
}

///|
/// Bilinear SDF sample in field pixel coordinates.
pub fn sample_sdf(field : SdfField, x : Double, y : Double) -> Double {
  if field.width <= 0 || field.height <= 0 {
    return 1.0e30
  }
  let fx = if x < 0.0 {
    0.0
  } else if x > field.width.to_double() - 1.0 {
    field.width.to_double() - 1.0
  } else {
    x
  }
  let fy = if y < 0.0 {
    0.0
  } else if y > field.height.to_double() - 1.0 {
    field.height.to_double() - 1.0
  } else {
    y
  }
  let x0 = @math.floor(fx).to_int()
  let y0 = @math.floor(fy).to_int()
  let x1 = if x0 + 1 < field.width { x0 + 1 } else { x0 }
  let y1 = if y0 + 1 < field.height { y0 + 1 } else { y0 }
  let tx = fx - x0.to_double()
  let ty = fy - y0.to_double()
  let a = sdf_quantized_distance(field, field.data[y0 * field.width + x0])
  let b = sdf_quantized_distance(field, field.data[y0 * field.width + x1])
  let c = sdf_quantized_distance(field, field.data[y1 * field.width + x0])
  let d = sdf_quantized_distance(field, field.data[y1 * field.width + x1])
  let top = a + (b - a) * tx
  let bottom = c + (d - c) * tx
  top + (bottom - top) * ty
}

///|
pub fn sdf_shape_coverage(distance : Double, edge : Double) -> Double {
  let width = if edge < 1.0 { 1.0 } else { edge }
  1.0 - sdf_smoothstep(-width, width, distance)
}

///|
/// Draw an SDF with optional outer glow. `scale` is an integer display scale.
pub fn draw_sdf(
  surface : Surface,
  field : SdfField,
  x : Int32,
  y : Int32,
  scale : Int32,
  color : Int32,
  edge : Double,
  glow : Double,
) -> Unit {
  if field.width <= 0 || field.height <= 0 {
    return
  }
  let sc = if scale < 1 { 1 } else { scale }
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + field.width * sc < surface.clip_x + surface.clip_w {
    x + field.width * sc
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + field.height * sc < surface.clip_y + surface.clip_h {
    y + field.height * sc
  } else {
    surface.clip_y + surface.clip_h
  }
  for py in y0..<y1 {
    for px in x0..<x1 {
      let fx = (px - x).to_double() / sc.to_double()
      let fy = (py - y).to_double() / sc.to_double()
      let distance = sample_sdf(field, fx, fy)
      let shape = sdf_shape_coverage(distance, edge)
      let mut alpha = shape
      if glow > 0.0 && distance > edge {
        let g = 1.0 - sdf_smoothstep(edge, edge + glow, distance)
        alpha = if g * 0.45 > alpha { g * 0.45 } else { alpha }
      }
      if alpha > 0.0 {
        let a = round_int(alpha_of(color).to_double() * alpha)
        surface.set_pixel(px, py, with_alpha(color, a))
      }
    }
  }
}
