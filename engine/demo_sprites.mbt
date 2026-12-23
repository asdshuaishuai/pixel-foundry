///|
/// Procedural 2D sprites for the "sprite tokens" strip and scene props.
fn make_slime(rx : Int32, ry : Int32, blink : Bool) -> Sprite2D {
  let s = Surface::new(16, 12)
  let cy = 6
  draw_ellipse(s, 8, cy, rx + 1, ry + 1, c_ink, true)
  draw_ellipse(s, 8, cy, rx, ry, c_cyan, true)
  draw_ellipse(
    s,
    6,
    cy - 1,
    if rx > 3 {
      rx - 2
    } else {
      1
    },
    if ry > 2 {
      ry - 1
    } else {
      1
    },
    c_ice,
    true,
  )
  draw_ellipse(
    s,
    10,
    cy + 1,
    if rx > 3 {
      rx - 2
    } else {
      1
    },
    if ry > 2 {
      ry - 1
    } else {
      1
    },
    with_alpha(c_blue, 130),
    true,
  )
  let ey = if ry >= 4 { 5 } else { 4 }
  if blink {
    s.fill_rect(5, ey + 1, 2, 1, c_ink)
    s.fill_rect(9, ey + 1, 2, 1, c_ink)
  } else {
    s.fill_rect(5, ey, 2, 2, c_ink)
    s.fill_rect(9, ey, 2, 2, c_ink)
    s.set_pixel(5, ey, c_white)
    s.set_pixel(9, ey, c_white)
  }
  s.set_pixel(4, cy + 1, with_alpha(c_red, 160))
  s.set_pixel(11, cy + 1, with_alpha(c_red, 160))
  Sprite2D::from_surface(s)
}

///|
fn make_coin(rx : Int32) -> Sprite2D {
  let s = Surface::new(12, 12)
  let cx = 6
  let cy = 6
  let ry = 4
  draw_ellipse(s, cx, cy, rx + 1, ry + 1, c_ink, true)
  draw_ellipse(s, cx, cy, rx, ry, c_yellow, true)
  if rx >= 2 {
    draw_ellipse(s, cx + 1, cy, rx - 1, ry - 2, c_orange, true)
    s.fill_rect(cx - 2, cy - 3, 1, 3, c_white)
    s.set_pixel(cx - 1, cy + 2, with_alpha(c_orange, 180))
  }
  Sprite2D::from_surface(s)
}

///|
fn make_moth(up : Bool) -> Sprite2D {
  let s = Surface::new(16, 12)
  if up {
    draw_ellipse(s, 4, 4, 3, 3, c_ink, true)
    draw_ellipse(s, 12, 4, 3, 3, c_ink, true)
    draw_ellipse(s, 4, 4, 2, 2, c_orange, true)
    draw_ellipse(s, 12, 4, 2, 2, c_orange, true)
    draw_ellipse(s, 3, 3, 1, 1, c_yellow, true)
    draw_ellipse(s, 13, 3, 1, 1, c_yellow, true)
    s.set_pixel(4, 5, c_ink)
    s.set_pixel(12, 5, c_ink)
  } else {
    draw_ellipse(s, 4, 8, 3, 2, c_ink, true)
    draw_ellipse(s, 12, 8, 3, 2, c_ink, true)
    draw_ellipse(s, 4, 8, 2, 1, c_orange, true)
    draw_ellipse(s, 12, 8, 2, 1, c_orange, true)
    s.set_pixel(4, 8, c_yellow)
    s.set_pixel(12, 8, c_yellow)
  }
  draw_ellipse(s, 8, 5, 1, 4, c_ink, true)
  s.set_pixel(8, 2, c_ice)
  s.set_pixel(7, 1, c_ink)
  s.set_pixel(9, 1, c_ink)
  Sprite2D::from_surface(s)
}

///|
priv struct SpriteFrames {
  frames : FixedArray[Sprite2D]
  durations : FixedArray[Double]
}

///|
fn build_token_anims() -> FixedArray[SpriteFrames] {
  let sd = FixedArray::make(4, 0.12)
  sd[0] = 0.24
  sd[1] = 0.10
  sd[2] = 0.14
  sd[3] = 0.10
  let slime = SpriteFrames::{
    frames: FixedArray::from_array([
      make_slime(5, 4, false),
      make_slime(6, 3, false),
      make_slime(5, 4, true),
      make_slime(6, 3, false),
    ]),
    durations: sd,
  }
  let cd = FixedArray::make(4, 0.08)
  cd[0] = 0.14
  cd[1] = 0.07
  cd[2] = 0.06
  cd[3] = 0.08
  let coin = SpriteFrames::{
    frames: FixedArray::from_array([
      make_coin(4),
      make_coin(3),
      make_coin(1),
      make_coin(3),
    ]),
    durations: cd,
  }
  let md = FixedArray::make(2, 0.11)
  md[0] = 0.10
  md[1] = 0.12
  let moth = SpriteFrames::{
    frames: FixedArray::from_array([make_moth(true), make_moth(false)]),
    durations: md,
  }
  FixedArray::from_array([slime, coin, moth])
}

///|
/// 16x16 orb sprite drawn with a small flat palette, then recoloured by
/// `PaletteMap` into four themes: AQUA (base), EMBER, MOSS, ROSE.
fn build_palette_orbs() -> FixedArray[Sprite2D] {
  let base = Surface::new(16, 16)
  draw_circle(base, 8, 8, 6, c_ink, true)
  draw_circle(base, 8, 8, 5, c_blue, true)
  draw_circle(base, 7, 7, 4, c_cyan, true)
  draw_circle(base, 6, 5, 2, c_ice, true)
  base.fill_rect(5, 8, 2, 2, c_ink)
  base.fill_rect(9, 8, 2, 2, c_ink)
  base.set_pixel(5, 8, c_white)
  base.set_pixel(9, 8, c_white)
  let out = FixedArray::make(4, Sprite2D::new(16, 16))
  out[0] = Sprite2D::from_surface(base)
  let from_ = FixedArray::from_array([c_blue, c_cyan, c_ice])
  let maps = FixedArray::from_array([
    PaletteMap::new(from_, FixedArray::from_array([c_red, c_orange, c_yellow])),
    PaletteMap::new(from_, FixedArray::from_array([c_teal, c_green, c_lime])),
    PaletteMap::new(from_, FixedArray::from_array([c_plum, c_red, c_yellow])),
  ])
  for i in 0..<3 {
    let s = Surface::new(16, 16)
    for j in 0..<base.pixels.length() {
      s.pixels[j] = base.pixels[j]
    }
    maps[i].apply_surface(s)
    out[i + 1] = Sprite2D::from_surface(s)
  }
  out
}

///|
/// Three tiling pattern-brush tiles:
/// 0) 8x8 cyan/blue checker, 1) 12x8 red brick with mortar, 2) 8x8 transparent
/// tile with yellow/orange diagonal stripes for patterned line ink.
fn build_pattern_brushes() -> FixedArray[PatternBrush] {
  let checker = Surface::new(8, 8)
  for y in 0..<8 {
    for x in 0..<8 {
      let c = if (x / 4 + y / 4) % 2 == 0 {
        c_cyan
      } else {
        mix(c_blue, c_cyan, 0.18)
      }
      checker.set_pixel(x, y, c)
    }
  }
  let brick = Surface::new(12, 8)
  for y in 0..<8 {
    for x in 0..<12 {
      let row = y / 4
      let off = if row % 2 == 0 { 0 } else { 3 }
      let bx = (x + off) % 6
      let c = if y % 4 == 3 || bx == 0 {
        mix(c_ink, c_slate, 0.25)
      } else if y % 4 == 0 {
        mix(c_red, c_orange, 0.35)
      } else if y % 4 == 1 {
        mix(c_red, c_orange, 0.20)
      } else {
        mix(c_red, c_plum, 0.25)
      }
      brick.set_pixel(x, y, c)
    }
  }
  let ray = Surface::new(8, 8)
  for y in 0..<8 {
    for x in 0..<8 {
      let d = (x + y) % 4
      if d == 0 {
        ray.set_pixel(x, y, c_yellow)
      } else if d == 1 {
        ray.set_pixel(x, y, mix(c_orange, c_yellow, 0.5))
      }
    }
  }
  FixedArray::from_array([
    PatternBrush::from_surface(checker),
    PatternBrush::from_surface(brick),
    PatternBrush::from_surface(ray),
  ])
}
