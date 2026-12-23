///|
/// Shared scenic backdrops: a neutral dark gradient tinted subtly by the
/// current recipe, deterministic stars, and a neutral floor plane. Indexed
/// pixels remain on the effect palette for QA; the display buffer keeps the
/// backdrop readable regardless of the effect's local colour ramp.
fn vfx_scene_tone(stop : Int32) -> Int32 {
  if stop <= 0 { rgb(13, 11, 20) }
  else if stop == 1 { rgb(16, 14, 26) }
  else if stop == 2 { rgb(21, 19, 31) }
  else if stop == 3 { rgb(27, 24, 41) }
  else { rgb(34, 29, 51) }
}

///|
fn vfx_scene_floor_tone(stop : Int32) -> Int32 {
  if stop <= 0 { rgb(28, 25, 38) }
  else if stop == 1 { rgb(38, 34, 50) }
  else { rgb(54, 48, 68) }
}

///|
/// Reusable source-space sample grid for the weather/water rasterizers. The
/// expressions are identical to the former per-pixel conversions, including
/// their floating-point operation order.
priv struct VfxSampleGrid {
  mut sw : Int32
  mut sh : Int32
  mut ox : Int32
  mut oy : Int32
  mut width : Int32
  mut height : Int32
  mut xs : FixedArray[Double]
  mut ys : FixedArray[Double]
}

///|
let g_vfx_sample_grid : VfxSampleGrid = {
  sw: 0,
  sh: 0,
  ox: 0,
  oy: 0,
  width: 0,
  height: 0,
  xs: FixedArray::make(0, 0.0),
  ys: FixedArray::make(0, 0.0),
}

///|
fn vfx_sample_grid(field : CreatureField, sw : Int32, sh : Int32, ox : Int32, oy : Int32) -> (FixedArray[Double], FixedArray[Double]) {
  let grid = g_vfx_sample_grid
  if grid.sw != sw || grid.sh != sh || grid.ox != ox || grid.oy != oy || grid.width != field.width || grid.height != field.height {
    grid.sw = sw
    grid.sh = sh
    grid.ox = ox
    grid.oy = oy
    grid.width = field.width
    grid.height = field.height
    let xs = FixedArray::make(field.width, 0.0)
    let ys = FixedArray::make(field.height, 0.0)
    for sx in 0..<field.width {
      xs[sx] = (sx.to_double() + 0.5) * sw.to_double() / field.width.to_double() - ox.to_double()
    }
    for sy in 0..<field.height {
      ys[sy] = (sy.to_double() + 0.5) * sh.to_double() / field.height.to_double() - oy.to_double()
    }
    grid.xs = xs
    grid.ys = ys
  }
  (grid.xs, grid.ys)
}

///|
priv struct VfxFxMaskScratch {
  mut cells : FixedArray[Bool]
}

///|
let g_vfx_fx_mask_scratch : VfxFxMaskScratch = { cells: FixedArray::make(0, false) }

///|
fn vfx_fx_mask(field : CreatureField) -> (FixedArray[Bool], Int32, Int32, Int32, Int32) {
  let cells = field.width * field.height
  if g_vfx_fx_mask_scratch.cells.length() != cells {
    g_vfx_fx_mask_scratch.cells = FixedArray::make(cells, false)
  } else {
    for i in 0..<cells { g_vfx_fx_mask_scratch.cells[i] = false }
  }
  let mask = g_vfx_fx_mask_scratch.cells
  let mut min_x = field.width
  let mut min_y = field.height
  let mut max_x = -1
  let mut max_y = -1
  let mut any = false
  for y in 0..<field.height {
    for x in 0..<field.width {
      let o = y * field.width + x
      let k = field.kind[o].to_int()
      if k != CREATURE_EMPTY && k != CREATURE_FX {
        mask[o] = true
        any = true
        if x < min_x { min_x = x }
        if x > max_x { max_x = x }
        if y < min_y { min_y = y }
        if y > max_y { max_y = y }
      }
    }
  }
  if !any { min_x = VFX_WIDTH; min_y = VFX_HEIGHT }
  (mask, min_x, min_y, max_x, max_y)
}

///|
let g_vfx_scene_floor_colors : FixedArray[Int32] = FixedArray::make(5, 0)

///|
priv struct VfxFxProjection {
  mut source_w : Int32
  mut source_h : Int32
  mut target_w : Int32
  mut target_h : Int32
  mut field_w : Int32
  mut field_h : Int32
  mut tx : FixedArray[Int32]
  mut ty : FixedArray[Int32]
  mut tx1x : FixedArray[Int32]
  mut ty1x : FixedArray[Int32]
  mut sx : FixedArray[Int32]
  mut sy : FixedArray[Int32]
  mut sx_center : FixedArray[Double]
  mut sy_center : FixedArray[Double]
}

///|
let g_vfx_fx_projection : VfxFxProjection = {
  source_w: 0,
  source_h: 0,
  target_w: 0,
  target_h: 0,
  field_w: 0,
  field_h: 0,
  tx: FixedArray::make(0, 0),
  ty: FixedArray::make(0, 0),
  tx1x: FixedArray::make(0, 0),
  ty1x: FixedArray::make(0, 0),
  sx: FixedArray::make(0, 0),
  sy: FixedArray::make(0, 0),
  sx_center: FixedArray::make(0, 0.0),
  sy_center: FixedArray::make(0, 0.0),
}

///|
/// Cache the exact integer nearest-neighbour projections for one recipe map.
/// Rebuilding allocates fresh arrays, so an outer loop keeps a valid snapshot
/// even if a nested helper uses a different map.
fn vfx_fx_projection(field : CreatureField, source_w : Int32, source_h : Int32) -> VfxFxProjection {
  let projection = g_vfx_fx_projection
  let target_w = vfx_target_w()
  let target_h = vfx_target_h()
  if projection.source_w != source_w || projection.source_h != source_h || projection.target_w != target_w || projection.target_h != target_h || projection.field_w != field.width || projection.field_h != field.height {
    projection.source_w = source_w
    projection.source_h = source_h
    projection.target_w = target_w
    projection.target_h = target_h
    projection.field_w = field.width
    projection.field_h = field.height
    let tx = FixedArray::make(source_w, 0)
    let ty = FixedArray::make(source_h, 0)
    let tx1x = FixedArray::make(source_w, 0)
    let ty1x = FixedArray::make(source_h, 0)
    for x in 0..<source_w {
      tx[x] = ((2 * x + 1) * target_w) / (2 * source_w)
      tx1x[x] = ((2 * x + 1) * VFX_WIDTH) / (2 * source_w)
    }
    for y in 0..<source_h {
      ty[y] = ((2 * y + 1) * target_h) / (2 * source_h)
      ty1x[y] = ((2 * y + 1) * VFX_HEIGHT) / (2 * source_h)
    }
    let sx = FixedArray::make(field.width, 0)
    let sy = FixedArray::make(field.height, 0)
    let sx_center = FixedArray::make(field.width, 0.0)
    let sy_center = FixedArray::make(field.height, 0.0)
    for x in 0..<field.width { sx[x] = ((2 * x + 1) * source_w) / (2 * target_w); sx_center[x] = sx[x].to_double() + 0.5 }
    for y in 0..<field.height { sy[y] = ((2 * y + 1) * source_h) / (2 * target_h); sy_center[y] = sy[y].to_double() + 0.5 }
    projection.tx = tx
    projection.ty = ty
    projection.tx1x = tx1x
    projection.ty1x = ty1x
    projection.sx = sx
    projection.sy = sy
    projection.sx_center = sx_center
    projection.sy_center = sy_center
  }
  projection
}

///|
fn vfx_scene_sky(field : CreatureField, palette : FixedArray[FixedArray[Int32]], seed : Int32, variant : Int32) -> Unit {
  let saved_block = g_vfx_source_block[0]
  g_vfx_source_block[0] = 1
  let row_denominator = (field.height - 1).to_double()
  for y in 0..<field.height {
    let position = y.to_double() * 4.0 / row_denominator
    let base_stop = position.floor().to_int().min(4)
    let upper_stop = (base_stop + 1).min(4)
    let fraction = position - base_stop.to_double()
    let neutral = mix(vfx_scene_tone(base_stop), vfx_scene_tone(upper_stop), fraction)
    let display_color = mix(neutral, palette[0][base_stop], 0.12)
    for x in 0..<field.width {
      creature_fx_paint(field, palette, x, y, 0, base_stop, 0)
      let offset = y * field.width + x
      field.display[offset] = display_color
      field.coverage[offset] = (255).to_byte()
    }
  }
  let star_paint = fn(x : Int32, y : Int32, stop : Int32, light : Int32) -> Unit {
    creature_fx_paint(field, palette, x, y, 4, stop, light)
    if x >= 0 && y >= 0 && x < field.width && y < field.height {
      let offset = y * field.width + x
      field.display[offset] = mix(palette[4][stop], rgb(255, 255, 255), 0.65)
      field.coverage[offset] = (255).to_byte()
    }
  }
  let count = 72 + (variant % 4) * 16
  for i in 0..<count {
    let x = (vfx_hash(i, seed + 1) * field.width.to_double()).to_int()
    let y = (vfx_hash(i, seed + 3) * (field.height.to_double() * 0.72)).to_int()
    let bright = vfx_hash(i, seed + 5)
    star_paint(x, y, if bright > 0.88 { 4 } else { 2 }, if bright > 0.88 { 70 } else { 20 })
    if bright > 0.95 {
      star_paint(x - 1, y, 2, 10)
      star_paint(x + 1, y, 2, 10)
      star_paint(x, y - 1, 2, 10)
      star_paint(x, y + 1, 2, 10)
    }
  }
  g_vfx_source_block[0] = saved_block
}

///|
fn vfx_scene_floor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], y : Int32, seed : Int32) -> Unit {
  let saved_block = g_vfx_source_block[0]
  g_vfx_source_block[0] = 1
  for py in y..<field.height {
    for px in 0..<field.width {
      creature_fx_paint(field, palette, px, py, 1, if py < y + 3 { 1 } else { 0 }, 0)
    }
  }
  vfx_line(field, palette, 0, y, field.width - 1, y, 1, 2, 0)
  let brick = 18 + seed % 8
  for row in 0..<4 {
    let py = y + 5 + row * 6
    let offset = if row % 2 == 0 { 0 } else { brick / 2 }
    for x in offset..<field.width {
      if x % brick == 0 {
        vfx_line(field, palette, x, py, x, py + 4, 1, 1, 0)
      }
    }
    vfx_line(field, palette, 0, py + 4, field.width - 1, py + 4, 1, 1, 0)
  }
  if palette.length() > 1 { for stop in 0..<5 { g_vfx_scene_floor_colors[stop] = mix(vfx_scene_floor_tone(stop), palette[1][stop], 0.22) } }
  for py in y..<field.height {
    for px in 0..<field.width {
      let offset = py * field.width + px
      let index = field.index[offset].to_int()
      if index == 255 { continue }
      let material = index / CREATURE_RAMP_STOPS
      let stop = index % CREATURE_RAMP_STOPS
      field.display[offset] = if material == 1 {
        g_vfx_scene_floor_colors[stop]
      } else {
        palette[material][stop]
      }
      field.coverage[offset] = (255).to_byte()
    }
  }
  g_vfx_source_block[0] = saved_block
}

///|
fn vfx_scene_shadow(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, radius : Int32) -> Unit {
  let saved_block = g_vfx_source_block[0]
  g_vfx_source_block[0] = 1
  vfx_ellipse(field, palette, x, y, radius, if radius < 3 { 1 } else { 3 }, 1, 0, 0)
  g_vfx_source_block[0] = saved_block
}

///|
fn vfx_scene_shadow_canonical(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, radius : Int32) -> Unit {
  let sx = vfx_target_w()
  let sy = vfx_target_h()
  let cx = (x * sx + 80) / 160
  let cy = (y * sy + 60) / 120
  let rr = (radius * (sx + sy)) / 280
  vfx_scene_shadow(field, palette, cx, cy, rr)
}

///|
/// Exact precomputed `(bayer4 + 0.5) / 16.0` thresholds. Every value is a
/// binary-exact multiple of 1/16, so the dither decisions remain unchanged.
let g_vfx_bayer_values : FixedArray[Double] = FixedArray::from_array([0.03125, 0.53125, 0.15625, 0.65625, 0.78125, 0.28125, 0.90625, 0.40625, 0.21875, 0.71875, 0.09375, 0.59375, 0.96875, 0.46875, 0.84375, 0.34375])

///|
fn vfx_bayer(x : Int32, y : Int32) -> Double {
  let xx = ((x % 4) + 4) % 4
  let yy = ((y % 4) + 4) % 4
  g_vfx_bayer_values[yy * 4 + xx]
}

///|
/// Indexed output keeps deterministic ordered dithering for QA. The display
/// buffer stores continuous coverage instead, so enlargement never turns the
/// 4x4 threshold grid into visible checkerboard artefacts.
fn vfx_paint_dither_pixel(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  material : Int32,
  stop : Int32,
  coverage : Double,
  _seed : Int32,
  light : Int32,
) -> Unit {
  if coverage <= 0.0 || x < 0 || y < 0 || x >= field.width || y >= field.height {
    return
  }
  if material < 0 || material >= palette.length() {
    return
  }
  let shade = creature_fx_clamp(stop, 0, CREATURE_RAMP_STOPS - 1)
  let offset = y * field.width + x
  let accepted = coverage >= 1.0 || coverage > vfx_bayer(x, y)
  if accepted {
    creature_fx_paint_indexed(field, palette, x, y, material, shade, light)
  }
  let alpha = (vfx_clamp(coverage, 0.0, 1.0) * 255.0).to_int()
  if alpha <= 0 {
    return
  }
  let source = palette[material][shade]
  let previous = field.coverage[offset].to_int()
  let old_weight = previous * (255 - alpha) / 255
  let total = alpha + old_weight
  if total <= 0 {
    return
  }
  let previous_color = field.display[offset]
  let r = (red_of(source) * alpha + red_of(previous_color) * old_weight) / total
  let g = (green_of(source) * alpha + green_of(previous_color) * old_weight) / total
  let b = (blue_of(source) * alpha + blue_of(previous_color) * old_weight) / total
  field.display[offset] = rgba(r, g, b, 255)
  field.coverage[offset] = total.to_byte()
}

///|
fn vfx_paint_dither(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  material : Int32,
  stop : Int32,
  coverage : Double,
  seed : Int32,
  light : Int32,
) -> Unit {
  let block = g_vfx_source_block[0]
  if block <= 1 {
    vfx_paint_dither_pixel(field, palette, x, y, material, stop, coverage, seed, light)
  } else {
    for dy in 0..<block {
      let py = y + dy
      if py < 0 || py >= field.height { continue }
      for dx in 0..<block {
        let px = x + dx
        if px >= 0 && px < field.width {
          vfx_paint_dither_pixel(field, palette, px, py, material, stop, coverage, seed + dx * 131 + dy * 17, light)
        }
      }
    }
  }
}

///|
fn vfx_scene_backdrop(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  seed : Int32,
  variant : Int32,
  floor_y : Int32,
) -> Unit {
  vfx_scene_sky(field, palette, seed, variant)
  vfx_scene_floor(field, palette, floor_y, seed)
}
