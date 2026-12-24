///|
fn dsl_art_palettes_equal(left : IndexedPalette, right : IndexedPalette) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for i in 0..<left.length() {
    if left.color(i) != right.color(i) {
      return false
    }
  }
  true
}

///|
fn dsl_art_output_slot(scene : DslScene, palette : IndexedPalette) -> Bool {
  let bpp = compiler_output_bpp(palette.length())
  let indexed = match scene.art_indexed {
    Some(value) if value.bpp == bpp => value
    _ => {
      let value = match IndexedSurface::try_new(
        scene.width,
        scene.height,
        bpp,
        palette,
      ) {
        Some(value) => value
        None => {
          scene.render_error = "art indexed output allocation failed"
          return false
        }
      }
      value.transparent_index = compiler_output_transparent_index(palette)
      scene.art_indexed = Some(value)
      value
    }
  }
  let count = scene.width * scene.height
  match scene.art_mask {
    Some(value) if value.length() == count => ()
    Some(_) => {
      scene.art_mask = Some(FixedArray::make(count, (0).to_byte()))
      ()
    }
    None => {
      scene.art_mask = Some(FixedArray::make(count, (0).to_byte()))
      ()
    }
  }
  ignore(indexed)
  true
}

///|
fn dsl_render_art_entity(
  scene : DslScene,
  compiled : DslCompiledEntity,
  art : DslCompiledArtEntity,
  time : Double,
) -> Bool {
  let tick = @math.floor(time * 60.0)
  let env = scene.param_env()
  let profile_value = @math.floor(
    dsl_eval_with_env(art.profile, time, tick, env) + 0.5,
  ).to_int()
  let profile = compiler_art_profile_tier(profile_value)
  if profile < 0 {
    scene.render_error = "art profile must be 16, 32 or 64"
    return false
  }
  let variant = @math.floor(
    dsl_eval_with_env(art.variant, time, tick, env) + 0.5,
  ).to_int() & 15
  let seed = @math.floor(
    dsl_eval_with_env(art.seed, time, tick, env) + 0.5,
  ).to_int()
  let x = round_int(dsl_eval_with_env(compiled.x, time, tick, env))
  let y = round_int(dsl_eval_with_env(compiled.y, time, tick, env))
  let width = round_int(dsl_eval_with_env(art.width, time, tick, env))
  let height = round_int(dsl_eval_with_env(art.height, time, tick, env))
  if width <= 0 || height <= 0 || width > 2048 || height > 2048 {
    scene.render_error = "art size must be 1..2048"
    return false
  }
  art.entity.set_transform(x, y, width, height, compiled.flip_x)
  let frame = match art.entity.render(
    seed,
    variant,
    profile,
    dsl_generator_milliseconds(time),
  ) {
    Some(value) => value
    None => {
      scene.render_error = "art pipeline failed to render '" + compiled.name + "'"
      return false
    }
  }
  if frame.palette.length() > scene.color_budget {
    scene.render_error = "art palette exceeds color_budget " + scene.color_budget.to_string()
    return false
  }
  match scene.art_palette {
    Some(palette) =>
      if !dsl_art_palettes_equal(palette, frame.palette) {
        scene.render_error = "art entities in one indexed scene must share a palette"
        return false
      }
    None => {
      scene.art_palette = Some(frame.palette)
      scene.output_palette = Some(frame.palette)
    }
  }
  if !dsl_art_output_slot(scene, frame.palette) {
    return false
  }
  art.entity.blit_to(
    scene.surface,
    frame,
    scene.art_indexed,
    scene.art_mask,
  )
  true
}
