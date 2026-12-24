///|
fn parse_art(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "art name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let mut field : ArtField? = None
  let mut material : ArtMaterial? = None
  let mut palette : ArtPalette? = None
  let mut ramp : ArtRamp? = None
  let mut animation : ArtAnimation? = None
  let mut dither : ArtDither? = None
  let mut output : ArtOutput? = None
  let seen : Array[String] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let key = parser_expect_ident(p, "art stage")
    for existing in seen {
      if existing == key {
        parser_fail_here(p, "duplicate art stage '" + key + "'")
      }
    }
    if parser_has_err(p) {
      break
    }
    seen.push(key)
    parser_expect_equals(p)
    let value = parser_expect_ident(p, "art stage identifier")
    if key == "field" {
      field = art_field_from_name(value)
      if field is None {
        parser_fail_here(p, "unknown art field stage '" + value + "'")
      }
    } else if key == "material" {
      material = art_material_from_name(value)
      if material is None {
        parser_fail_here(p, "unknown art material stage '" + value + "'")
      }
    } else if key == "palette" {
      palette = art_palette_from_name(value)
      if palette is None {
        parser_fail_here(p, "unknown art palette stage '" + value + "'")
      }
    } else if key == "ramp" {
      ramp = art_ramp_from_name(value)
      if ramp is None {
        parser_fail_here(p, "unknown art ramp stage '" + value + "'")
      }
    } else if key == "animation" {
      animation = art_animation_from_name(value)
      if animation is None {
        parser_fail_here(p, "unknown art animation stage '" + value + "'")
      }
    } else if key == "dither" {
      dither = art_dither_from_name(value)
      if dither is None {
        parser_fail_here(p, "unknown art dither stage '" + value + "'")
      }
    } else if key == "output" {
      output = art_output_from_name(value)
      if output is None {
        parser_fail_here(p, "unknown art output stage '" + value + "'")
      }
    } else {
      parser_fail_here(p, "unknown art stage '" + key + "'")
      break
    }
    parser_end_line(p)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  for required in ["field", "material", "palette", "ramp", "animation", "dither", "output"] {
    let mut found = false
    for existing in seen {
      if existing == required {
        found = true
      }
    }
    if !found {
      parser_fail(
        p,
        t0.line,
        t0.col,
        "art '" + name + "' requires stage '" + required + "'",
      )
    }
  }
  match (field, material, palette, ramp, animation, dither, output) {
    (Some(field), Some(material), Some(palette), Some(ramp),
      Some(animation), Some(dither), Some(output)) =>
      doc.arts.push({
        name,
        field,
        material,
        palette,
        ramp,
        animation,
        dither,
        output,
        line: t0.line,
        col: t0.col,
      })
    _ => ()
  }
}
