///|
fn compiler_apply_material(
  c : Compiler,
  base : StackMaterial,
  e : DslEntityDef,
  line : Int32,
  col : Int32,
) -> StackMaterial {
  let mut mat = base
  if e.material_ref != "" {
    mat = compiler_get_material(c, e.material_ref, line, col)
  }
  if e.material_custom {
    mat = StackMaterial::new(
      e.material.specular,
      e.material.shine,
      e.material.rim,
      e.material.bands,
    )
  }
  mat
}

///|
fn compiler_find_entity(
  entities : Array[DslCompiledEntity],
  name : String,
) -> Int32 {
  for i in 0..<entities.length() {
    if entities[i].name == name {
      return i.to_int()
    }
  }
  -1
}

///|
fn compiler_find_entity_def(
  entities : Array[DslEntityDef],
  name : String,
) -> Int32 {
  for i in 0..<entities.length() {
    if entities[i].name == name {
      return i.to_int()
    }
  }
  -1
}

///|
fn compiler_validate_entity(
  c : Compiler,
  scene : DslSceneDef,
  entity : DslEntityDef,
) -> Unit {
  if !entity.outlined || entity.outline_key == "" {
    ()
  } else {
    ignore(
      compiler_resolve_scene_color(
        c,
        scene,
        entity.outline_key,
        entity.line,
        entity.col,
      ),
    )
  }
  compiler_validate_art_entity(c, scene, entity)
  if entity.art != "" {
    return
  }
  if scene.space == SPACE_2D {
    if entity.rig != "" {
      compiler_fail(
        c,
        entity.line,
        entity.col,
        "2d scene does not support rig entities",
      )
    } else if entity.clip != "" {
      match compiler_find_clip(c, entity.clip) {
        Some(clip) =>
          match clip.frames {
            DslClipSprites(_) => ()
            DslClipModels(_) =>
              compiler_fail(
                c,
                entity.line,
                entity.col,
                "2d entity clip must contain sprites",
              )
          }
        None =>
          if !compiler_declares_clip(c, entity.clip) {
            compiler_fail(
              c,
              entity.line,
              entity.col,
              "unknown clip '" + entity.clip + "'",
            )
          }
      }
    } else if entity.sprite != "" {
      if compiler_find_sprite(c, entity.sprite) is None &&
        !compiler_declares_sprite(c, entity.sprite) {
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "unknown sprite '" + entity.sprite + "'",
        )
      }
    } else {
      compiler_fail(
        c,
        entity.line,
        entity.col,
        "2d entity '" + entity.name + "' needs art, sprite or clip",
      )
    }
  } else {
    if entity.rig != "" {
      ignore(compiler_try_get_rig(c, entity.rig, entity.line, entity.col))
    } else if entity.clip != "" {
      if compiler_find_clip(c, entity.clip) is None &&
        !compiler_declares_clip(c, entity.clip) {
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "unknown clip '" + entity.clip + "'",
        )
      }
    } else if entity.model != "" {
      if compiler_find_model(c, entity.model) is None &&
        !compiler_declares_model(c, entity.model) {
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "unknown model '" + entity.model + "'",
        )
      }
    } else if entity.sprite != "" {
      if compiler_find_sprite(c, entity.sprite) is None &&
        !compiler_declares_sprite(c, entity.sprite) {
        compiler_fail(
          c,
          entity.line,
          entity.col,
          "unknown sprite '" + entity.sprite + "'",
        )
      }
    } else {
      compiler_fail(
        c,
        entity.line,
        entity.col,
        "entity '" + entity.name + "' needs model, sprite or clip",
      )
    }
    if entity.material_ref != "" {
      ignore(
        compiler_get_material(c, entity.material_ref, entity.line, entity.col),
      )
    }
  }
}

///|
fn compiler_validate_scene(c : Compiler, scene : DslSceneDef) -> Unit {
  compiler_validate_scene_with_overrides(c, scene, 0, 0)
}

///|
fn compiler_validate_scene_with_overrides(
  c : Compiler,
  scene : DslSceneDef,
  override_w : Int32,
  override_h : Int32,
) -> Unit {
  ignore(compiler_validate_scene_names(c, scene))
  compiler_validate_indexed_profile(c, scene)
  compiler_validate_art_scene(c, scene)
  match scene.generator {
    Some(generator) =>
      match compiler_compile_generator(scene, generator) {
        Ok(_) => ()
        Err(error) => compiler_fail(c, error.line, error.col, error.message)
      }
    None => ()
  }
  let width = if override_w > 0 { override_w } else { scene.width }
  let height = if override_h > 0 { override_h } else { scene.height }
  if width <= 0 || height <= 0 || width > 2048 || height > 2048 {
    compiler_fail(c, scene.line, scene.col, "scene size must be 1..2048 pixels")
  }
  if scene.palette != "" && compiler_find_palette(c, scene.palette) is None {
    compiler_fail(
      c,
      scene.line,
      scene.col,
      "unknown palette '" + scene.palette + "'",
    )
  }
  if scene.space != SPACE_2D && scene.entities.length() > STAGE_CAP {
    compiler_fail(c, scene.line, scene.col, "too many entities for Stage")
  }
  for entity in scene.entities {
    compiler_validate_entity(c, scene, entity)
  }
  for track in scene.tracks {
    if compiler_find_entity_def(scene.entities, track.target) < 0 {
      compiler_fail(
        c,
        track.line,
        track.col,
        "track target entity '" + track.target + "' not found",
      )
    }
  }
  let physics_targets : Array[String] = []
  match scene.physics {
    Some(ph) => {
      if scene.space == SPACE_2D {
        compiler_fail(
          c,
          ph.line,
          ph.col,
          "physics is only supported in 2.5d/3d scenes",
        )
      }
      let bounds_valid = ph.xmin < ph.xmax &&
        ph.ymin < ph.ymax &&
        ph.zmin < ph.zmax
      if !bounds_valid {
        compiler_fail(
          c,
          ph.line,
          ph.col,
          "physics bounds min must be < max on every axis",
        )
      }
      if ph.gravity < 0.0 {
        compiler_fail(c, ph.line, ph.col, "physics gravity must be >= 0")
      }
      let span_x = ph.xmax - ph.xmin
      let span_y = ph.ymax - ph.ymin
      let span_z = ph.zmax - ph.zmin
      let min_span = if span_x < span_y { span_x } else { span_y }
      let smallest_span = if min_span < span_z { min_span } else { span_z }
      for ball in ph.balls {
        if ball.radius <= 0.0 {
          compiler_fail(
            c,
            ball.line,
            ball.col,
            "physics ball radius must be positive",
          )
        } else if bounds_valid && ball.radius * 2.0 >= smallest_span {
          compiler_fail(
            c,
            ball.line,
            ball.col,
            "physics ball diameter must fit inside bounds",
          )
        }
        if compiler_find_entity_def(scene.entities, ball.entity) < 0 {
          compiler_fail(
            c,
            ball.line,
            ball.col,
            "physics ball entity '" + ball.entity + "' not found",
          )
        } else if scene.space != SPACE_2D {
          let mut already_assigned = false
          for target in physics_targets {
            if target == ball.entity {
              already_assigned = true
            }
          }
          if already_assigned {
            compiler_fail(
              c,
              ball.line,
              ball.col,
              "entity '" + ball.entity + "' already has a physics ball",
            )
          } else {
            physics_targets.push(ball.entity)
          }
        }
      }
    }
    None => ()
  }
  match scene.effect {
    Some(fx) =>
      if fx.tint != "" {
        ignore(compiler_resolve_scene_color(c, scene, fx.tint, fx.line, fx.col))
      }
    None => ()
  }
  for particle in scene.particles {
    if particle.count <= 0 || particle.count > 4096 {
      compiler_fail(
        c,
        particle.line,
        particle.col,
        "particle count must be 1..4096",
      )
    }
    if particle.life <= 0.0 {
      compiler_fail(
        c,
        particle.line,
        particle.col,
        "particle life must be positive",
      )
    }
    if particle.size < 1 || particle.size > 64 {
      compiler_fail(
        c,
        particle.line,
        particle.col,
        "particle size must be 1..64",
      )
    }
    if particle.halo < 0 || particle.halo > 64 {
      compiler_fail(
        c,
        particle.line,
        particle.col,
        "particle halo must be 0..64",
      )
    }
    ignore(
      compiler_resolve_scene_color(
        c,
        scene,
        particle.color,
        particle.line,
        particle.col,
      ),
    )
    if particle.color2 != "" {
      ignore(
        compiler_resolve_scene_color(
          c,
          scene,
          particle.color2,
          particle.line,
          particle.col,
        ),
      )
    }
  }
  ignore(compiler_validate_backdrops(c, scene))
}

///|
fn compiler_clone_backdrop(
  c : Compiler,
  scene : DslSceneDef,
  op : DslBackdropOp,
) -> DslBackdropOp {
  let copy = DslBackdropOp::blank(op.kind, op.line, op.col)
  copy.parallax = op.parallax
  copy.color = op.color
  copy.color2 = op.color2
  copy.ramp = op.ramp
  copy.x = op.x
  copy.y = op.y
  copy.w = op.w
  copy.h = op.h
  copy.x2 = op.x2
  copy.y2 = op.y2
  copy.rx = op.rx
  copy.ry = op.ry
  copy.alpha = op.alpha
  copy.text = op.text
  for point in op.points {
    copy.points.push(point)
  }
  if op.ramp != "" {
    match compiler_find_scene_ramp(c, scene, op.ramp) {
      Some(colors) =>
        for i in 0..<colors.length() {
          copy.colors.push(dsl_color_to_hex_string(colors[i]))
        }
      None => ()
    }
  } else {
    for color in op.colors {
      copy.colors.push(color)
    }
  }
  copy.count = op.count
  copy.seed = op.seed
  copy.speed = op.speed
  copy.style = op.style
  copy.scale = op.scale
  copy.thick = op.thick
  copy.amp = op.amp
  copy.step = op.step
  copy
}

///|
fn compiler_validate_backdrops(c : Compiler, scene : DslSceneDef) -> Bool {
  let mut valid = true
  for op in scene.backdrops {
    let error_start = compiler_error_count(c)
    if op.ramp != "" {
      if op.kind != BD_GRADIENT {
        compiler_fail(
          c,
          op.line,
          op.col,
          "ramp is only valid for gradient backdrops",
        )
        valid = false
      }
      if op.color != "" || op.color2 != "" || op.colors.length() > 0 {
        compiler_fail(
          c,
          op.line,
          op.col,
          "gradient ramp conflicts with colors/from/to",
        )
        valid = false
      }
      match compiler_find_scene_ramp(c, scene, op.ramp) {
        Some(_) => ()
        None => {
          compiler_fail(c, op.line, op.col, "unknown ramp '" + op.ramp + "'")
          valid = false
        }
      }
    } else {
      if op.color != "" {
        ignore(
          compiler_resolve_scene_color(c, scene, op.color, op.line, op.col),
        )
      }
      if op.color2 != "" {
        ignore(
          compiler_resolve_scene_color(c, scene, op.color2, op.line, op.col),
        )
      }
      for color in op.colors {
        ignore(compiler_resolve_scene_color(c, scene, color, op.line, op.col))
      }
    }
    if compiler_failed_since(c, error_start) {
      valid = false
    }
    if op.kind == BD_STARS ||
      op.kind == BD_RAIN ||
      op.kind == BD_SNOW ||
      op.kind == BD_CLOUDS {
      if op.count < -1 || op.count > 4096 {
        compiler_fail(c, op.line, op.col, "backdrop count must be 0..4096")
        valid = false
      }
    }
    if op.kind == BD_PATTERN &&
      (op.scale < 1 || op.scale > 64 || op.thick <= 0.0 || op.thick > 64.0) {
      compiler_fail(c, op.line, op.col, "pattern scale/thickness must be 1..64")
      valid = false
    }
    if op.points.length() > 256 {
      compiler_fail(
        c,
        op.line,
        op.col,
        "backdrop polygon supports at most 256 points",
      )
      valid = false
    }
  }
  valid
}
