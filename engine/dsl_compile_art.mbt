///|
fn compiler_build_arts(c : Compiler) -> Unit {
  for art in c.doc.arts {
    c.arts.push({
      name: art.name,
      origin: compiler_source_origin(c),
      pipeline: art.pipeline(),
    })
  }
}

///|
fn compiler_find_art(c : Compiler, name : String) -> DslNamedArt? {
  for art in c.arts {
    if art.name == name {
      return Some(art)
    }
  }
  None
}

///|
fn compiler_scene_has_art(scene : DslSceneDef) -> Bool {
  for entity in scene.entities {
    if entity.art != "" {
      return true
    }
  }
  false
}

///|
fn compiler_art_profile_tier(value : Int32) -> Int32 {
  if value == 16 {
    0
  } else if value == 32 {
    1
  } else if value == 64 {
    2
  } else {
    -1
  }
}

///|
fn compiler_art_literal_palette_key(entity : DslEntityDef) -> String? {
  match (entity.art_profile, entity.art_variant) {
    (DslNum(profile), DslNum(variant)) => {
      let tier = compiler_art_profile_tier(@math.floor(profile + 0.5).to_int())
      if tier < 0 {
        None
      } else {
        let palette_variant = @math.floor(variant + 0.5).to_int() & 1
        Some(tier.to_string() + ":" + palette_variant.to_string())
      }
    }
    _ => None
  }
}

///|
fn compiler_validate_art_scene(c : Compiler, scene : DslSceneDef) -> Unit {
  if !compiler_scene_has_art(scene) {
    return
  }
  if scene.space != SPACE_2D {
    compiler_fail(c, scene.line, scene.col, "art entities require a 2d scene")
  }
  if scene.palette != "" {
    compiler_fail(
      c,
      scene.line,
      scene.col,
      "art entities supply the scene palette; remove palette='" + scene.palette + "'",
    )
  }
  let quantization = compiler_effective_quantization(scene)
  if quantization != DSL_QUANT_PALETTE &&
    quantization != DSL_QUANT_PALETTE_BAYER4 {
    compiler_fail(
      c,
      scene.line,
      scene.col,
      "art output=indexed requires palette quantization",
    )
  }
  let mut first_key : String? = None
  for entity in scene.entities {
    if entity.art == "" {
      continue
    }
    match compiler_art_literal_palette_key(entity) {
      Some(key) =>
        match first_key {
          Some(first) =>
            if first != key {
              compiler_fail(
                c,
                entity.line,
                entity.col,
                "art entities in one indexed scene must share a palette",
              )
            }
          None => first_key = Some(key)
        }
      None => ()
    }
  }
}

///|
fn compiler_validate_art_entity(
  c : Compiler,
  scene : DslSceneDef,
  entity : DslEntityDef,
) -> Unit {
  if entity.art == "" {
    if entity.art_options {
      compiler_fail(
        c,
        entity.line,
        entity.col,
        "size/profile/variant/seed require an art entity",
      )
    }
    return
  }
  if scene.space != SPACE_2D {
    compiler_fail(c, entity.line, entity.col, "art entities are only supported in 2d scenes")
  }
  if entity.model != "" || entity.sprite != "" ||
    entity.clip != "" || entity.rig != "" {
    compiler_fail(
      c,
      entity.line,
      entity.col,
      "art entity cannot also specify model, sprite, clip or rig",
    )
  }
  if compiler_find_art(c, entity.art) is None {
    compiler_fail(c, entity.line, entity.col, "unknown art '" + entity.art + "'")
  }
  for (name, expr) in [
    ("profile", entity.art_profile),
    ("variant", entity.art_variant),
    ("seed", entity.art_seed),
    ("size", entity.art_w),
    ("size", entity.art_h),
  ] {
    match dsl_expr_uses_unknown_param(expr, scene.params) {
      Some(param) =>
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "art " + name + " references unknown variable '" + param + "'",
        )
      None => ()
    }
  }
  match entity.art_profile {
    DslNum(value) => {
      let tier = compiler_art_profile_tier(@math.floor(value + 0.5).to_int())
      if tier < 0 {
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "art profile must be 16, 32 or 64",
        )
      } else if (16 << tier) > scene.color_budget {
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "art palette exceeds color_budget " + scene.color_budget.to_string(),
        )
      }
    }
    _ => ()
  }
  for (name, expr) in [("width", entity.art_w), ("height", entity.art_h)] {
    match expr {
      DslNum(value) =>
        if value < 1.0 || value > 2048.0 {
          compiler_fail(
            c,
            entity.line,
            entity.col,
            "art " + name + " must be 1..2048",
          )
        }
      _ => ()
    }
  }
}

///|
fn compiler_compile_art_entity(
  c : Compiler,
  entity : DslEntityDef,
  param_env : DslParamEnv,
) -> DslCompiledArtEntity? {
  let art = match compiler_find_art(c, entity.art) {
    Some(value) => value
    None => return None
  }
  let tick = 0.0
  let profile_value = @math.floor(
    dsl_eval_with_env(entity.art_profile, 0.0, tick, param_env) + 0.5,
  ).to_int()
  let profile = compiler_art_profile_tier(profile_value)
  let variant = @math.floor(
    dsl_eval_with_env(entity.art_variant, 0.0, tick, param_env) + 0.5,
  ).to_int() & 15
  let seed = @math.floor(
    dsl_eval_with_env(entity.art_seed, 0.0, tick, param_env) + 0.5,
  ).to_int()
  let width = round_int(dsl_eval_with_env(entity.art_w, 0.0, tick, param_env))
  let height = round_int(dsl_eval_with_env(entity.art_h, 0.0, tick, param_env))
  if profile < 0 {
    compiler_fail(c, entity.line, entity.col, "art profile must be 16, 32 or 64")
    return None
  }
  if width <= 0 || height <= 0 || width > 2048 || height > 2048 {
    compiler_fail(c, entity.line, entity.col, "art size must be 1..2048")
    return None
  }
  Some({
    entity: ArtEntity::new(
      art.pipeline,
      seed,
      variant,
      profile,
      0,
      0,
      width,
      height,
      entity.flip_x,
    ),
    profile: entity.art_profile,
    variant: entity.art_variant,
    seed: entity.art_seed,
    width: entity.art_w,
    height: entity.art_h,
  })
}
