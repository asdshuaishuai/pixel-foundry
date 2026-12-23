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
  copy_surface(g_scene_bg, g_scene)
  let mut i = 0
  while i < 16 {
    let it = i.to_double()
    let fx = 20.0 + (it * 73.0 + @math.sin(t * 0.7 + it) * 14.0) % 280.0
    let fy = 128.0 + @math.sin(t * 1.3 + it * 1.7) * 9.0
    let aa = 70.0 + 120.0 * (0.5 + 0.5 * @math.sin(t * 3.2 + it * 2.1))
    g_scene.set_pixel(fx.to_int(), fy.to_int(), with_alpha(c_lime, aa.to_int()))
    i += 1
  }
  let moth_durs = g_anims[2].durations
  let mut b = 0
  while b < 3 {
    let bt = b.to_double()
    let fi = frame_at(t + bt * 0.5, moth_durs, LOOP_LOOP)
    let x = (bt * 90.0 + t * 15.0) % 360.0 - 20.0
    let y = 24.0 + bt * 13.0 + @math.sin(t * 1.6 + bt * 1.9) * 6.0
    draw_sprite(
      g_scene,
      g_anims[2].frames[fi],
      x.to_int(),
      y.to_int(),
      2,
      false,
      false,
    )
    b += 1
  }
  draw_ellipse(g_scene, 56, 155, 23, 5, with_alpha(c_ink, 90), true)
  draw_ellipse(g_scene, 252, 155, 21, 5, with_alpha(c_ink, 90), true)
  draw_ellipse(g_scene, 160, 159, 25, 5, with_alpha(c_ink, 80), true)
  stack_lit_outlined(
    g_scene,
    g_scene_scratch,
    g_tree,
    56.0,
    154.0,
    t * 0.55,
    0.72,
    1.0,
    2,
    1.0,
    t * 1.6,
    g_scene_light,
  )
  stack_lit_outlined(
    g_scene,
    g_scene_scratch,
    g_mushroom,
    250.0,
    154.0,
    1.0 - t * 0.4,
    0.72,
    1.0,
    2,
    0.25,
    t * 1.2 + 1.0,
    g_scene_light,
  )
  let bob = @math.sin(t * 1.2) * 4.0
  stack_tilt_outlined(
    g_scene,
    g_scene_scratch,
    g_gem,
    160.0,
    118.0 - bob,
    t * 0.9,
    0.78,
    1.0,
    2,
    0.0,
    0.0,
    @math.sin(t * 0.7) * 0.16,
    @math.cos(t * 0.5) * 0.14,
  )
  let coin_durs = g_anims[1].durations
  let mut c = 0
  while c < 3 {
    let ct = c.to_double()
    let ci = frame_at(t + ct * 0.27, coin_durs, LOOP_LOOP)
    let cx = 84.0 + ct * 22.0
    let cy = 94.0 - (c % 2).to_double() * 10.0 + @math.sin(t * 2.1 + ct) * 3.0
    draw_circle(
      g_scene,
      cx.to_int(),
      cy.to_int(),
      12,
      with_alpha(c_yellow, 28),
      true,
    )
    draw_sprite(
      g_scene,
      g_anims[1].frames[ci],
      cx.to_int() - 12,
      cy.to_int() - 12,
      2,
      false,
      false,
    )
    c += 1
  }
  let slime = g_slime_clip.frame_at(t)
  let sin_hop = @math.sin(t * 2.25)
  let hop = if sin_hop >= 0.0 { sin_hop * 6.0 } else { -sin_hop * 6.0 }
  let sx = 114.0 + @math.sin(t * 0.6) * 7.0
  draw_ellipse(g_scene, sx.to_int(), 157, 15, 4, with_alpha(c_ink, 100), true)
  stack_tilt_outlined(
    g_scene,
    g_scene_scratch,
    slime,
    sx,
    151.0 - hop,
    0.15 + @math.sin(t * 0.6) * 0.55,
    0.72,
    1.0,
    2,
    0.35,
    t * 1.8,
    sin_hop * 0.20,
    @math.sin(t * 1.1) * 0.16,
  )
}

///|
