///|
/// 08 Blackhole sky asset. The reusable procedural draw lives in
/// showcase_render_blackhole.mbt and accepts an explicit output Surface.
fn build_blackhole_sky() -> Surface {
  let s = Surface::new(320, 180)
  fill_vgrad(s, 0, 0, 320, 180, rgb(5, 6, 14), mix(c_ink, c_plum, 0.45))
  draw_pixel_glow(s, 70, 48, 84.0, 54.0, c_plum, 58)
  draw_pixel_glow(s, 256, 128, 92.0, 58.0, c_teal, 40)
  draw_pixel_glow(s, 160, 88, 64.0, 48.0, c_navy, 70)
  // compact star cluster near the optical centre: each star becomes a lensed
  // arc segment around the Einstein ring instead of a solid neon halo
  for i in 0..<18 {
    let a = showcase_hash(i, 21, 4) * 6.283185307179586
    let rr = 3.0 + showcase_hash(i, 23, 5) * 22.0
    let sx = round_int(160.0 + @math.cos(a) * rr)
    let sy = round_int(88.0 + @math.sin(a) * rr * 0.55)
    let col = if i % 3 == 0 {
      c_white
    } else if i % 3 == 1 {
      c_ice
    } else {
      c_yellow
    }
    s.set_pixel(sx, sy, col)
    if showcase_hash(i, 25, 7) > 0.64 {
      s.set_pixel(sx + 1, sy, with_alpha(col, 160))
    }
  }
  // a faint dusty lane through the centre
  draw_ellipse(s, 160, 88, 22, 3, with_alpha(c_plum, 60), true)
  // galaxy specks and a rich star field
  let mut i = 0
  while i < 230 {
    let x = (i * 67 + 23) % 320
    let y = (i * 43 + 11) % 180
    let hsh = showcase_hash(i, 17, 5)
    if hsh > 0.3 {
      let col = if hsh > 0.9 {
        c_white
      } else if hsh > 0.72 {
        c_ice
      } else if hsh > 0.55 {
        c_yellow
      } else if hsh > 0.4 {
        c_steel
      } else {
        c_slate
      }
      s.set_pixel(
        x,
        y,
        with_alpha(col, round_int(110.0 + 140.0 * showcase_hash(i, 3, 8))),
      )
      if hsh > 0.92 {
        s.set_pixel(x + 1, y, with_alpha(col, 120))
        s.set_pixel(x, y + 1, with_alpha(col, 90))
      }
    }
    i += 1
  }
  s
}

///|
let g_blackhole_sky : Surface = build_blackhole_sky()

///|
let g_blackhole_surface : Surface = Surface::new(320, 180)

///|
fn render_showcase_blackhole(t : Double) -> Unit {
  showcase_draw_blackhole(g_blackhole_surface, ShowcaseParams::default(), t)
}
