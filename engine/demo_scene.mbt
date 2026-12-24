///|
fn build_scene_bg() -> Surface {
  let s = Surface::new(320, 180)
  let horizon = 132
  let stops_t : FixedArray[Double] = FixedArray::from_array([
    0.0, 0.28, 0.55, 0.74, 0.88, 1.0,
  ])
  let stops_c : FixedArray[Int32] = FixedArray::from_array([
    c_ink, c_plum, c_red, c_orange, c_yellow, c_yellow,
  ])
  let mut y = 0
  while y < horizon {
    let t = (y.to_double() + 3.0) / horizon.to_double()
    let mut i = 1
    while i < stops_t.length() - 1 && t > stops_t[i] {
      i += 1
    }
    let t0 = stops_t[i - 1]
    let t1 = stops_t[i]
    let col = mix(stops_c[i - 1], stops_c[i], clamp01((t - t0) / (t1 - t0)))
    s.fill_rect(0, y, 320, 6, col)
    y += 6
  }
  let mut i = 0
  while i < 90 {
    let x = (i * 37 + 11) % 320
    let yy = (i * 19 + 5) % 70
    let pick = hash01(i * 11 + 3)
    let col = if pick < 0.12 {
      c_white
    } else if pick < 0.35 {
      c_ice
    } else if pick < 0.7 {
      c_steel
    } else {
      c_slate
    }
    s.set_pixel(x, yy, col)
    if pick < 0.1 {
      s.set_pixel(x + 1, yy, c_steel)
      s.set_pixel(x - 1, yy, c_steel)
      s.set_pixel(x, yy + 1, c_steel)
      s.set_pixel(x, yy - 1, c_steel)
    }
    i += 1
  }
  draw_circle(s, 252, 114, 34, with_alpha(c_orange, 34), true)
  draw_circle(s, 252, 114, 25, with_alpha(c_yellow, 64), true)
  draw_circle(s, 252, 114, 18, c_yellow, true)
  draw_circle(s, 252, 114, 13, mix(c_yellow, c_white, 0.6), true)
  let hills1 : FixedArray[Int32] = FixedArray::from_array([
    0, 126, 30, 114, 64, 122, 96, 109, 132, 124, 170, 113, 206, 124, 236, 116, 270,
    124, 300, 114, 320, 121, 320, 150, 0, 150,
  ])
  draw_polygon(s, hills1, mix(c_plum, c_ink, 0.4), true)
  let hills2 : FixedArray[Int32] = FixedArray::from_array([
    0, 134, 34, 124, 76, 132, 118, 121, 158, 133, 204, 124, 246, 134, 286, 125, 320,
    132, 320, 154, 0, 154,
  ])
  draw_polygon(s, hills2, mix(c_teal, c_ink, 0.45), true)
  let ground_y = 140
  let ground = mix(c_green, c_ink, 0.72)
  s.fill_rect(0, ground_y, 320, 40, ground)
  let grass = mix(c_green, c_teal, 0.35)
  dither_rect(s, 0, ground_y, 320, 4, grass, 0.5)
  s.fill_rect(0, ground_y + 4, 320, 1, mix(c_teal, c_ink, 0.55))
  let mut k = 0
  while k < 48 {
    let gx = (k * 67 + 23) % 320
    let gy = ground_y + 6 + k * 29 % 28
    let hgt = 1 + k % 2
    let col = if k % 2 == 0 { grass } else { mix(c_lime, c_green, 0.5) }
    draw_line(s, gx, gy, gx, gy - hgt, col)
    k += 1
  }
  let mut fl = 0
  while fl < 14 {
    let fx = (fl * 53 + 17) % 300 + 8
    let fy = 146 + fl * 37 % 26
    s.set_pixel(fx, fy, if fl % 3 == 0 { c_yellow } else { c_white })
    s.set_pixel(fx, fy + 1, c_green)
    fl += 1
  }
  s
}

///|
fn render_scene(t : Double) -> Unit {
  labs_draw_scene(g_scene, LabParams::default(), t, g_lab_render_context)
}

///|
