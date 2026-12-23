///|
fn build_city_bg() -> Surface {
  let s = Surface::new(320, 180)
  // twilight sky gradient
  let sy = FixedArray::from_array([0.0, 0.24, 0.42, 0.55, 0.64, 0.7, 0.74])
  let sc = FixedArray::from_array([
    c_ink,
    mix(c_ink, c_navy, 0.55),
    c_plum,
    mix(c_plum, c_red, 0.55),
    c_red,
    c_orange,
    c_yellow,
  ])
  fill_multistop_vgrad(s, 0, 0, 320, 118, sy, sc)
  // sea
  for y in 118..<180 {
    let t = (y - 118).to_double() / 61.0
    let col = mix(
      mix(c_plum, c_red, 0.18),
      mix(c_navy, c_ink, 0.5),
      0.25 + t * 0.7,
    )
    s.fill_rect(0, y, 320, 1, col)
  }
  // crescent moon
  draw_circle(s, 270, 30, 8, c_yellow, true)
  draw_circle(s, 266, 27, 8, mix(c_ink, c_navy, 0.35), true)
  draw_circle(s, 271, 31, 1, c_white, true)
  // wispy high clouds
  let clouds = FixedArray::from_array([
    36, 52, 22, 2, 92, 44, 28, 2, 184, 58, 30, 2, 262, 49, 22, 2,
  ])
  for i in 0..<4 {
    let base = i * 4
    draw_ellipse(
      s,
      clouds[base],
      clouds[base + 1],
      clouds[base + 2],
      clouds[base + 3],
      with_alpha(mix(c_plum, c_orange, 0.35), 80),
      true,
    )
  }
  // far mountain silhouettes
  let far = FixedArray::from_array([
    0, 114, 0, 98, 22, 88, 44, 98, 66, 86, 90, 99, 118, 89, 148, 101, 178, 92, 210,
    100, 240, 88, 272, 99, 300, 92, 320, 101, 320, 120, 0, 120,
  ])
  draw_polygon(s, far, mix(c_plum, c_navy, 0.55), true)
  let far2 = FixedArray::from_array([
    120, 118, 150, 104, 184, 110, 220, 103, 252, 112, 286, 104, 320, 112, 320, 122,
    120, 122,
  ])
  draw_polygon(s, far2, mix(c_plum, c_ink, 0.45), true)
  // terraced hillside landmass
  let land = FixedArray::from_array([
    0, 114, 0, 88, 16, 86, 28, 78, 48, 76, 64, 68, 88, 62, 108, 66, 128, 78, 142,
    94, 154, 114, 138, 128, 104, 140, 58, 150, 0, 156,
  ])
  draw_polygon(s, land, mix(c_ink, c_plum, 0.35), true)
  // terraces: grass lip + retaining stone walls
  let terraces = FixedArray::from_array([
    4, 108, 138, 112, c_teal, c_dark, 22, 96, 128, 100, c_teal, c_dark, 40, 84, 116,
    89, c_teal, c_slate, 58, 73, 107, 78, c_teal, c_slate, 72, 65, 102, 70, c_green,
    c_slate,
  ])
  for i in 0..<5 {
    let b = i * 6
    let x0 = terraces[b]
    let y0 = terraces[b + 1]
    let x1 = terraces[b + 2]
    let y1 = terraces[b + 3]
    let gcol = terraces[b + 4]
    let wcol = terraces[b + 5]
    // stone wall body
    s.fill_rect(x0, y0, x1 - x0, y1 - y0, mix(wcol, c_ink, 0.35))
    for yy in y0..<y1 {
      for xx in x0..<x1 {
        if (xx + i * 3) % 7 == 0 || (yy == y0 + 2 && (xx + i) % 2 == 0) {
          s.set_pixel(xx, yy, mix(wcol, c_steel, 0.25))
        } else if showcase_hash(xx, yy, i) > 0.82 {
          s.set_pixel(xx, yy, mix(wcol, c_ink, 0.6))
        }
      }
    }
    // grassy lip
    s.fill_rect(x0, y0 - 2, x1 - x0, 2, mix(gcol, c_green, 0.35))
    for xx in x0..<x1 {
      if (xx + i * 2) % 5 == 0 {
        s.set_pixel(xx, y0 - 3, mix(c_lime, gcol, 0.35))
      }
    }
    // lit path / steps down the terrace edges
    let step_x = x0 + (x1 - x0) / 2
    s.set_pixel(step_x, y0 - 1, c_slate)
    s.set_pixel(step_x + 1, y0 + 1, mix(c_slate, c_ink, 0.25))
  }
  // little pixel pines on the hill shoulders
  let pines = FixedArray::from_array([
    14, 104, 32, 92, 48, 90, 126, 92, 122, 80, 54, 82, 46, 70,
  ])
  for i in 0..<7 {
    let px = pines[i * 2]
    let py = pines[i * 2 + 1]
    s.fill_rect(px, py - 8, 2, 8, mix(c_plum, c_ink, 0.45))
    draw_polygon(
      s,
      FixedArray::from_array([px - 3, py - 5, px + 4, py - 5, px + 1, py - 13]),
      mix(c_teal, c_green, 0.4),
      true,
    )
  }
  // right harbour breakwater + wooden pier
  let shore = FixedArray::from_array([
    252, 124, 264, 118, 286, 120, 306, 124, 320, 122, 320, 134, 304, 136, 282, 132,
    260, 130,
  ])
  draw_polygon(s, shore, mix(c_dark, c_ink, 0.35), true)
  draw_line(s, 256, 124, 314, 128, mix(c_plum, c_orange, 0.25))
  let mut p = 0
  while p < 8 {
    let px = 258 + p * 7
    s.fill_rect(px, 124, 2, 6, mix(c_plum, c_ink, 0.4))
    p += 1
  }
  // shoreline water highlights + base sparkle
  for i in 0..<46 {
    let x = (i * 37 + 5) % 320
    let y = 122 + i * 17 % 54
    let hsh = showcase_hash(i, 4, 2)
    if x > 142 || y > 136 {
      let col = if hsh > 0.65 {
        mix(c_orange, c_yellow, 0.3)
      } else if hsh > 0.38 {
        mix(c_navy, c_cyan, 0.35)
      } else {
        mix(c_navy, c_ink, 0.25)
      }
      s.set_pixel(x, y, with_alpha(col, 110))
    }
  }
  s
}

///|
let g_city_bg : Surface = build_city_bg()

///|
let g_city_surface : Surface = Surface::new(320, 180)

///|
