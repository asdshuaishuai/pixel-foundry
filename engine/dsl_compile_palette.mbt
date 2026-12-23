///|
fn dsl_char_key(ch : Char) -> String {
  let sb = StringBuilder()
  sb.write_char(ch)
  sb.to_string()
}

///|
fn compiler_resolve_color(
  c : Compiler,
  cref : String,
  line : Int32,
  col : Int32,
) -> Int32 {
  if cref == "" {
    return 0
  }
  let chars = cref.to_array()
  if chars.length() > 0 && chars[0].to_int() == 35 {
    return dsl_parse_hex_string(cref)
  }
  match dsl_color_lookup(c.colors, cref) {
    Some(color) => color
    None => {
      compiler_fail(c, line, col, "unknown colour '" + cref + "'")
      0
    }
  }
}

///|
fn compiler_resolve_scene_color(
  c : Compiler,
  scene : DslSceneDef,
  cref : String,
  line : Int32,
  col : Int32,
) -> Int32 {
  if cref == "" {
    return 0
  }
  let chars = cref.to_array()
  if chars.length() > 0 && chars[0].to_int() == 35 {
    return dsl_parse_hex_string(cref)
  }
  if scene.palette != "" {
    match compiler_find_palette(c, scene.palette) {
      Some(palette) =>
        match compiler_palette_color(palette, cref) {
          Some(color) => color
          None => {
            compiler_fail(
              c,
              line,
              col,
              "unknown colour '" + cref + "' in palette '" + scene.palette + "'",
            )
            0
          }
        }
      None => {
        compiler_fail(c, line, col, "unknown palette '" + scene.palette + "'")
        0
      }
    }
  } else {
    compiler_resolve_color(c, cref, line, col)
  }
}

///|
fn compiler_optional_scene_color(
  c : Compiler,
  scene : DslSceneDef,
  cref : String,
) -> Int32 {
  if scene.palette != "" {
    match compiler_find_palette(c, scene.palette) {
      Some(palette) =>
        compiler_palette_color(palette, cref).unwrap_or(rgba(26, 28, 44, 255))
      None => rgba(26, 28, 44, 255)
    }
  } else {
    compiler_optional_color(c, cref)
  }
}

///|
fn compiler_optional_color(c : Compiler, cref : String) -> Int32 {
  dsl_color_value(c.colors, cref, rgba(26, 28, 44, 255))
}

///|
fn compiler_find_palette(c : Compiler, name : String) -> DslPaletteSnapshot? {
  // A declaration in the current document wins by name over imported snapshots.
  for palette in c.palettes {
    if palette.is_local && palette.name == name {
      return Some(palette)
    }
  }
  for palette in c.palettes {
    if palette.name == name {
      return Some(palette)
    }
  }
  None
}

///|
fn compiler_scene_colors(
  c : Compiler,
  scene : DslSceneDef,
) -> Array[DslColorPair] {
  if scene.palette != "" {
    match compiler_find_palette(c, scene.palette) {
      Some(palette) => {
        let colors : Array[DslColorPair] = []
        for entry in palette.colors {
          if dsl_palette_ramp_is_marker(entry.key) ||
            dsl_palette_ramp_is_stop(entry.key) {
            continue
          }
          colors.push(entry)
        }
        colors
      }
      None => []
    }
  } else {
    c.colors
  }
}

///|
fn compiler_build_colors(c : Compiler) -> Unit {
  let origin = compiler_source_origin(c)
  for p in c.doc.palettes {
    let colors : Array[DslColorPair] = []
    let ramp_defs : Array[(String, Int32)] = []
    for i in 0..<p.colors.length() {
      let key = p.colors[i].name
      if dsl_palette_ramp_is_marker(key) {
        ramp_defs.push((dsl_palette_ramp_marker_name(key), p.colors[i].color))
      } else if dsl_palette_ramp_is_stop(key) {
        ()
      } else {
        colors.push({ key, color: p.colors[i].color, })
      }
    }
    let palette : DslPaletteSnapshot = {
      name: p.name,
      colors,
      origin,
      is_local: true,
    }
    let ramp_names : Array[String] = []
    for def in ramp_defs {
      let name = def.0
      let count = def.1
      let mut duplicate = false
      for known in ramp_names {
        if known == name {
          duplicate = true
        }
      }
      if duplicate {
        compiler_fail(
          c,
          1,
          1,
          "duplicate ramp '" + name + "' in palette '" + p.name + "'",
        )
        continue
      }
      ramp_names.push(name)
      if count < 2 {
        compiler_fail(c, 1, 1, "ramp '" + name + "' needs at least 2 stops")
        continue
      }
      let resolved = FixedArray::make(count, 0)
      let found = FixedArray::make(count, false)
      let stop_keys : Array[String] = []
      for _ in 0..<count {
        stop_keys.push("")
      }
      for entry in p.colors {
        if !dsl_palette_ramp_is_stop(entry.name) {
          continue
        }
        match dsl_palette_ramp_stop_info(entry.name) {
          Some((stop_name, index, stop_key)) =>
            if stop_name == name {
              if index >= 0 && index < count {
                if found[index] {
                  compiler_fail(
                    c,
                    1,
                    1,
                    "duplicate stop " +
                    index.to_string() +
                    " in ramp '" +
                    name +
                    "'",
                  )
                } else {
                  found[index] = true
                  stop_keys[index] = stop_key
                }
              } else {
                compiler_fail(
                  c,
                  1,
                  1,
                  "ramp '" + name + "' stop index out of range",
                )
              }
            }
          None => ()
        }
      }
      let mut missing = false
      for i in 0..<count {
        if !found[i] {
          compiler_fail(
            c,
            1,
            1,
            "ramp '" + name + "' missing stop " + i.to_string(),
          )
          missing = true
        }
      }
      if missing {
        ()
      } else {
        for i in 0..<count {
          let stop_key = stop_keys[i]
          let chars = stop_key.to_array()
          let color = if chars.length() > 0 && chars[0].to_int() == 35 {
            dsl_parse_hex_string(stop_key)
          } else {
            match compiler_palette_color(palette, stop_key) {
              Some(value) => value
              None => {
                compiler_fail(
                  c,
                  1,
                  1,
                  "unknown colour '" + stop_key + "' in ramp '" + name + "'",
                )
                0
              }
            }
          }
          resolved[i] = color
        }
        palette.colors.push({
          key: dsl_palette_ramp_marker_key(name),
          color: count,
        })
        for i in 0..<count {
          palette.colors.push({
            key: dsl_palette_ramp_stop_key(name, i, stop_keys[i]),
            color: resolved[i],
          })
        }
      }
    }
    c.palettes.push(palette)
    for color in colors {
      c.colors.push(color)
    }
  }
}

///|
fn compiler_find_palette_ramp(
  palette : DslPaletteSnapshot,
  name : String,
) -> FixedArray[Int32]? {
  let mut count = -1
  for entry in palette.colors {
    if dsl_palette_ramp_is_marker(entry.key) &&
      dsl_palette_ramp_marker_name(entry.key) == name {
      count = entry.color
    }
  }
  if count < 2 {
    return None
  }
  let colors = FixedArray::make(count, 0)
  let found = FixedArray::make(count, false)
  for entry in palette.colors {
    if !dsl_palette_ramp_is_stop(entry.key) {
      continue
    }
    match dsl_palette_ramp_stop_info(entry.key) {
      Some((stop_name, index, _)) =>
        if stop_name == name && index >= 0 && index < count {
          colors[index] = entry.color
          found[index] = true
        }
      None => ()
    }
  }
  for i in 0..<count {
    if !found[i] {
      return None
    }
  }
  Some(colors)
}

///|
fn compiler_find_scene_ramp(
  c : Compiler,
  scene : DslSceneDef,
  name : String,
) -> FixedArray[Int32]? {
  if scene.palette != "" {
    match compiler_find_palette(c, scene.palette) {
      Some(palette) => compiler_find_palette_ramp(palette, name)
      None => None
    }
  } else {
    for palette in c.palettes {
      match compiler_find_palette_ramp(palette, name) {
        Some(colors) => return Some(colors)
        None => ()
      }
    }
    None
  }
}

///|
fn compiler_palette_color(palette : DslPaletteSnapshot, key : String) -> Int32? {
  for i in 0..<palette.colors.length() {
    if palette.colors[i].key == key {
      return Some(palette.colors[i].color)
    }
  }
  None
}

///|
fn compiler_sprite_color(
  c : Compiler,
  palette_name : String,
  key : String,
) -> Int32? {
  if palette_name != "" {
    match compiler_find_palette(c, palette_name) {
      Some(palette) =>
        match compiler_palette_color(palette, key) {
          Some(color) => return Some(color)
          None => ()
        }
      None => ()
    }
  }
  // Preserve the documented global fallback, including palette-less sprites.
  dsl_color_lookup(c.colors, key)
}
