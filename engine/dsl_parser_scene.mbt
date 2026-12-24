///|
fn parse_camera_line(p : Parser, scene : DslSceneDef) -> Unit {
  if parser_at(p, TOK_IDENT) {
    let mode = parser_peek(p).text
    if mode == "orbit" || mode == "oblique" || mode == "flat" || mode == "iso" {
      ignore(parser_next(p))
      scene.camera.mode = mode
    }
  }
  while !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    let key = parser_expect_ident(p, "camera field")
    parser_expect_equals(p)
    if key == "origin" {
      let (x, y) = parser_parse_pair(p)
      scene.camera.origin_x = x
      scene.camera.origin_y = y
    } else if key == "target" {
      let (x, y) = parser_parse_pair(p)
      scene.camera.target_x = x
      scene.camera.target_y = y
    } else if key == "yaw" {
      scene.camera.yaw = parser_parse_expr_value(p)
    } else if key == "elevation" {
      scene.camera.elevation = parser_parse_expr_value(p)
    } else if key == "zoom" {
      scene.camera.zoom = parser_parse_expr_value(p)
    } else {
      parser_fail_here(p, "unknown camera field '" + key + "'")
    }
  }
  parser_end_line(p)
}

///|
fn parse_light_line(p : Parser, scene : DslSceneDef) -> Unit {
  while !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    let key = parser_expect_ident(p, "light field")
    parser_expect_equals(p)
    if key == "dir" {
      let (x, y, z) = parser_parse_triple(p)
      scene.light.x = dsl_eval(x, 0.0, 0.0)
      scene.light.y = dsl_eval(y, 0.0, 0.0)
      scene.light.z = dsl_eval(z, 0.0, 0.0)
    } else if key == "x" {
      scene.light.x = dsl_eval(parser_parse_expr_value(p), 0.0, 0.0)
    } else if key == "y" {
      scene.light.y = dsl_eval(parser_parse_expr_value(p), 0.0, 0.0)
    } else if key == "z" {
      scene.light.z = dsl_eval(parser_parse_expr_value(p), 0.0, 0.0)
    } else if key == "ambient" {
      scene.light.ambient = parser_parse_number(p)
    } else {
      parser_fail_here(p, "unknown light field '" + key + "'")
    }
  }
  parser_end_line(p)
}

///|
fn parse_pattern_style(p : Parser, name : String) -> Int32 {
  if name == "checker" {
    PATTERN_CHECKER
  } else if name == "stripes" {
    PATTERN_STRIPES
  } else if name == "brick" {
    PATTERN_BRICK
  } else {
    parser_fail_here(p, "unknown pattern kind '" + name + "'")
    PATTERN_CHECKER
  }
}

///|
fn parse_backdrop_op(
  p : Parser,
  line : Int32,
  col : Int32,
  parallax : Double,
) -> DslBackdropOp {
  let opname = parser_expect_ident(p, "backdrop operation")
  let kind = if opname == "gradient" {
    BD_GRADIENT
  } else if opname == "stars" {
    BD_STARS
  } else if opname == "glow" {
    BD_GLOW
  } else if opname == "ellipse" {
    BD_ELLIPSE
  } else if opname == "rect" {
    BD_RECT
  } else if opname == "line" {
    BD_LINE
  } else if opname == "polygon" {
    BD_POLYGON
  } else if opname == "text" {
    BD_TEXT
  } else if opname == "pattern" {
    BD_PATTERN
  } else if opname == "event_text" {
    BD_EVENT_TEXT
  } else if opname == "clouds" {
    BD_CLOUDS
  } else if opname == "water" {
    BD_WATER
  } else if opname == "rain" {
    BD_RAIN
  } else if opname == "snow" {
    BD_SNOW
  } else {
    parser_fail(p, line, col, "unknown backdrop operation '" + opname + "'")
    BD_RECT
  }
  let op = DslBackdropOp::blank(kind, line, col)
  op.parallax = parallax
  while !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    let key = parser_expect_ident(p, "backdrop field")
    parser_expect_equals(p)
    if key == "from" {
      op.color = parser_expect_color(p)
    } else if key == "to" {
      op.color2 = parser_expect_color(p)
    } else if key == "color" {
      op.color = parser_expect_color(p)
    } else if key == "color2" {
      op.color2 = parser_expect_color(p)
    } else if key == "ramp" {
      op.ramp = parser_expect_ident(p, "palette ramp name")
    } else if key == "x" {
      op.x = parser_parse_expr_value(p)
    } else if key == "y" {
      op.y = parser_parse_expr_value(p)
    } else if key == "w" {
      op.w = parser_parse_expr_value(p)
    } else if key == "h" {
      op.h = parser_parse_expr_value(p)
    } else if key == "x2" || key == "x1" {
      op.x2 = parser_parse_expr_value(p)
    } else if key == "y2" || key == "y1" {
      op.y2 = parser_parse_expr_value(p)
    } else if key == "cx" {
      op.x = parser_parse_expr_value(p)
    } else if key == "cy" {
      op.y = parser_parse_expr_value(p)
    } else if key == "rx" {
      op.rx = parser_parse_expr_value(p)
    } else if key == "ry" {
      op.ry = parser_parse_expr_value(p)
    } else if key == "alpha" {
      op.alpha = parser_parse_expr_value(p)
    } else if key == "text" {
      op.text = parser_expect(p, TOK_STR, "quoted text").text
    } else if key == "scale" {
      op.scale = parser_parse_int(p)
    } else if key == "count" {
      op.count = parser_parse_int(p)
    } else if key == "seed" {
      op.seed = parser_parse_int(p)
    } else if key == "y_max" {
      op.h = parser_parse_expr_value(p)
    } else if key == "speed" {
      op.speed = parser_parse_expr_value(p)
    } else if key == "thick" || key == "thickness" {
      op.thick = parser_parse_number(p)
    } else if key == "amp" || key == "amplitude" {
      op.amp = parser_parse_expr_value(p)
    } else if key == "step" || key == "gap" {
      op.step = parser_parse_expr_value(p)
    } else if key == "kind" {
      let name = parser_expect_ident(p, "checker|stripes|brick")
      op.style = parse_pattern_style(p, name)
    } else if key == "points" {
      ignore(parser_expect(p, TOK_LPAREN, "'('"))
      if !parser_at(p, TOK_RPAREN) {
        while true {
          op.points.push(parser_parse_expr_value(p))
          if parser_at(p, TOK_COMMA) {
            ignore(parser_next(p))
          } else {
            break
          }
        }
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
    } else if key == "colors" {
      ignore(parser_expect(p, TOK_LPAREN, "'('"))
      if !parser_at(p, TOK_RPAREN) {
        while true {
          op.colors.push(parser_expect_color(p))
          if parser_at(p, TOK_COMMA) {
            ignore(parser_next(p))
          } else {
            break
          }
        }
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
    } else {
      parser_fail_here(p, "unknown backdrop field '" + key + "'")
    }
  }
  parser_end_line(p)
  op
}

///|
fn parse_layer(p : Parser, scene : DslSceneDef) -> Unit {
  ignore(parser_expect_ident(p, "layer name"))
  let mut parallax = 1.0
  while !parser_at(p, TOK_LBRACE) &&
        !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    let key = parser_expect_ident(p, "layer attribute")
    parser_expect_equals(p)
    if key == "parallax" {
      parallax = parser_eval_number(p)
    } else {
      parser_fail_here(p, "unknown layer attribute '" + key + "'")
    }
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let op_line = parser_peek(p).line
    let op_col = parser_peek(p).col
    if parser_at_ident(p, "backdrop") {
      ignore(parser_next(p))
      let op = parse_backdrop_op(p, op_line, op_col, parallax)
      scene.backdrops.push(op)
    } else {
      parser_fail_here(p, "layer body expects 'backdrop ...' lines")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
}

///|
fn parse_quantization(p : Parser, scene : DslSceneDef) -> Unit {
  scene.quantization_explicit = true
  if parser_at_ident(p, "rgb") {
    ignore(parser_next(p))
    ignore(parser_expect(p, TOK_LPAREN, "'('"))
    let r = parser_parse_int(p)
    ignore(parser_expect(p, TOK_COMMA, "','"))
    let g = parser_parse_int(p)
    ignore(parser_expect(p, TOK_COMMA, "','"))
    let b = parser_parse_int(p)
    ignore(parser_expect(p, TOK_RPAREN, "')'"))
    scene.quantization = DSL_QUANT_RGB565
    scene.rgb_bits.push(r)
    scene.rgb_bits.push(g)
    scene.rgb_bits.push(b)
  } else {
    let name = parser_expect_ident(p, "none|palette|palette_bayer4|rgb(5,6,5)")
    if name == "none" {
      scene.quantization = DSL_QUANT_NONE
    } else if name == "palette" {
      scene.quantization = DSL_QUANT_PALETTE
    } else if name == "palette_bayer4" {
      scene.quantization = DSL_QUANT_PALETTE_BAYER4
    } else {
      parser_fail_here(p, "unknown quantization '" + name + "'")
    }
  }
}

///|
fn parse_scene(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "scene name")
  let (w, h) = if parser_at(p, TOK_DIM) {
    let d = parser_next(p)
    (d.ival, d.ival2)
  } else {
    let ww = parser_parse_int(p)
    let hh = parser_parse_int(p)
    (ww, hh)
  }
  let scene = DslSceneDef::blank(name, t0.line, t0.col)
  scene.width = w
  scene.height = h
  p.in_scene = true
  p.scene_exprs.clear()
  while !parser_at(p, TOK_LBRACE) &&
        !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    let key = parser_expect_ident(p, "scene header attribute")
    parser_expect_equals(p)
    if key == "space" {
      let v = parser_expect_ident(p, "2d|2.5d|3d")
      if v == "2d" {
        scene.space = SPACE_2D
      } else if v == "2.5d" {
        scene.space = SPACE_25D
      } else if v == "3d" {
        scene.space = SPACE_3D
      } else {
        parser_fail_here(p, "unknown scene space '" + v + "'")
      }
    } else if key == "palette" {
      scene.palette = parser_expect_ident(p, "palette name")
    } else if key == "profile" {
      let name = parser_expect_ident(p, "legacy|indexed|indexed_dither|rgb565")
      if name == "legacy" {
        scene.profile = DSL_PROFILE_LEGACY
      } else if name == "indexed" {
        scene.profile = DSL_PROFILE_INDEXED
      } else if name == "indexed_dither" {
        scene.profile = DSL_PROFILE_INDEXED_DITHER
      } else if name == "rgb565" {
        scene.profile = DSL_PROFILE_RGB565
      } else {
        parser_fail_here(p, "unknown profile '" + name + "'")
      }
    } else if key == "color_budget" {
      scene.color_budget = parser_parse_int(p)
    } else if key == "quantization" {
      parse_quantization(p, scene)
    } else {
      parser_fail_here(p, "unknown scene header attribute '" + key + "'")
    }
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let line = parser_peek(p).line
    let col = parser_peek(p).col
    let head = parser_expect_ident(p, "scene statement")
    if head == "camera" {
      parse_camera_line(p, scene)
    } else if head == "params" {
      parse_params(p, scene, line, col)
    } else if head == "generator" {
      if scene.generator is Some(_) {
        parser_fail(p, line, col, "duplicate generator block (only one per scene)")
      } else {
        parse_generator(p, scene, line, col)
      }
    } else if head == "light" {
      parse_light_line(p, scene)
    } else if head == "backdrop" {
      let op = parse_backdrop_op(p, line, col, 1.0)
      scene.backdrops.push(op)
    } else if head == "layer" {
      parse_layer(p, scene)
    } else if head == "entity" {
      parse_entity_line(p, scene, line, col)
    } else if head == "track" {
      parse_track(p, scene, line, col)
    } else if head == "physics" {
      if scene.physics is Some(_) {
        parser_fail(
          p, line, col, "duplicate physics block (only one per scene)",
        )
      } else {
        parse_physics(p, scene, line, col)
      }
    } else if head == "particle" {
      parse_particle(p, scene, line, col)
    } else if head == "effect" {
      if scene.effect is Some(_) {
        parser_fail(p, line, col, "duplicate effect block (only one per scene)")
      } else {
        parse_effect(p, scene, line, col)
      }
    } else {
      parser_fail(p, line, col, "unknown scene statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  if !parser_has_err(p) {
    match dsl_validate_param_refs(scene.params, p.scene_exprs) {
      Some(error) => parser_fail(p, error.line, error.col, error.message)
      None => ()
    }
  }
  p.in_scene = false
  doc.scenes.push(scene)
}
