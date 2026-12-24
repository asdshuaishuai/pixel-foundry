///|
fn dsl_compile_scene(
  c : Compiler,
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslError] {
  if c.doc.scenes.length() == 0 {
    return Err(DslError::new(1, 1, "no scene declaration found in .pxs source"))
  }
  if scene_index < 0 || scene_index >= c.doc.scenes.length() {
    return Err(
      DslError::new(
        1,
        1,
        "scene index " +
        scene_index.to_string() +
        " out of range (" +
        c.doc.scenes.length().to_string() +
        " scene(s) in source)",
      ),
    )
  }
  let sd = c.doc.scenes[scene_index.to_int()]
  if !compiler_validate_scene_names(c, sd) {
    return Err(
      c.err.unwrap_or(DslError::new(sd.line, sd.col, "duplicate name")),
    )
  }
  let width = if override_w > 0 { override_w } else { sd.width }
  let height = if override_h > 0 { override_h } else { sd.height }
  if width <= 0 || height <= 0 || width > 2048 || height > 2048 {
    return Err(
      DslError::new(sd.line, sd.col, "scene size must be 1..2048 pixels"),
    )
  }
  let params = match DslParamState::from_definitions(sd.params) {
    Ok(state) => state
    Err(error) => return Err(error)
  }
  let generator = match sd.generator {
    Some(definition) =>
      match compiler_compile_generator(sd, definition) {
        Ok(compiled) => Some(compiled)
        Err(error) => return Err(error)
      }
    None => None
  }
  let param_env = params.env()
  compiler_generation_begin(c)
  let output_palette = compiler_output_palette(c, sd)
  let output_palette_length = match output_palette {
    Some(palette) => palette.length()
    None =>
      if compiler_effective_quantization(sd) == DSL_QUANT_RGB565 {
        sd.color_budget
      } else if compiler_scene_has_art(sd) {
        sd.color_budget
      } else {
        0
      }
  }
  // outline colour default: selected palette key "ink" or engine ink
  let outline_color = compiler_optional_scene_color(c, sd, "ink")
  let mut stage_opt : Stage? = None
  if sd.space != SPACE_2D {
    if !compiler_charge_alloc(
        c,
        STAGE_CAP.to_int64() * 21L,
        sd.line,
        sd.col,
        "scene stage",
      ) {
      return Err(
        c.err.unwrap_or(DslError::new(sd.line, sd.col, "allocation error")),
      )
    }
    let light : StackLight = {
      x: sd.light.x,
      y: sd.light.y,
      z: sd.light.z,
      ambient: sd.light.ambient,
    }
    stage_opt = Some(Stage::new(light))
  }
  let entities : Array[DslCompiledEntity] = []
  let mut ei = 0
  while ei < sd.entities.length() && !compiler_has_err(c) {
    let e = sd.entities[ei]
    ei += 1
    let out_color = if !e.outlined || e.outline_key == "" {
      outline_color
    } else {
      compiler_resolve_scene_color(c, sd, e.outline_key, e.line, e.col)
    }
    if compiler_has_err(c) {
      continue
    }
    let mut model_frames : FixedArray[SliceStack]? = None
    let mut sprite_frames : FixedArray[Sprite2D]? = None
    let mut art_opt : DslCompiledArtEntity? = None
    let mut rig_opt : Rig? = None
    let mut rig_yaws_opt : FixedArray[DslExpr]? = None
    let mut durations = FixedArray::from_array([1.0])
    let mut loop_mode = LOOP_LOOP
    let mut base_mat = StackMaterial::none()
    if sd.space == SPACE_2D {
      if e.art != "" {
        art_opt = compiler_compile_art_entity(c, e, param_env)
        if art_opt is None {
          continue
        }
      } else if e.rig != "" {
        compiler_fail(
          c,
          e.line,
          e.col,
          "2d scene does not support rig entities",
        )
        continue
      } else if e.clip != "" {
        let ci = compiler_get_clip_index(c, e.clip)
        if ci < 0 {
          compiler_fail(c, e.line, e.col, "unknown clip '" + e.clip + "'")
          continue
        }
        let cl = c.clips[ci]
        match cl.frames {
          DslClipSprites(f) => sprite_frames = Some(f)
          DslClipModels(_) => {
            compiler_fail(
              c,
              e.line,
              e.col,
              "2d entity clip must contain sprites",
            )
            continue
          }
        }
        durations = cl.durations
        loop_mode = cl.loop_mode
      } else if e.sprite != "" {
        let sp = compiler_get_sprite(c, e.sprite, e.line, e.col)
        if compiler_has_err(c) {
          continue
        }
        sprite_frames = Some(FixedArray::from_array([sp]))
      } else {
        compiler_fail(
          c,
          e.line,
          e.col,
          "2d entity '" + e.name + "' needs art, sprite or clip",
        )
        continue
      }
    } else if e.rig != "" {
      let ri = compiler_get_rig_index(c, e.rig)
      if ri < 0 {
        compiler_fail(c, e.line, e.col, "unknown rig '" + e.rig + "'")
        continue
      }
      let cr = c.rigs[ri]
      if !compiler_charge_alloc(
          c,
          cr.rig.parts.length().to_int64() * 76L,
          e.line,
          e.col,
          "entity rig clone",
        ) {
        return Err(
          c.err.unwrap_or(DslError::new(e.line, e.col, "allocation error")),
        )
      }
      let rig_copy = cr.rig.clone()
      if e.material_ref != "" || e.material_custom {
        let mat = compiler_apply_material(
          c,
          StackMaterial::none(),
          e,
          e.line,
          e.col,
        )
        if compiler_has_err(c) {
          continue
        }
        for pi in 0..<rig_copy.parts.length() {
          rig_copy.parts[pi].set_material(mat)
        }
      }
      rig_opt = Some(rig_copy)
      rig_yaws_opt = Some(cr.yaws)
    } else if e.clip != "" {
      let ci = compiler_get_clip_index(c, e.clip)
      if ci < 0 {
        compiler_fail(c, e.line, e.col, "unknown clip '" + e.clip + "'")
        continue
      }
      let cl = c.clips[ci]
      durations = cl.durations
      loop_mode = cl.loop_mode
      base_mat = cl.default_material
      match cl.frames {
        DslClipSprites(f) => sprite_frames = Some(f)
        DslClipModels(f) => model_frames = Some(f)
      }
    } else if e.model != "" {
      let m = compiler_get_model(c, e.model, e.line, e.col)
      if compiler_has_err(c) {
        continue
      }
      model_frames = Some(FixedArray::from_array([m.stack]))
      base_mat = m.material
    } else if e.sprite != "" {
      let sp = compiler_get_sprite(c, e.sprite, e.line, e.col)
      if compiler_has_err(c) {
        continue
      }
      sprite_frames = Some(FixedArray::from_array([sp]))
    } else {
      compiler_fail(
        c,
        e.line,
        e.col,
        "entity '" + e.name + "' needs model, sprite or clip",
      )
      continue
    }
    let mut stage_idx = -1
    if sd.space != SPACE_2D {
      let mat = compiler_apply_material(c, base_mat, e, e.line, e.col)
      if compiler_has_err(c) {
        continue
      }
      let se = match rig_opt {
        Some(rig) => StageEntity::from_rig(rig)
        None =>
          match model_frames {
            Some(frames) => {
              let clip = StackClip::new(frames, durations, loop_mode)
              StageEntity::from_clip(clip)
            }
            None =>
              match sprite_frames {
                Some(frames) =>
                  StageEntity::from_sprite_clip(frames, durations, loop_mode)
                None => StageEntity::new(SliceStack::new(1, 1, 1))
              }
          }
      }
      se.set_material(mat)
      se.set_outlined(e.outlined)
      se.set_outline_color(out_color)
      se.set_lit(e.lit)
      match stage_opt {
        Some(st) => {
          stage_idx = st.add(se)
          if stage_idx < 0 {
            compiler_fail(c, e.line, e.col, "too many entities for Stage")
            continue
          }
        }
        None => ()
      }
    }
    let ce : DslCompiledEntity = {
      name: e.name,
      model_frames,
      sprite_frames,
      art: art_opt,
      durations,
      loop_mode,
      stage_index: stage_idx,
      x: e.x,
      y: e.y,
      z: e.z,
      yaw: e.yaw,
      pitch: e.pitch,
      roll: e.roll,
      sway_x: e.sway_x,
      sway_phase: e.sway_phase,
      scale: e.scale,
      spacing: e.spacing,
      shadow: e.shadow,
      shadow_alpha: e.shadow_alpha,
      sort_bias: e.sort_bias,
      outlined: e.outlined,
      flip_x: e.flip_x,
      outline_color: out_color,
      physics_ball: -1,
      rig_yaws: rig_yaws_opt,
    }
    entities.push(ce)
  }
  if compiler_has_err(c) {
    return Err(c.err.unwrap_or(DslError::new(1, 1, "compile error")))
  }
  let tracks : Array[DslCompiledTrack] = []
  let mut ti = 0
  while ti < sd.tracks.length() {
    let td = sd.tracks[ti]
    ti += 1
    let idx = compiler_find_entity(entities, td.target)
    if idx < 0 {
      return Err(
        DslError::new(
          td.line,
          td.col,
          "track target entity '" + td.target + "' not found",
        ),
      )
    }
    tracks.push({
      entity_index: idx,
      events: FixedArray::from_array(td.events),
    })
  }
  let compiled_physics = match
    compiler_compile_physics(sd, entities, param_env) {
    Ok(physics) => physics
    Err(error) => return Err(error)
  }
  let mut compiled_effect : DslCompiledEffect? = None
  match sd.effect {
    Some(fx) => {
      let tint_col = if fx.tint == "" {
        0
      } else {
        compiler_resolve_scene_color(c, sd, fx.tint, fx.line, fx.col)
      }
      if compiler_has_err(c) {
        return Err(
          c.err.unwrap_or(DslError::new(fx.line, fx.col, "colour error")),
        )
      }
      compiled_effect = Some({
        vignette: fx.vignette,
        scanlines: fx.scanlines,
        tint: tint_col,
        tint_alpha: fx.tint_alpha,
      })
    }
    None => ()
  }
  let particles : Array[DslCompiledParticle] = []
  let mut pti = 0
  while pti < sd.particles.length() {
    let pd = sd.particles[pti]
    pti += 1
    if pd.count <= 0 || pd.count > 4096 {
      return Err(
        DslError::new(pd.line, pd.col, "particle count must be 1..4096"),
      )
    }
    if pd.life <= 0.0 {
      return Err(
        DslError::new(pd.line, pd.col, "particle life must be positive"),
      )
    }
    if pd.size < 1 || pd.size > 64 {
      return Err(DslError::new(pd.line, pd.col, "particle size must be 1..64"))
    }
    if pd.halo < 0 || pd.halo > 64 {
      return Err(DslError::new(pd.line, pd.col, "particle halo must be 0..64"))
    }
    let c1 = compiler_resolve_scene_color(c, sd, pd.color, pd.line, pd.col)
    let c2 = if pd.color2 == "" {
      c1
    } else {
      compiler_resolve_scene_color(c, sd, pd.color2, pd.line, pd.col)
    }
    if compiler_has_err(c) {
      return Err(
        c.err.unwrap_or(DslError::new(pd.line, pd.col, "colour error")),
      )
    }
    particles.push({
      count: pd.count,
      seed: pd.seed,
      life: pd.life,
      size: pd.size,
      halo: pd.halo,
      origin_x: pd.origin_x,
      origin_y: pd.origin_y,
      origin_z: pd.origin_z,
      spawn_x: pd.spawn_x,
      spawn_y: pd.spawn_y,
      spawn_z: pd.spawn_z,
      vel_x: pd.vel_x,
      vel_y: pd.vel_y,
      vel_z: pd.vel_z,
      spread_x: pd.spread_x,
      spread_y: pd.spread_y,
      spread_z: pd.spread_z,
      grav_x: pd.grav_x,
      grav_y: pd.grav_y,
      grav_z: pd.grav_z,
      color: c1,
      color2: c2,
      alpha: pd.alpha,
      front: pd.front,
    })
  }
  let cam0 = compiler_compile_camera(sd, param_env)
  if !compiler_validate_backdrops(c, sd) {
    return Err(
      c.err.unwrap_or(DslError::new(sd.line, sd.col, "backdrop error")),
    )
  }
  let backdrops : Array[DslBackdropOp] = []
  for i in 0..<sd.backdrops.length() {
    backdrops.push(compiler_clone_backdrop(c, sd, sd.backdrops[i]))
  }
  let alloc_height = match sd.generator {
    Some(generator) =>
      if generator.kind.code() == DslGeneratorVfxGallery.code() && height < 840 {
        840
      } else {
        height
      }
    None => height
  }
  let framebuffer_bytes = compiler_pixel_bytes(width, alloc_height) * 2L
  if !compiler_charge_alloc(
      c,
      framebuffer_bytes,
      sd.line,
      sd.col,
      "scene framebuffer",
    ) {
    return Err(
      c.err.unwrap_or(DslError::new(sd.line, sd.col, "allocation error")),
    )
  }
  if output_palette_length > 0 {
    if !compiler_charge_alloc(
        c,
        compiler_indexed_retained_bytes(width, height, output_palette_length),
        sd.line,
        sd.col,
        "indexed scene output",
      ) {
      return Err(
        c.err.unwrap_or(DslError::new(sd.line, sd.col, "allocation error")),
      )
    }
  }
  let scene : DslScene = {
    name: sd.name,
    name_bytes: dsl_param_name_bytes(sd.name),
    width,
    height,
    space: sd.space,
    colors: compiler_scene_colors(c, sd),
    camera: sd.camera,
    backdrops,
    entities,
    tracks,
    physics: compiled_physics,
    effect: compiled_effect,
    particles,
    generator,
    stage: stage_opt,
    camera_state: cam0,
    surface: Surface::new(width, height),
    scratch: Surface::new(width, height),
    outline_color,
    profile: sd.profile,
    quantization: compiler_effective_quantization(sd),
    quantization_explicit: sd.quantization_explicit,
    color_budget: sd.color_budget,
    rgb_bits: FixedArray::from_array(sd.rgb_bits),
    params,
    output_palette,
    art_supplies_palette: compiler_scene_has_art(sd),
    art_palette: None,
    art_indexed: None,
    art_mask: None,
    render_error: "",
    indexed_output: None,
    alloc_bytes: c.alloc_bytes,
    alloc_peak_bytes: c.alloc_peak_bytes,
  }
  Ok(scene)
}
