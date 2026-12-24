///|
fn parse_entity_line(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  let name = parser_expect_ident(p, "entity name")
  let e = DslEntityDef::blank(name, line, col)
  while !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    let key = parser_expect_ident(p, "entity field")
    parser_expect_equals(p)
    if key == "model" {
      e.model = parser_expect_ident(p, "model name")
    } else if key == "sprite" {
      e.sprite = parser_expect_ident(p, "sprite name")
    } else if key == "art" {
      e.art = parser_expect_ident(p, "art name")
      e.art_options = true
    } else if key == "size" {
      let (w, h) = parser_parse_pair(p)
      e.art_w = w
      e.art_h = h
      e.art_options = true
    } else if key == "profile" {
      e.art_profile = parser_parse_expr_value(p)
      e.art_options = true
    } else if key == "variant" {
      e.art_variant = parser_parse_expr_value(p)
      e.art_options = true
    } else if key == "seed" {
      e.art_seed = parser_parse_expr_value(p)
      e.art_options = true
    } else if key == "clip" {
      e.clip = parser_expect_ident(p, "clip name")
    } else if key == "rig" {
      e.rig = parser_expect_ident(p, "rig name")
    } else if key == "at" {
      let (x, y, z) = parser_parse_triple(p)
      e.x = x
      e.y = y
      e.z = z
    } else if key == "x" {
      e.x = parser_parse_expr_value(p)
    } else if key == "y" {
      e.y = parser_parse_expr_value(p)
    } else if key == "z" {
      e.z = parser_parse_expr_value(p)
    } else if key == "yaw" {
      e.yaw = parser_parse_expr_value(p)
    } else if key == "pitch" {
      e.pitch = parser_parse_expr_value(p)
    } else if key == "roll" {
      e.roll = parser_parse_expr_value(p)
    } else if key == "sway_x" || key == "sway" {
      e.sway_x = parser_parse_expr_value(p)
    } else if key == "sway_phase" {
      e.sway_phase = parser_parse_expr_value(p)
    } else if key == "scale" {
      e.scale = parser_parse_expr_value(p)
    } else if key == "spacing" {
      e.spacing = parser_parse_expr_value(p)
    } else if key == "shadow" {
      e.shadow = parser_parse_expr_value(p)
    } else if key == "shadow_alpha" {
      e.shadow_alpha = parser_parse_expr_value(p)
    } else if key == "sort_bias" {
      e.sort_bias = parser_parse_expr_value(p)
    } else if key == "lit" {
      e.lit = parser_parse_bool(p)
    } else if key == "outlined" || key == "outline" {
      e.outlined = parser_parse_bool(p)
    } else if key == "outline_color" {
      e.outline_key = parser_expect_color(p)
    } else if key == "flip_x" || key == "flip" {
      e.flip_x = parser_parse_bool(p)
    } else if key == "material" {
      e.material_ref = parser_expect_ident(p, "material name")
    } else if key == "specular" {
      e.material.specular = parser_eval_number(p)
      e.material_custom = true
    } else if key == "shine" || key == "shininess" {
      e.material.shine = parser_eval_number(p)
      e.material_custom = true
    } else if key == "rim" {
      e.material.rim = parser_eval_number(p)
      e.material_custom = true
    } else if key == "bands" {
      e.material.bands = parser_parse_int(p)
      e.material_custom = true
    } else {
      parser_fail_here(p, "unknown entity field '" + key + "'")
    }
  }
  parser_end_line(p)
  scene.entities.push(e)
}

///|
fn parse_track(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  let target = parser_expect_ident(p, "track entity name")
  if !parser_at_ident(p, "events") {
    parser_fail_here(p, "expected 'events' after track target")
  } else {
    ignore(parser_next(p))
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let events : Array[DslEventDef] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let frame = parser_parse_int(p)
    let ev_name = parser_expect(p, TOK_STR, "event name string").text
    let value = parser_parse_int(p)
    events.push({ frame, name: ev_name, value, })
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  scene.tracks.push({ target, events, line, col, })
}

///|
fn parser_parse_six(
  p : Parser,
) -> (Double, Double, Double, Double, Double, Double) {
  let paren = parser_at(p, TOK_LPAREN)
  if paren {
    ignore(parser_next(p))
  }
  let a = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let b = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let c = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let d = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let e = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let f = parser_eval_number(p)
  if paren {
    ignore(parser_expect(p, TOK_RPAREN, "')'"))
  }
  (a, b, c, d, e, f)
}

///|
fn parse_physics(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let ph = DslPhysicsDef::default(line, col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let head = parser_expect_ident(p, "physics statement")
    if head == "gravity" {
      parser_expect_equals(p)
      ph.gravity = parser_eval_number(p)
      parser_end_line(p)
    } else if head == "bounds" {
      parser_expect_equals(p)
      let (xmin, xmax, ymin, ymax, zmin, zmax) = parser_parse_six(p)
      ph.xmin = xmin
      ph.xmax = xmax
      ph.ymin = ymin
      ph.ymax = ymax
      ph.zmin = zmin
      ph.zmax = zmax
      parser_end_line(p)
    } else if head == "ball" {
      let b = DslPhysBallDef::blank(line, col)
      while !parser_at(p, TOK_NEWLINE) &&
            !parser_at(p, TOK_RBRACE) &&
            !parser_at(p, TOK_EOF) &&
            !parser_has_err(p) {
        let key = parser_expect_ident(p, "ball field")
        parser_expect_equals(p)
        if key == "entity" {
          b.entity = parser_expect_ident(p, "entity name")
        } else if key == "radius" {
          b.radius = parser_eval_number(p)
        } else if key == "restitution" {
          b.restitution = parser_eval_number(p)
        } else if key == "velocity" {
          let (vx, vy, vz) = parser_parse_triple(p)
          b.vx = dsl_eval(vx, 0.0, 0.0)
          b.vy = dsl_eval(vy, 0.0, 0.0)
          b.vz = dsl_eval(vz, 0.0, 0.0)
        } else if key == "vx" {
          b.vx = parser_eval_number(p)
        } else if key == "vy" {
          b.vy = parser_eval_number(p)
        } else if key == "vz" {
          b.vz = parser_eval_number(p)
        } else {
          parser_fail_here(p, "unknown physics ball field '" + key + "'")
        }
      }
      parser_end_line(p)
      ph.balls.push(b)
    } else {
      parser_fail(p, line, col, "unknown physics statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  scene.physics = Some(ph)
}

///|
fn parse_particle(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  let name = parser_expect_ident(p, "particle name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let pt = DslParticleDef::blank(name, line, col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let key = parser_expect_ident(p, "particle field")
    parser_expect_equals(p)
    if key == "count" {
      pt.count = parser_parse_int(p)
    } else if key == "seed" {
      pt.seed = parser_parse_int(p)
    } else if key == "life" {
      pt.life = parser_eval_number(p)
    } else if key == "size" {
      pt.size = parser_parse_int(p)
    } else if key == "halo" {
      pt.halo = parser_parse_int(p)
    } else if key == "alpha" {
      pt.alpha = parser_parse_expr_value(p)
    } else if key == "color" {
      pt.color = parser_expect_color(p)
    } else if key == "color2" {
      pt.color2 = parser_expect_color(p)
    } else if key == "layer" {
      let v = parser_expect_ident(p, "front|back")
      if v == "front" {
        pt.front = true
      } else if v == "back" {
        pt.front = false
      } else {
        parser_fail_here(p, "particle layer must be front or back")
      }
    } else if key == "origin" {
      let (x, y, z) = parser_parse_triple(p)
      pt.origin_x = x
      pt.origin_y = y
      pt.origin_z = z
    } else if key == "spawn" || key == "radius" {
      let (x, y, z) = parser_parse_triple(p)
      pt.spawn_x = dsl_eval(x, 0.0, 0.0)
      pt.spawn_y = dsl_eval(y, 0.0, 0.0)
      pt.spawn_z = dsl_eval(z, 0.0, 0.0)
    } else if key == "velocity" {
      let (x, y, z) = parser_parse_triple(p)
      pt.vel_x = dsl_eval(x, 0.0, 0.0)
      pt.vel_y = dsl_eval(y, 0.0, 0.0)
      pt.vel_z = dsl_eval(z, 0.0, 0.0)
    } else if key == "spread" {
      let (x, y, z) = parser_parse_triple(p)
      pt.spread_x = dsl_eval(x, 0.0, 0.0)
      pt.spread_y = dsl_eval(y, 0.0, 0.0)
      pt.spread_z = dsl_eval(z, 0.0, 0.0)
    } else if key == "gravity" {
      let (x, y, z) = parser_parse_triple(p)
      pt.grav_x = dsl_eval(x, 0.0, 0.0)
      pt.grav_y = dsl_eval(y, 0.0, 0.0)
      pt.grav_z = dsl_eval(z, 0.0, 0.0)
    } else {
      parser_fail_here(p, "unknown particle field '" + key + "'")
    }
    parser_end_line(p)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  scene.particles.push(pt)
}

///|
fn parse_effect(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let fx = DslEffectDef::default(line, col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let key = parser_expect_ident(p, "effect field")
    parser_expect_equals(p)
    if key == "vignette" {
      fx.vignette = parser_parse_expr_value(p)
    } else if key == "scanlines" {
      fx.scanlines = parser_parse_expr_value(p)
    } else if key == "tint" {
      fx.tint = parser_expect_color(p)
    } else if key == "tint_alpha" {
      fx.tint_alpha = parser_parse_expr_value(p)
    } else {
      parser_fail_here(p, "unknown effect field '" + key + "'")
    }
    parser_end_line(p)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  scene.effect = Some(fx)
}
