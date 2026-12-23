///|
/// Reference-style source-canvas placement for the non-HD recipe families that
/// draw in authored source pixels. The source canvas is padded by 1.25 into a
/// 6:5 stage, centered in the render target (height-fit), and each source pixel
/// covers an integer target block so upscaled sprites stay solid instead of
/// dropping every other row/column. Canonical 1× and clarity 2× share the same
/// projection, with block sizes growing by the target scale.
let g_vfx_source_block : FixedArray[Int32] = FixedArray::from_array([1])
let g_vfx_canvas_scale : FixedArray[Int32] = FixedArray::from_array([1])

///|
fn vfx_canvas_scale() -> Int32 { g_vfx_canvas_scale[0] }

///|
fn vfx_set_canvas_scale(scale : Int32) -> Unit {
  g_vfx_canvas_scale[0] = if scale < 1 { 1 } else { scale }
}

///|
fn vfx_canvas_coord(value : Int32) -> Int32 { value * vfx_canvas_scale() }

///|
fn vfx_canvas_radius(value : Double) -> Double { value * vfx_canvas_scale().to_double() }

///|
fn vfx_canvas_points(points : FixedArray[Int32]) -> FixedArray[Int32] {
  let scale = vfx_canvas_scale()
  if scale == 1 { return points }
  let out = FixedArray::make(points.length(), 0)
  for i in 0..<points.length() { out[i] = points[i] * scale }
  out
}

///|
fn vfx_source_reset() -> Unit {
  g_vfx_source_block[0] = 1
}

///|
fn vfx_source_stage(sw : Int32, sh : Int32) -> Double {
  let by_width = sw.to_double() * 1.25
  let by_height = sh.to_double() * 1.5
  if by_width > by_height { by_width } else { by_height }
}

///|
fn vfx_source_scale(sw : Int32, sh : Int32) -> Double {
  let stage = vfx_source_stage(sw, sh)
  if stage <= 0.0 { 1.0 } else { vfx_target_h().to_double() * 1.2 / stage }
}

///|
/// Canonical-resolution stage scale; `vfx_light` applies the target multiplier.
fn vfx_source_canonical_scale(sw : Int32, sh : Int32) -> Double {
  let stage = vfx_source_stage(sw, sh)
  if stage <= 0.0 { 1.0 } else { 144.0 / stage }
}

///|
fn vfx_source_block_size(sw : Int32, sh : Int32) -> Int32 {
  let b = vfx_source_scale(sw, sh).ceil().to_int()
  if b < 1 { 1 } else { b }
}

///|
fn vfx_source_x(x : Double, sw : Int32, sh : Int32) -> Int32 {
  let s = vfx_source_scale(sw, sh)
  let b = vfx_source_block_size(sw, sh)
  g_vfx_source_block[0] = b
  let center = vfx_target_w().to_double() * 0.5 + x * s
  (center - b.to_double() * 0.5).floor().to_int()
}

///|
fn vfx_source_y(y : Double, ground : Double, sw : Int32, sh : Int32) -> Int32 {
  let s = vfx_source_scale(sw, sh)
  let b = vfx_source_block_size(sw, sh)
  g_vfx_source_block[0] = b
  let center = vfx_target_h().to_double() * 0.5 + (ground - sh.to_double() * 0.5 + y) * s
  (center - b.to_double() * 0.5).floor().to_int()
}

///|
fn vfx_fit_cell_bounds(ox : Double, oy : Double, scale : Double, x : Double, y : Double) -> (Int32, Int32, Int32, Int32) {
  let cx = (x + 0.5).floor()
  let cy = (y + 0.5).floor()
  let x0 = (ox + (cx - 0.5) * scale).round().to_int()
  let y0 = (oy + (cy - 0.5) * scale).round().to_int()
  let x1 = (ox + (cx + 0.5) * scale).round().to_int()
  let y1 = (oy + (cy + 0.5) * scale).round().to_int()
  (x0, y0, x1, y1)
}

///|
fn vfx_fit_paint_cell(field : CreatureField, palette : FixedArray[FixedArray[Int32]], ox : Double, oy : Double, scale : Double, x : Double, y : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
  let (x0, y0, x1, y1) = vfx_fit_cell_bounds(ox, oy, scale, x, y)
  for py in y0..<y1 {
    for px in x0..<x1 {
      vfx_paint(field, palette, px, py, material, stop, light)
    }
  }
}

///|
fn vfx_fit_dither_cell(field : CreatureField, palette : FixedArray[FixedArray[Int32]], ox : Double, oy : Double, scale : Double, x : Double, y : Double, material : Int32, stop : Int32, coverage : Double, seed : Int32, light : Int32) -> Unit {
  let (x0, y0, x1, y1) = vfx_fit_cell_bounds(ox, oy, scale, x, y)
  for py in y0..<y1 {
    for px in x0..<x1 {
      vfx_paint_dither_pixel(field, palette, px, py, material, stop, coverage, seed + (px - x0) * 131 + (py - y0) * 17, light)
    }
  }
}

///|
fn vfx_fit_line_cells(field : CreatureField, palette : FixedArray[FixedArray[Int32]], ox : Double, oy : Double, scale : Double, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
  let dx = x1 - x0
  let dy = y1 - y0
  let steps = if dx.abs() > dy.abs() { dx.abs().to_int() } else { dy.abs().to_int() }
  if steps == 0 {
    vfx_fit_paint_cell(field, palette, ox, oy, scale, x0, y0, material, stop, light)
    return
  }
  for i in 0..=steps {
    let u = i.to_double() / steps.to_double()
    vfx_fit_paint_cell(field, palette, ox, oy, scale, x0 + dx * u, y0 + dy * u, material, stop, light)
  }
}
