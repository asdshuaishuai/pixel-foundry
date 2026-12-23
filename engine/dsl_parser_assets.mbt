///|
fn parse_palette(p : Parser, doc : DslDocument) -> Unit {
  let name = parser_expect_ident(p, "palette name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let colors : Array[DslColorDef] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let key = parser_expect_ident(p, "palette colour key")
    if key == "ramp" &&
      parser_at(p, TOK_IDENT) &&
      parser_peek_offset(p, 1).kind == TOK_EQUALS {
      let ramp_name = parser_next(p).text
      parser_expect_equals(p)
      ignore(parser_expect(p, TOK_LPAREN, "'('"))
      let stops : Array[String] = []
      if !parser_at(p, TOK_RPAREN) {
        while true {
          stops.push(parser_expect_color(p))
          if parser_at(p, TOK_COMMA) {
            ignore(parser_next(p))
          } else {
            break
          }
        }
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
      if stops.length() < 2 {
        parser_fail_here(p, "ramp '" + ramp_name + "' needs at least 2 stops")
      }
      colors.push({
        name: dsl_palette_ramp_marker_key(ramp_name),
        color: stops.length(),
      })
      for i in 0..<stops.length() {
        colors.push({
          name: dsl_palette_ramp_stop_key(ramp_name, i, stops[i]),
          color: 0,
        })
      }
    } else {
      let hex = parser_expect(p, TOK_HEX, "hex colour like #1a1c2c")
      colors.push({ name: key, color: hex.ival, })
    }
    if parser_at(p, TOK_COMMA) {
      ignore(parser_next(p))
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.palettes.push({ name, colors, })
}

///|
fn parse_sprite(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "sprite name")
  let mut palette = ""
  while !parser_at(p, TOK_LBRACE) &&
        !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_EOF) {
    let key = parser_expect_ident(p, "sprite attribute")
    if key == "palette" {
      parser_expect_equals(p)
      palette = parser_expect_ident(p, "palette name")
    } else {
      parser_fail_here(p, "unknown sprite attribute '" + key + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let rows : Array[String] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    if parser_at(p, TOK_NEWLINE) {
      ignore(parser_next(p))
      continue
    }
    let row = parser_expect(p, TOK_STR, "quoted sprite row")
    rows.push(row.text)
    parser_skip_newlines(p)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.sprites.push({ name, palette, rows, line: t0.line, col: t0.col, })
}

///|
fn parse_material_kv_line(
  p : Parser,
  mat : DslMaterial,
  in_block : Bool,
) -> Unit {
  let key = parser_expect_ident(p, "material field")
  parser_expect_equals(p)
  if key == "specular" {
    mat.specular = parser_parse_number(p)
  } else if key == "shine" || key == "shininess" {
    mat.shine = parser_parse_number(p)
  } else if key == "rim" {
    mat.rim = parser_parse_number(p)
  } else if key == "bands" {
    mat.bands = parser_parse_int(p)
  } else {
    parser_fail_here(p, "unknown material field '" + key + "'")
  }
  if in_block {
    parser_end_line(p)
  }
}

///|
fn parse_named_material(p : Parser, doc : DslDocument) -> Unit {
  let name = parser_expect_ident(p, "material name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let mat = DslMaterial::none()
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    parse_material_kv_line(p, mat, true)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.materials.push({ name, material: mat, })
}

///|
fn parse_shape_colors(p : Parser) -> Array[String] {
  let out : Array[String] = []
  ignore(parser_expect(p, TOK_LPAREN, "'('"))
  if parser_at(p, TOK_RPAREN) {
    ignore(parser_next(p))
    return out
  }
  while true {
    out.push(parser_expect_color(p))
    if parser_at(p, TOK_COMMA) {
      ignore(parser_next(p))
    } else {
      break
    }
  }
  ignore(parser_expect(p, TOK_RPAREN, "')'"))
  out
}

///|
fn parse_model(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "model name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let m = DslModelDef::blank(name, t0.line, t0.col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let head = parser_expect_ident(p, "model statement")
    if head == "slices" {
      m.kind = MODEL_SLICES
      while parser_at(p, TOK_IDENT) && !parser_has_err(p) {
        m.slices.push(parser_next(p).text)
      }
      parser_end_line(p)
    } else if head == "carve" {
      m.kind = MODEL_CARVE
      while !parser_at(p, TOK_NEWLINE) &&
            !parser_at(p, TOK_RBRACE) &&
            !parser_at(p, TOK_EOF) &&
            !parser_has_err(p) {
        let key = parser_expect_ident(p, "carve side")
        parser_expect_equals(p)
        let val = parser_expect_ident(p, "sprite name")
        if key == "top" {
          m.carve_top = val
        } else if key == "side" {
          m.carve_side = val
        } else if key == "front" {
          m.carve_front = val
        } else if key == "back" {
          m.carve_back = val
        } else {
          parser_fail_here(p, "unknown carve key '" + key + "'")
        }
      }
      parser_end_line(p)
    } else if head == "sphere" ||
      head == "torus" ||
      head == "cylinder" ||
      head == "box" ||
      head == "cone" {
      if head == "sphere" {
        m.kind = MODEL_SPHERE
      } else if head == "torus" {
        m.kind = MODEL_TORUS
      } else if head == "cylinder" {
        m.kind = MODEL_CYLINDER
      } else if head == "box" {
        m.kind = MODEL_BOX
      } else {
        m.kind = MODEL_CONE
      }
      while !parser_at(p, TOK_NEWLINE) &&
            !parser_at(p, TOK_RBRACE) &&
            !parser_at(p, TOK_EOF) &&
            !parser_has_err(p) {
        let key = parser_expect_ident(p, "shape field")
        parser_expect_equals(p)
        if key == "size" {
          m.shape_size = parser_parse_int(p)
        } else if key == "slices" {
          m.shape_count = parser_parse_int(p)
        } else if key == "w" {
          m.shape_w = parser_parse_int(p)
        } else if key == "h" {
          m.shape_h = parser_parse_int(p)
        } else if key == "major" {
          m.shape_major = parser_parse_number(p)
        } else if key == "minor" {
          m.shape_minor = parser_parse_number(p)
        } else if key == "colors" {
          m.shape_colors = parse_shape_colors(p)
        } else if key == "style" {
          let s = parser_expect_ident(p, "shape style")
          m.shape_style = style_from_name(p, s)
        } else {
          parser_fail_here(p, "unknown shape field '" + key + "'")
        }
      }
      parser_end_line(p)
    } else if head == "normals" {
      m.normals = true
      parser_end_line(p)
    } else if head == "emissive" {
      let t = parser_peek(p)
      if t.kind == TOK_IDENT && t.text == "all" {
        ignore(parser_next(p))
        m.emissive_mode = 1
      } else {
        m.emissive_color = parser_expect_color(p)
        m.emissive_mode = 2
      }
      m.emissive_strength = parser_parse_int(p)
      parser_end_line(p)
    } else if head == "material" {
      if parser_at(p, TOK_EQUALS) {
        ignore(parser_next(p))
        m.material_ref = parser_expect_ident(p, "material name")
        parser_end_line(p)
      } else if parser_at(p, TOK_NEWLINE) || parser_at(p, TOK_RBRACE) {
        parser_fail_here(p, "expected material fields after 'material'")
      } else {
        parse_material_kv_line(p, m.material, false)
        while !parser_at(p, TOK_NEWLINE) &&
              !parser_at(p, TOK_RBRACE) &&
              !parser_at(p, TOK_EOF) &&
              !parser_has_err(p) {
          parse_material_kv_line(p, m.material, false)
        }
        parser_end_line(p)
      }
    } else {
      parser_fail_here(p, "unknown model statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.models.push(m)
}

///|
fn parse_rig(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "rig name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let parts : Array[DslRigPartDef] = []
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
    let head = parser_expect_ident(p, "rig statement")
    if head == "part" {
      let pn = parser_expect_ident(p, "part name")
      let part = DslRigPartDef::blank(line, col)
      part.name = pn
      while !parser_at(p, TOK_NEWLINE) &&
            !parser_at(p, TOK_RBRACE) &&
            !parser_at(p, TOK_EOF) &&
            !parser_has_err(p) {
        let key = parser_expect_ident(p, "part field")
        parser_expect_equals(p)
        if key == "model" {
          part.model = parser_expect_ident(p, "model name")
        } else if key == "parent" {
          part.parent = parser_expect_ident(p, "parent part name")
        } else if key == "offset" {
          let (ox, oy, oz) = parser_parse_triple(p)
          part.offset_x = dsl_eval(ox, 0.0, 0.0)
          part.offset_y = dsl_eval(oy, 0.0, 0.0)
          part.offset_z = dsl_eval(oz, 0.0, 0.0)
        } else if key == "pivot" {
          let (px, py) = parser_parse_pair(p)
          part.pivot_x = dsl_eval(px, 0.0, 0.0)
          part.pivot_y = dsl_eval(py, 0.0, 0.0)
        } else if key == "yaw" {
          part.yaw = parser_parse_expr_value(p)
        } else if key == "offset_z" {
          part.offset_z = parser_eval_number(p)
        } else {
          parser_fail_here(p, "unknown part field '" + key + "'")
        }
      }
      parser_end_line(p)
      parts.push(part)
    } else {
      parser_fail(p, line, col, "unknown rig statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.rigs.push({ name, parts, line: t0.line, col: t0.col, })
}

///|
fn parse_clip(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "clip name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let c = DslClipDef::blank(name, t0.line, t0.col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let head = parser_expect_ident(p, "clip statement")
    if head == "frames" {
      while parser_at(p, TOK_IDENT) && !parser_has_err(p) {
        c.frames.push(parser_next(p).text)
      }
      parser_end_line(p)
    } else if head == "durations" {
      while (parser_at(p, TOK_NUM) || parser_at(p, TOK_MINUS)) &&
            !parser_has_err(p) {
        c.durations.push(parser_parse_number(p))
      }
      parser_end_line(p)
    } else if head == "loop" {
      let mode = parser_expect_ident(p, "loop|once|pingpong")
      c.loop_mode = loop_name_to_mode(p, mode)
      parser_end_line(p)
    } else {
      parser_fail_here(p, "unknown clip statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.clips.push(c)
}
