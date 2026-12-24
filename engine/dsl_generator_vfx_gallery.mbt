///|
fn dsl_vfx_paint_gallery_cell(
  surface : Surface,
  effect : VfxEffect,
  cell : Int32,
  selected : Int32,
  time_ms : Double,
  seed : Int32,
  magnified : Bool,
) -> Unit {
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
  surface.fill_rect(x, y, cell_w, cell_h, rgb(30, 27, 52))
  if effect.id == selected {
    surface.fill_rect(x, y, cell_w, 2, rgb(246, 202, 96))
    surface.fill_rect(x, y + cell_h - 2, cell_w, 2, rgb(246, 202, 96))
    surface.fill_rect(x, y, 2, cell_h, rgb(246, 202, 96))
    surface.fill_rect(x + cell_w - 2, y, 2, cell_h, rgb(246, 202, 96))
  }
  let title = effect.id.to_string() + " " + effect.name
  ignore(
    draw_text(
      surface,
      x + title_x,
      y + title_y,
      title,
      rgb(232, 226, 246),
      label_scale,
    ),
  )
  let duration = effect.duration_ms.to_double()
  let cycle = if effect.looping {
    time_ms % duration
  } else {
    let position = time_ms % (duration + 450.0)
    if position < duration { position } else { duration }
  }
  let frame_scale = if magnified && vfx_effect_hd(effect) { 2 } else { 1 }
  match render_vfx_at(effect, cycle, seed, frame_scale) {
    None => ()
    Some(frame) => {
      vfx_blit_composited(
        surface,
        frame.field,
        x + frame_x,
        y + frame_y,
        frame_w,
        frame_h,
        rgb(30, 27, 52),
        vfx_light_scale(effect),
        vfx_effect_glow_color(effect),
        effect.id != selected || !magnified,
      )
      let facts = effect.category + "  " + effect.duration_ms.to_string() + "MS"
      ignore(
        draw_text(
          surface,
          x + title_x,
          y + facts_y,
          facts,
          rgb(142, 134, 172),
          label_scale,
        ),
      )
    }
  }
}

///|
fn dsl_generator_render_vfx_gallery(
  scene : DslScene,
  generator : DslCompiledGeneratorVfxGallery,
  time : Double,
) -> Unit {
  let category = dsl_generator_enum_name(generator.category, time, scene)
  let page = dsl_generator_int(generator.page, time, scene)
  let selected = dsl_generator_int(generator.selected, time, scene)
  let seed = dsl_generator_int(generator.seed, time, scene)
  let clarity = dsl_generator_int(generator.clarity, time, scene)
  let magnified = clarity != 0
  let page_size = if magnified { 9 } else { 15 }
  let effects = vfx_library()
  let filtered : Array[VfxEffect] = []
  for effect in effects {
    if category == "all" || effect.category == category {
      filtered.push(effect)
    }
  }
  let start = if page < 0 { 0 } else { page * page_size }
  let mut count = filtered.length() - start
  if count < 0 {
    count = 0
  }
  if count > page_size {
    count = page_size
  }
  scene.surface.clear(rgb(20, 18, 36))
  let milliseconds = dsl_generator_milliseconds(time)
  for cell in 0..<count {
    let effect = filtered[start + cell]
    if effect.id == selected {
      continue
    }
    dsl_vfx_paint_gallery_cell(
      scene.surface,
      effect,
      cell,
      selected,
      milliseconds,
      seed,
      magnified,
    )
  }
  for cell in 0..<count {
    let effect = filtered[start + cell]
    if effect.id == selected {
      dsl_vfx_paint_gallery_cell(
        scene.surface,
        effect,
        cell,
        selected,
        milliseconds,
        seed,
        magnified,
      )
    }
  }
}
