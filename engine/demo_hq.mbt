///|
/// Pixel HQ demo: a 38x22 night-citadel pixel-art scene shown nearest-4x and
/// HQ4x side by side. Curves, diagonals and crescent edges get subpixel corner
/// cuts while one-pixel lines, text-sized details and flat faces stay crisp.
let g_hq_source : Surface = build_hq_source()

///|
let g_hq_bg : Surface = build_hq_bg()

///|
let g_hq_nearest_sprite : Sprite2D = Sprite2D::from_surface(g_hq_source)

///|
fn build_hq_scaled_sprite() -> Sprite2D {
  match hq_scale(g_hq_source, 4) {
    Some(out) => Sprite2D::from_surface(out)
    None => Sprite2D::new(1, 1)
  }
}

///|
let g_hq_scaled_sprite : Sprite2D = build_hq_scaled_sprite()

///|
let g_hq_demo : Surface = Surface::new(320, 132)

///|
fn build_hq_source() -> Surface {
  let s = Surface::new(38, 22)
  let sky1 = mix(c_ink, c_navy, 0.55)
  let sky2 = mix(c_ink, c_plum, 0.35)
  let sky3 = mix(c_plum, c_red, 0.25)
  let dusk = mix(c_orange, c_yellow, 0.25)
  s.fill_rect(0, 0, 38, 4, c_ink)
  s.fill_rect(0, 4, 38, 4, sky1)
  s.fill_rect(0, 8, 38, 4, sky2)
  s.fill_rect(0, 12, 38, 3, sky3)
  s.fill_rect(0, 15, 38, 1, dusk)
  // Stars: single-pixel accents that HQ must preserve as single pixels.
  let stars = FixedArray::from_array([
    2, 1, 6, 2, 9, 4, 13, 1, 17, 3, 21, 2, 24, 3, 33, 1, 36, 5, 4, 6, 11, 7, 19,
    9, 26, 6, 34, 9, 15, 5, 7, 9,
  ])
  let mut si = 0
  while si < stars.length() {
    let x = stars[si]
    let y = stars[si + 1]
    s.set_pixel(x, y, if si % 3 == 0 { c_white } else { c_steel })
    si += 2
  }
  // Crescent moon with a cut-out sky disk.
  draw_circle(s, 30, 4, 3, c_yellow, true)
  draw_circle(s, 32, 3, 2, sky1, true)
  s.set_pixel(29, 3, c_white)
  // Diagonal mountain silhouettes with snow caps.
  for x in 0..<15 {
    let dx = hq_demo_abs(x - 7)
    if dx < 7 {
      let h = 6 - dx * 6 / 7
      let top = 16 - h
      for y in top..<16 {
        let col = if y == top && dx < 3 {
          c_white
        } else if dx < 3 {
          mix(c_slate, c_ink, 0.35)
        } else {
          mix(c_slate, c_ink, 0.62)
        }
        s.set_pixel(x, y, col)
      }
    }
  }
  for x in 11..<22 {
    let dx = hq_demo_abs(x - 16)
    if dx < 5 {
      let h = 4 - dx * 4 / 5
      let top = 16 - h
      for y in top..<16 {
        let col = if y == top && dx < 2 {
          c_steel
        } else {
          mix(c_navy, c_plum, 0.55)
        }
        s.set_pixel(x, y, col)
      }
    }
  }
  // Water plane with a moon column and horizontal wave flecks.
  s.fill_rect(0, 16, 38, 6, mix(c_navy, c_ink, 0.3))
  s.fill_rect(0, 20, 38, 2, mix(c_navy, c_ink, 0.55))
  let reflections = FixedArray::from_array([
    29, 17, 32, 17, 28, 18, 30, 18, 32, 19, 29, 20, 31, 20, 30, 21,
  ])
  let mut ri = 0
  while ri < reflections.length() {
    let x = reflections[ri]
    let y = reflections[ri + 1]
    s.set_pixel(x, y, if y % 2 == 0 { c_yellow } else { c_steel })
    ri += 2
  }
  for x in 0..<38 {
    if (x * 7 + 3) % 11 == 0 {
      s.set_pixel(x, 18, mix(c_teal, c_navy, 0.25))
    }
    if (x * 5 + 1) % 13 == 0 {
      s.set_pixel(x, 20, mix(c_cyan, c_navy, 0.35))
    }
  }
  // Citadel: keep, cone roof, turret, lit windows and doorway.
  s.fill_rect(22, 8, 6, 8, c_dark)
  s.fill_rect(22, 8, 1, 8, c_slate)
  for i in 0..<4 {
    s.fill_rect(24 - i, 4 + i, 1 + 2 * i, 1, mix(c_red, c_orange, 0.3))
  }
  s.set_pixel(24, 4, c_yellow)
  s.set_pixel(23, 10, c_yellow)
  s.set_pixel(26, 11, c_orange)
  s.fill_rect(24, 13, 2, 3, c_ink)
  s.fill_rect(28, 9, 3, 7, c_slate)
  for i in 0..<3 {
    s.fill_rect(29 - i, 6 + i, 1 + 2 * i, 1, c_orange)
  }
  s.set_pixel(29, 11, c_yellow)
  // Foreground cliff and pine tree on the left.
  for x in 0..<14 {
    let top = 17 - x / 2
    s.fill_rect(x, top, 1, 22 - top, mix(c_ink, c_dark, 0.45))
    s.set_pixel(x, top, mix(c_teal, c_green, 0.35))
  }
  s.fill_rect(4, 12, 1, 5, c_plum)
  let canopy_w = FixedArray::from_array([1, 3, 3, 5, 5, 7])
  for row in 0..<6 {
    let w = canopy_w[row]
    let x0 = 4 - w / 2
    for x in x0..<(x0 + w) {
      s.set_pixel(
        x,
        6 + row,
        if row % 2 == 0 {
          mix(c_teal, c_green, 0.35)
        } else {
          c_green
        },
      )
    }
  }
  // A small sailboat with diagonal hull and sail edges.
  s.fill_rect(15, 18, 5, 1, c_orange)
  s.fill_rect(16, 19, 3, 1, c_red)
  s.fill_rect(17, 13, 1, 5, c_ink)
  for i in 0..<4 {
    s.fill_rect(18, 13 + i, i + 1, 1, if i < 2 { c_white } else { c_steel })
  }
  s.set_pixel(18, 17, c_yellow)
  s
}

///|
fn hq_demo_abs(value : Int32) -> Int32 {
  if value < 0 {
    -value
  } else {
    value
  }
}

///|
fn build_hq_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 11, 20))
  ignore(draw_text(s, 8, 5, "PIXEL ART HQ / YUV EDGE SCALE", c_steel, 1))
  ignore(draw_text(s, 8, 17, "NEAREST 4X", c_slate, 1))
  ignore(draw_text(s, 164, 17, "HQ 4X", c_yellow, 1))
  stroke_rect(s, 7, 26, 154, 94, rgb(35, 48, 72), 1)
  stroke_rect(s, 163, 26, 154, 94, c_steel, 1)
  ignore(
    draw_text(s, 8, 122, "38X22 SOURCE / SUBPIXEL CORNER CUTS", c_slate, 1),
  )
  s
}

///|
fn render_hq_demo(_t : Double) -> Unit {
  copy_surface(g_hq_bg, g_hq_demo)
  draw_sprite(g_hq_demo, g_hq_nearest_sprite, 8, 29, 4, false, false)
  draw_sprite(g_hq_demo, g_hq_scaled_sprite, 164, 29, 1, false, false)
}
