///|
fn dsl_eval_tick(expr : DslExpr, time : Double, scene : DslScene) -> Double {
  dsl_eval_with_env(expr, time, @math.floor(time * 60.0), scene.param_env())
}

///|
fn dsl_alpha_value(expr : DslExpr, time : Double, scene : DslScene) -> Int32 {
  let v = @math.floor(dsl_eval_tick(expr, time, scene) + 0.5).to_int()
  if v < 0 {
    0
  } else if v > 255 {
    255
  } else {
    v
  }
}

///|
fn dsl_scene_color(scene : DslScene, cref : String, fallback : Int32) -> Int32 {
  dsl_color_value(scene.colors, cref, fallback)
}

///|
fn dsl_entity_frame_count(e : DslCompiledEntity) -> Int32 {
  match e.sprite_frames {
    Some(frames) => frames.length()
    None =>
      match e.model_frames {
        Some(frames) => frames.length()
        None => 0
      }
  }
}

///|
fn dsl_entity_frame_index(e : DslCompiledEntity, time : Double) -> Int32 {
  let n = dsl_entity_frame_count(e)
  if n <= 1 {
    0
  } else if e.durations.length() == 0 {
    0
  } else {
    frame_at(time, e.durations, e.loop_mode)
  }
}

///|
/// Currently active frame-event name for the scene at absolute time `time`.
/// Closed-form and stateless: frames are sampled with `frame_at`, events on the
/// current frame are returned (last matching event wins for a track).
fn dsl_scene_active_event(scene : DslScene, time : Double) -> String {
  let mut result = ""
  for i in 0..<scene.tracks.length() {
    let tr = scene.tracks[i]
    let e = scene.entities[tr.entity_index]
    let fi = dsl_entity_frame_index(e, time)
    for j in 0..<tr.events.length() {
      if tr.events[j].frame == fi {
        result = tr.events[j].name
      }
    }
  }
  result
}

///|
fn dsl_output_dither_mode(scene : DslScene) -> DitherMode {
  if !scene.quantization_explicit && scene.profile == DSL_PROFILE_INDEXED_DITHER {
    DitherFloydSteinberg
  } else if scene.quantization == DSL_QUANT_PALETTE_BAYER4 {
    DitherBayer4
  } else {
    DitherNone
  }
}

///|
fn dsl_rgb_channel(value : Int32, bits : Int32) -> Int32 {
  let depth = if bits < 1 { 1 } else if bits > 8 { 8 } else { bits }
  let shift = 8 - depth
  let quantized = value >> shift
  let expanded = if depth > shift {
    (quantized << shift) | (quantized >> (depth - shift))
  } else {
    quantized << shift
  }
  if expanded < 0 {
    0
  } else if expanded > 255 {
    255
  } else {
    expanded
  }
}

///|
fn dsl_apply_rgb565(scene : DslScene) -> Unit {
  let bits = if scene.rgb_bits.length() == 3 {
    scene.rgb_bits
  } else {
    FixedArray::from_array([5, 6, 5])
  }
  for i in 0..<scene.surface.pixels.length() {
    let color = scene.surface.pixels[i]
    scene.surface.pixels[i] = rgba(
      dsl_rgb_channel(red_of(color), bits[0]),
      dsl_rgb_channel(green_of(color), bits[1]),
      dsl_rgb_channel(blue_of(color), bits[2]),
      alpha_of(color),
    )
  }
}

///|
fn dsl_dynamic_output_palette(
  surface : Surface,
  budget : Int32,
) -> IndexedPalette {
  let colors : Array[Int32] = []
  for i in 0..<surface.pixels.length() {
    let color = surface.pixels[i]
    let mut found = false
    for known in colors {
      if known == color {
        found = true
      }
    }
    if !found {
      if colors.length() >= budget {
        continue
      }
      colors.push(color)
    }
  }
  if colors.length() == 0 {
    colors.push(TRANSPARENT)
  } else {
    let mut has_transparent = false
    for color in colors {
      if alpha_of(color) == 0 {
        has_transparent = true
      }
    }
    if !has_transparent && colors.length() < budget {
      colors.push(TRANSPARENT)
    }
  }
  IndexedPalette::new(FixedArray::from_array(colors))
}

///|
/// Final output pass runs only after every effect has modified the RGBA frame.
/// Legacy/default scenes take the immediate no-op path and allocate nothing.
fn dsl_apply_indexed_output(scene : DslScene) -> Unit {
  match scene.indexed_output {
    Some(_) => return
    None => ()
  }
  if scene.quantization == DSL_QUANT_NONE {
    scene.indexed_output = None
    return
  }
  let palette = match scene.output_palette {
    Some(palette) => palette
    None =>
      if scene.quantization == DSL_QUANT_RGB565 {
        dsl_apply_rgb565(scene)
        dsl_dynamic_output_palette(scene.surface, scene.color_budget)
      } else {
        return
      }
  }
  let transparent = compiler_output_transparent_index(palette)
  let bpp = compiler_output_bpp(palette.length())
  let mode = dsl_output_dither_mode(scene)
  let lint = quantize_surface_in_place(
    scene.surface,
    palette,
    mode,
    transparent,
  )
  let packed = index_surface(
    scene.surface,
    palette,
    bpp,
    DitherNone,
    transparent,
  )
  match (scene.art_indexed, scene.art_mask) {
    (Some(art), Some(mask)) =>
      for i in 0..<mask.length() {
        if mask[i] != 0 {
          let x = i % scene.width
          let y = i / scene.width
          packed.frame.set_index(x, y, art.get_index(x, y))
        }
      }
    _ => ()
  }
  scene.indexed_output = Some({
    frame: packed.frame,
    palette: packed.palette,
    lint,
  })
}

///|
/// Render a compiled .pxs scene into its owned framebuffer at absolute time
/// `time` seconds: clear, draw backdrops/layers, then 2D entities or the 2.5D /
/// 3D Stage (projected slice stacks + billboards, sorted with shadows).
fn dsl_render_scene(scene : DslScene, time : Double) -> Unit {
  scene.indexed_output = None
  scene.render_error = ""
  if scene.art_supplies_palette {
    scene.output_palette = None
    scene.art_palette = None
    match scene.art_mask {
      Some(mask) =>
        for i in 0..<mask.length() {
          mask[i] = (0).to_byte()
        }
      None => ()
    }
  }
  match scene.validate_params() {
    Ok(_) => ()
    Err(_) => return
  }
  dsl_advance_physics(scene, time)
  dsl_update_camera(scene, time)
  dsl_generator_prepare_surface(scene, time)
  scene.surface.clear(rgb(8, 10, 16))
  match scene.generator {
    Some(generator) => dsl_generator_render(scene, generator, time)
    None => {
      let active = dsl_scene_active_event(scene, time)
      for i in 0..<scene.backdrops.length() {
        dsl_render_backdrop(scene, scene.backdrops[i], time, active)
      }
      dsl_draw_particles(scene, time, false)
      if scene.space == SPACE_2D {
        if !dsl_render_entities_2d(scene, time) {
          return
        }
      } else {
        dsl_render_entities_stage(scene, time)
      }
      dsl_draw_particles(scene, time, true)
    }
  }
  dsl_apply_effect(scene, time)
  dsl_apply_indexed_output(scene)
}
