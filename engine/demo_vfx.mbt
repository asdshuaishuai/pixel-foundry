///|
/// VFX Foundry framebuffers. Gallery cells and the inspector are composited in
/// WASM; the browser only manages controls and putImageData.
let g_vfx_stage : Surface = Surface::new(480, 300)

///|
let g_vfx_gallery : Surface = Surface::new(960, 840)
let g_vfx_clarity : FixedArray[Int32] = FixedArray::from_array([0])
let g_vfx_gallery_painted_height : FixedArray[Int32] = FixedArray::make(1, 0)
let g_vfx_gallery_painted_count : FixedArray[Int32] = FixedArray::make(1, 0)
let g_vfx_gallery_painted_clarity : FixedArray[Int32] = FixedArray::make(1, -1)
let g_vfx_lab_effect : FixedArray[Int32] = FixedArray::make(1, -1)

///|
/// One-entry effect-field cache. Gallery renders its selected cell last so the
/// pooled field survives until the inspector repaints; the final lab card is
/// never cached and is always redrawn from the requested exact timeMs.
priv struct VfxFrameCache {
  mut frame : VfxFrame?
  mut generation : Int32
  mut cycle_tick : Int32
  mut ended : Bool
  mut scratch_valid : Bool
  mut scratch_tick : Int32
}

///|
let g_vfx_frame_cache : VfxFrameCache = {
  frame: None,
  generation: -1,
  cycle_tick: -1,
  ended: false,
  scratch_valid: false,
  scratch_tick: -1,
}

///|
fn vfx_cache_clear() -> Unit {
  g_vfx_frame_cache.frame = None
  g_vfx_frame_cache.generation = -1
  g_vfx_frame_cache.cycle_tick = -1
  g_vfx_frame_cache.ended = false
  g_vfx_frame_cache.scratch_valid = false
  g_vfx_frame_cache.scratch_tick = -1
}

///|
fn vfx_cache_ticks(effect : VfxEffect, time_ms : Double) -> (Int32, Int32, Bool) {
  let milliseconds = if time_ms.is_finite() && time_ms > 0.0 { time_ms } else { 0.0 }
  let raw_tick = (milliseconds * effect.fps.to_double() / 1000.0 + 0.0000001).floor().to_int()
  let duration = effect.duration_ms.to_double()
  // The final active frame and the ended empty frame can share both tick
  // values, so nonlooping ended/active is part of the field identity.
  let ended = !effect.looping && milliseconds >= duration
  let cycle_ms = if effect.looping {
    milliseconds % duration
  } else if ended {
    duration
  } else {
    milliseconds
  }
  let cycle_tick = (cycle_ms * effect.fps.to_double() / 1000.0 + 0.0000001).floor().to_int()
  (raw_tick, cycle_tick, ended)
}

///|
fn vfx_cache_store(frame : VfxFrame, time_ms : Double, scratch_valid : Bool) -> Unit {
  let (_raw_tick, cycle_tick, ended) = vfx_cache_ticks(frame.effect, time_ms)
  g_vfx_frame_cache.frame = Some(frame)
  g_vfx_frame_cache.generation = pf_vfx_generation()
  g_vfx_frame_cache.cycle_tick = cycle_tick
  g_vfx_frame_cache.ended = ended
  g_vfx_frame_cache.scratch_valid = scratch_valid
  g_vfx_frame_cache.scratch_tick = if scratch_valid { frame.tick } else { -1 }
}

///|
fn vfx_cache_lookup(effect : VfxEffect, time_ms : Double, seed : Int32) -> VfxFrame? {
  if g_vfx_frame_cache.generation != pf_vfx_generation() {
    return None
  }
  match g_vfx_frame_cache.frame {
    None => None
    Some(cached) => {
      let (raw_tick, cycle_tick, ended) = vfx_cache_ticks(effect, time_ms)
      if cached.effect.id != effect.id ||
        cached.seed != seed ||
        cached.field.width != VFX_WIDTH ||
        cached.field.height != VFX_HEIGHT ||
        g_vfx_frame_cache.cycle_tick != cycle_tick ||
        g_vfx_frame_cache.ended != ended {
        return None
      }
      Some({ field: cached.field, effect, tick: raw_tick, seed })
    }
  }
}

///|
fn vfx_event_name(effect : VfxEffect, time_ms : Double) -> String {
  let mut name = if effect.looping { "LOOP" } else { "RELEASE" }
  for event in vfx_events(effect) {
    if event.time_ms.to_double() <= time_ms {
      name = event.name
    }
  }
  name
}

///|
fn vfx_lab_restore_gradient(card : Surface, y : Int32, height : Int32) -> Unit {
  let denominator = (card.height - 1).to_double()
  for yy in y..<(y + height) {
    let k = yy.to_double() / denominator
    card.fill_rect(0, yy, card.width, 1, mix(rgb(25, 23, 46), rgb(52, 42, 82), k))
  }
}

///|
fn vfx_paint_lab(effect : VfxEffect, frame : VfxFrame, time_ms : Double) -> Unit {
  let card = g_vfx_stage
  let same_effect = g_vfx_lab_effect[0] == effect.id
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let accent = rgb(246, 202, 96)
  let hot = rgb(255, 126, 92)
  if !same_effect {
    creature_lab_background(card, 260)
    ignore(draw_text(card, 8, 5, "VFX - " + effect.name, dim, 1))
    ignore(draw_text(card, 8, 15, "COLOUR", dim, 1))
    ignore(draw_text(card, 248, 15, "EMISSION", dim, 1))
    g_vfx_lab_effect[0] = effect.id
  } else {
    // Only the cursor/timeline and facts rows change within one effect.
    vfx_lab_restore_gradient(card, 227, 9)
    vfx_lab_restore_gradient(card, 244, 8)
  }
  vfx_blit_composited(card, frame.field, 48, 24, 160, 120, rgb(18, 16, 32), vfx_light_scale(effect), vfx_effect_glow_color(effect), false)
  vfx_light_view_scaled(card, frame.field, 288, 24, 160, 120)
  let bar_x = 8
  let bar_y = 232
  let bar_w = 464
  card.fill_rect(bar_x, bar_y, bar_w, 1, rgb(62, 54, 96))
  for event in vfx_events(effect) {
    let x = bar_x + (event.time_ms.to_double() * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
    card.fill_rect(x, bar_y - 3, 1, 7, accent)
  }
  let cycle_ms = if effect.looping { time_ms % effect.duration_ms.to_double() } else { time_ms }
  let cursor = bar_x + (cycle_ms * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
  card.fill_rect(cursor, bar_y - 5, 1, 9, hot)
  let tick_time = (cycle_ms * effect.fps.to_double() / 1000.0).floor() * 1000.0 / effect.fps.to_double()
  let event_name = vfx_event_name(effect, tick_time)
  let facts = "T" +
    frame.tick.to_string() +
    " " +
    event_name +
    " FX " +
    frame.field.fx_pixels.to_string() +
    " L " +
    frame.field.light_sum.to_string() +
    " C " +
    frame.field.unique_colors.to_string() +
    " S" +
    frame.seed.to_string()
  ignore(draw_text(card, 8, 244, facts, bright, 1))
  if !same_effect {
    let metadata = effect.category +
      "  " +
      effect.duration_ms.to_string() +
      "MS  " +
      effect.fps.to_string() +
      "FPS  SOURCE " +
      effect.source_width.to_string() +
      "X" +
      effect.source_height.to_string()
    ignore(draw_text(card, 8, 266, metadata, dim, 1))
  }
}

///|
fn vfx_light_tint(field : CreatureField, offset : Int32, tint_fixed : Int32) -> Int32 {
  if tint_fixed != 0 { return tint_fixed }
  let own = field.display[offset]
  if field.coverage[offset].to_int() != 0 {
    return own
  }
  let x = offset % field.width
  let y = offset / field.width
  for radius in 1..=3 {
    for yy in (y - radius)..=(y + radius) {
      if yy < 0 || yy >= field.height { continue }
      for xx in (x - radius)..=(x + radius) {
        if xx < 0 || xx >= field.width { continue }
        let color = field.display[yy * field.width + xx]
        if field.coverage[yy * field.width + xx].to_int() != 0 { return color }
      }
    }
  }
  rgb(255, 238, 210)
}

///|
fn vfx_composite_pixel(field : CreatureField, offset : Int32, background : Int32, light_scale : Int32, tint_override : Int32) -> Int32 {
  let source = field.display[offset]
  let alpha = field.coverage[offset].to_int()
  let base = if alpha_of(background) == 255 {
    blend_over_opaque(rgba(red_of(source), green_of(source), blue_of(source), alpha), background)
  } else {
    blend(rgba(red_of(source), green_of(source), blue_of(source), alpha), background)
  }
  let light = field.light[offset].to_int()
  if light == 0 { return base }
  let tint = vfx_light_tint(field, offset, tint_override)
  let amount = light * light_scale / 100
  let r = creature_fx_clamp(red_of(base) + red_of(tint) * amount / 255, 0, 255)
  let g = creature_fx_clamp(green_of(base) + green_of(tint) * amount / 255, 0, 255)
  let b = creature_fx_clamp(blue_of(base) + blue_of(tint) * amount / 255, 0, 255)
  rgba(r, g, b, 255)
}

///|
fn vfx_field_visible(field : CreatureField) -> Bool {
  if field.fx_pixels != 0 || field.light_sum != 0 {
    return true
  }
  // Dithered display coverage can be non-zero even when no indexed pixel was
  // accepted, so confirm apparent quiet fields before skipping their composite.
  let mut offset = 0
  while offset < field.coverage.length() {
    if field.coverage[offset].to_int() != 0 || field.light[offset].to_int() != 0 {
      return true
    }
    offset += 1
  }
  false
}

///|
fn vfx_blit_composited(surface : Surface, field : CreatureField, x : Int32, y : Int32, width : Int32, height : Int32, background : Int32, light_scale : Int32, tint_override : Int32, precleared : Bool) -> Unit {
  if width <= 0 || height <= 0 {
    return
  }
  if !vfx_field_visible(field) {
    if !precleared {
      surface.fill_rect(x, y, width, height, background)
    }
    return
  }
  let mut x0 = if x < 0 { 0 } else { x }
  let mut y0 = if y < 0 { 0 } else { y }
  let mut x1 = if x + width > surface.width { surface.width } else { x + width }
  let mut y1 = if y + height > surface.height { surface.height } else { y + height }
  if x0 < surface.clip_x { x0 = surface.clip_x }
  if y0 < surface.clip_y { y0 = surface.clip_y }
  if x1 > surface.clip_x + surface.clip_w { x1 = surface.clip_x + surface.clip_w }
  if y1 > surface.clip_y + surface.clip_h { y1 = surface.clip_y + surface.clip_h }
  if x1 <= x0 || y1 <= y0 {
    return
  }
  if alpha_of(background) != 255 {
    for dest_y in y0..<y1 {
      let source_y = (dest_y - y) * field.height / height
      for dest_x in x0..<x1 {
        let source_x = (dest_x - x) * field.width / width
        let color = vfx_composite_pixel(field, source_y * field.width + source_x, background, light_scale, tint_override)
        let index = dest_y * surface.width + dest_x
        surface.pixels[index] = blend(color, surface.pixels[index])
      }
    }
    return
  }
  // Opaque destinations need one write per pixel: quiet pixels restore the
  // known background and lit pixels use the integer opaque blend fast path.
  for dest_y in y0..<y1 {
    let source_y = (dest_y - y) * field.height / height
    let dst_row = dest_y * surface.width
    for dest_x in x0..<x1 {
      let source_x = (dest_x - x) * field.width / width
      let offset = source_y * field.width + source_x
      let index = dst_row + dest_x
      if field.coverage[offset].to_int() == 0 && field.light[offset].to_int() == 0 {
        if !precleared {
          surface.pixels[index] = background
        }
      } else {
        surface.pixels[index] = vfx_composite_pixel(field, offset, background, light_scale, tint_override)
      }
    }
  }
}

///|
fn vfx_light_view_scaled(surface : Surface, field : CreatureField, x : Int32, y : Int32, width : Int32, height : Int32) -> Unit {
  surface.fill_rect(x - 2, y - 2, width + 4, height + 4, rgb(18, 16, 32))
  if field.light_sum == 0 {
    return
  }
  let mut x0 = if x < 0 { 0 } else { x }
  let mut y0 = if y < 0 { 0 } else { y }
  let mut x1 = if x + width > surface.width { surface.width } else { x + width }
  let mut y1 = if y + height > surface.height { surface.height } else { y + height }
  if x0 < surface.clip_x { x0 = surface.clip_x }
  if y0 < surface.clip_y { y0 = surface.clip_y }
  if x1 > surface.clip_x + surface.clip_w { x1 = surface.clip_x + surface.clip_w }
  if y1 > surface.clip_y + surface.clip_h { y1 = surface.clip_y + surface.clip_h }
  for dest_y in y0..<y1 {
    let source_y = (dest_y - y) * field.height / height
    for dest_x in x0..<x1 {
      let source_x = (dest_x - x) * field.width / width
      let value = field.light[source_y * field.width + source_x].to_int()
      if value == 0 {
        continue
      }
      let r = creature_fx_clamp(value, 0, 255)
      let g = creature_fx_clamp(value * 4 / 5, 0, 255)
      let b = creature_fx_clamp(value * 2 / 5, 0, 255)
      surface.pixels[dest_y * surface.width + dest_x] = rgb(r, g, b)
    }
  }
}

///|
fn vfx_effect_glow_color(effect : VfxEffect) -> Int32 {
  let palette = vfx_effect_palette(effect)
  if effect.kind == 20 {
    let v = effect.variant % 12
    let material = if v == 0 || v == 1 || v == 3 { 5 } else { 4 }
    palette[material][2]
  } else if effect.kind == 16 {
    palette[0][3]
  } else {
    palette[3][2]
  }
}

///|
fn vfx_light_scale(effect : VfxEffect) -> Int32 {
  if effect.kind != 20 { return 100 }
  let v = effect.variant % 12
  if v == 0 { 30 }
  else if v == 1 { 35 }
  else if v == 2 { 25 }
  else if v == 3 { 25 }
  else if v == 4 { 60 }
  else if v == 5 { 45 }
  else if v == 6 { 40 }
  else if v == 7 { 50 }
  else if v == 8 { 35 }
  else if v == 9 { 75 }
  else if v == 10 { 40 }
  else { 70 }
}

///|
fn vfx_gallery_height() -> Int32 {
  if g_vfx_clarity[0] == 0 { 540 } else { 840 }
}

///|
fn vfx_paint_gallery_cell(
  gallery : Surface,
  effects : FixedArray[VfxEffect],
  id : Int32,
  cell : Int32,
  selected : Int32,
  time_ms : Double,
  seed : Int32,
) -> VfxFrame? {
  let magnified = g_vfx_clarity[0] != 0
  let columns = if magnified { 3 } else { 5 }
  let cell_w = if magnified { 320 } else { 192 }
  let cell_h = if magnified { 280 } else { 180 }
  let frame_w = if magnified { 320 } else { 160 }
  let frame_h = if magnified { 240 } else { 120 }
  let frame_x = if magnified { 0 } else { 16 }
  let frame_y = if magnified { 0 } else { 8 }
  let title_y = if magnified { 244 } else { 134 }
  let facts_y = if magnified { 262 } else { 154 }
  let label_scale = if magnified { 2 } else { 1 }
  let title_x = if magnified { 12 } else { 8 }
  let x = (cell % columns) * cell_w
  let y = (cell / columns) * cell_h
  gallery.fill_rect(x, y, cell_w, cell_h, rgb(30, 27, 52))
  if id < 0 || id >= effects.length() {
    gallery.clear_rect(x, y, cell_w, cell_h, rgb(20, 18, 36))
    return None
  }
  let effect = effects[id]
  if id == selected {
    gallery.fill_rect(x, y, cell_w, 2, rgb(246, 202, 96))
    gallery.fill_rect(x, y + cell_h - 2, cell_w, 2, rgb(246, 202, 96))
    gallery.fill_rect(x, y, 2, cell_h, rgb(246, 202, 96))
    gallery.fill_rect(x + cell_w - 2, y, 2, cell_h, rgb(246, 202, 96))
  }
  let title = id.to_string() + " " + effect.name
  ignore(draw_text(gallery, x + title_x, y + title_y, title, rgb(232, 226, 246), label_scale))
  let duration = effect.duration_ms.to_double()
  let cycle = if effect.looping {
    time_ms % duration
  } else {
    let position = time_ms % (duration + 450.0)
    if position < duration { position } else { duration }
  }
  let frame_scale = if magnified && vfx_effect_hd(effect) { 2 } else { 1 }
  match render_vfx_at(effect, cycle, seed, frame_scale) {
    None => None
    Some(frame) => {
      vfx_blit_composited(gallery, frame.field, x + frame_x, y + frame_y, frame_w, frame_h, rgb(30, 27, 52), vfx_light_scale(effect), vfx_effect_glow_color(effect), id != selected || !magnified)
      let facts = effect.category + "  " + effect.duration_ms.to_string() + "MS"
      ignore(draw_text(gallery, x + title_x, y + facts_y, facts, rgb(142, 134, 172), label_scale))
      if id == selected && frame.field.width == VFX_WIDTH && frame.field.height == VFX_HEIGHT {
        // Key by the exact cycle passed to render_vfx_at, not the gallery's
        // global timeline (which may be in its nonlooping dwell/wrap interval).
        vfx_cache_store(frame, cycle, false)
      }
      Some(frame)
    }
  }
}

///|
fn vfx_paint_gallery(ids : FixedArray[Int32], count : Int32, selected : Int32, time_ms : Double, seed : Int32) -> Unit {
  let gallery = g_vfx_gallery
  let effects = vfx_library()
  let height = vfx_gallery_height()
  let clarity = g_vfx_clarity[0]
  let previous_height = g_vfx_gallery_painted_height[0]
  let previous_count = g_vfx_gallery_painted_count[0]
  let previous_clarity = g_vfx_gallery_painted_clarity[0]
  // Keep the hidden tail canonical only when leaving the taller layout.
  if height < previous_height {
    gallery.clear_rect(0, height, gallery.width, previous_height - height, 0)
  }
  if previous_clarity != clarity {
    gallery.clear_rect(0, 0, gallery.width, height, rgb(20, 18, 36))
  } else if count < previous_count {
    let columns = if clarity != 0 { 3 } else { 5 }
    let cell_w = if clarity != 0 { 320 } else { 192 }
    let cell_h = if clarity != 0 { 280 } else { 180 }
    for cell in count..<previous_count {
      let x = (cell % columns) * cell_w
      let y = (cell / columns) * cell_h
      gallery.clear_rect(x, y, cell_w, cell_h, rgb(20, 18, 36))
    }
  }
  g_vfx_gallery_painted_height[0] = height
  g_vfx_gallery_painted_count[0] = count
  g_vfx_gallery_painted_clarity[0] = clarity
  vfx_cache_clear()
  // Cells are disjoint and clear themselves. Paint the selected cell last so
  // its pooled effect field remains available for an exact-time inspector.
  for cell in 0..<count {
    let id = ids[cell]
    if id == selected {
      continue
    }
    ignore(vfx_paint_gallery_cell(gallery, effects, id, cell, selected, time_ms, seed))
  }
  for cell in 0..<count {
    let id = ids[cell]
    if id != selected {
      continue
    }
    ignore(vfx_paint_gallery_cell(gallery, effects, id, cell, selected, time_ms, seed))
  }
}

///|
/// Render or reuse only the canonical effect field, then always repaint the
/// inspector card at the exact requested timeMs. A cache hit still refreshes
/// scratch channels when they are missing or carry a different raw tick.
#export_name("pf_vfx_render_lab_cached")
pub fn pf_vfx_render_lab_cached(effect : Int32, time_ms : Double, seed : Int32) -> Int32 {
  let value = match vfx_at(effect) {
    None => return 0
    Some(entry) => entry
  }
  match vfx_cache_lookup(value, time_ms, seed) {
    Some(frame) => {
      if !g_vfx_frame_cache.scratch_valid || g_vfx_frame_cache.scratch_tick != frame.tick {
        vfx_store_frame(frame)
      }
      vfx_paint_lab(value, frame, time_ms)
      vfx_cache_store(frame, time_ms, true)
      1
    }
    None => {
      match render_vfx(value, time_ms, seed) {
        None => 0
        Some(frame) => {
          vfx_store_frame(frame)
          vfx_paint_lab(value, frame, time_ms)
          vfx_cache_store(frame, time_ms, true)
          1
        }
      }
    }
  }
}
