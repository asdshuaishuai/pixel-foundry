///|
fn compiler_build_sprites(c : Compiler) -> Unit {
  let mut si = 0
  while si < c.doc.sprites.length() {
    let sd = c.doc.sprites[si]
    si += 1
    compiler_generation_begin(c)
    let alloc_start = c.alloc_bytes
    if sd.rows.length() == 0 {
      compiler_fail(c, sd.line, sd.col, "sprite '" + sd.name + "' has no rows")
      continue
    }
    let w = sd.rows[0].to_array().length()
    if w <= 0 {
      compiler_fail(c, sd.line, sd.col, "sprite '" + sd.name + "' row is empty")
      continue
    }
    let mut valid = true
    for y in 0..<sd.rows.length() {
      if sd.rows[y].to_array().length() != w {
        compiler_fail(
          c,
          sd.line,
          sd.col,
          "sprite '" + sd.name + "' row " + y.to_string() + " has wrong width",
        )
        valid = false
        break
      }
    }
    if !valid {
      continue
    }
    let alloc = compiler_pixel_bytes(w, sd.rows.length()) * 2L
    if !compiler_charge_alloc(
        c,
        alloc,
        sd.line,
        sd.col,
        "sprite '" + sd.name + "'",
      ) {
      continue
    }
    let surf = Surface::new(w, sd.rows.length())
    for y in 0..<sd.rows.length() {
      let chars = sd.rows[y].to_array()
      for x in 0..<w {
        let ch = chars[x]
        let code = ch.to_int()
        if code != 46 && code != 32 {
          let key = dsl_char_key(ch)
          match compiler_sprite_color(c, sd.palette, key) {
            Some(col) => surf.set_pixel(x, y, col)
            None => {
              compiler_fail(
                c,
                sd.line,
                sd.col,
                "sprite '" +
                sd.name +
                "' uses undefined colour key '" +
                key +
                "'",
              )
              valid = false
              break
            }
          }
        }
      }
      if !valid {
        break
      }
    }
    if !valid {
      continue
    }
    c.sprites.push({
      name: sd.name,
      origin: compiler_source_origin(c),
      sprite: Sprite2D::from_surface(surf),
      alloc_bytes: c.alloc_bytes - alloc_start,
      alloc_peak_bytes: c.generation_bytes,
    })
  }
}

///|
fn compiler_find_sprite(c : Compiler, name : String) -> Sprite2D? {
  for i in 0..<c.sprites.length() {
    if c.sprites[i].name == name {
      return Some(c.sprites[i].sprite)
    }
  }
  None
}

///|
fn compiler_declares_sprite(c : Compiler, name : String) -> Bool {
  for sprite in c.doc.sprites {
    if sprite.name == name {
      return true
    }
  }
  match compiler_find_sprite(c, name) {
    Some(_) => true
    None => false
  }
}

///|
fn compiler_try_get_sprite(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> Sprite2D? {
  match compiler_find_sprite(c, name) {
    Some(sprite) => Some(sprite)
    None => {
      if !compiler_declares_sprite(c, name) {
        compiler_fail(c, line, col, "unknown sprite '" + name + "'")
      }
      None
    }
  }
}

///|
fn compiler_get_sprite(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> Sprite2D {
  match compiler_try_get_sprite(c, name, line, col) {
    Some(sprite) => sprite
    None => Sprite2D::new(1, 1)
  }
}
