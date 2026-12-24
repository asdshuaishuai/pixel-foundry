///|
/// 06 Solar: eight planets, Earth moon, Saturn rings and asteroid belt.
pub fn showcase_draw_solar(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_solar_bg, surface)
  let mut s = 0
  while s < 120 {
    let x = (s * 67 + 19) % 320
    let y = (s * 43 + 11) % 172
    let hsh = showcase_hash(s, 11, 3)
    let tw = 0.4 + 0.6 * (0.5 + 0.5 * @math.sin(t * 1.8 + s.to_double() * 0.7))
    if hsh > 0.28 {
      let col = if hsh > 0.86 {
        c_white
      } else if hsh > 0.62 {
        c_ice
      } else if hsh > 0.42 {
        c_steel
      } else {
        c_slate
      }
      surface.set_pixel(x, y, with_alpha(col, round_int(70.0 + 170.0 * tw)))
    }
    s += 1
  }
  let yaw = 0.55 + t * 0.055
  let elev = 0.58 + @math.sin(t * 0.21) * 0.035
  context.solar_camera.set_orbit(yaw, elev)
  context.solar_camera.set_target(0.0, 0.0)
  let orbit_cols = FixedArray::from_array([
    c_steel, c_orange, c_cyan, c_red, c_yellow, c_yellow, c_ice, c_blue,
  ])
  for i in 0..<8 {
    draw_solar_orbit_dotted(
      surface,
      context.solar_camera,
      solar_radii[i],
      solar_tilts[i],
      orbit_cols[i],
    )
  }
  let mut a = 0
  while a < 84 {
    let r = 65.0 + showcase_hash(a, 3, 4) * 9.0
    let sp = 0.7 + showcase_hash(a, 5, 2) * 0.25
    let ang = showcase_hash(a, 7, 1) * 6.283185307179586 + t * sp
    let pt = solar_orbit_point(r, ang, 0.13)
    let q = context.solar_camera.project(pt.0, pt.1, pt.2)
    let xi = q.x.to_int()
    let yi = q.y.to_int()
    let col = if a % 5 == 0 {
      c_orange
    } else if a % 3 == 0 {
      c_steel
    } else {
      c_slate
    }
    let c = if a % 7 == 0 { with_alpha(c_yellow, 210) } else { col }
    surface.set_pixel(xi, yi, c)
    if a % 4 == 0 {
      surface.set_pixel(xi + 1, yi, c)
    }
    a += 1
  }
  let ts = t * 0.9
  let planet_pos_x = FixedArray::make(8, 0.0)
  let planet_pos_y = FixedArray::make(8, 0.0)
  let planet_pos_z = FixedArray::make(8, 0.0)
  for i in 0..<8 {
    let ang = solar_phases[i] + ts * solar_speeds[i]
    let pt = solar_orbit_point(solar_radii[i], ang, solar_tilts[i])
    planet_pos_x[i] = pt.0
    planet_pos_y[i] = pt.1
    planet_pos_z[i] = pt.2
    let model_idx = i + 1
    let count = g_solar_models[model_idx].count
    let lift = solar_center_lift(count, 0.8, 2)
    context.solar_stage.set_pos(model_idx, pt.0, pt.1, pt.2 - lift)
    context.solar_stage.set_yaw(
      model_idx,
      t * (0.5 + i.to_double() * 0.13) + i.to_double(),
    )
  }
  let sun_lift = solar_center_lift(g_solar_models[0].count, 0.8, 2)
  context.solar_stage.set_pos(0, 0.0, 0.0, -sun_lift)
  context.solar_stage.set_yaw(0, t * 0.35)
  let ept = solar_orbit_point(
    46.0,
    solar_phases[2] + ts * solar_speeds[2],
    solar_tilts[2],
  )
  let m_ang = t * 2.6
  let mx = ept.0 + @math.cos(m_ang) * 11.0
  let my = ept.1 + @math.sin(m_ang) * 11.0 * 0.65
  let mz = ept.2 + @math.sin(m_ang) * 3.0
  let moon_lift = solar_center_lift(g_solar_models[9].count, 0.8, 1)
  context.solar_stage.set_pos(9, mx, my, mz - moon_lift + 2.0)
  context.solar_stage.set_yaw(9, t * 1.2)
  let sunp = context.solar_camera.project(0.0, 0.0, 0.0)
  draw_pixel_glow(
    surface,
    round_int(sunp.x),
    round_int(sunp.y),
    62.0,
    54.0,
    c_orange,
    80,
  )
  draw_pixel_glow(
    surface,
    round_int(sunp.x),
    round_int(sunp.y),
    38.0,
    34.0,
    c_yellow,
    95,
  )
  draw_pixel_glow(
    surface,
    round_int(sunp.x),
    round_int(sunp.y),
    22.0,
    20.0,
    c_white,
    110,
  )
  let spx = planet_pos_x[5]
  let spy = planet_pos_y[5]
  let spz = planet_pos_z[5]
  let scp = context.solar_camera.project(spx, spy, spz)
  let sat_center_x = scp.x - 0.0
  let sat_center_y = scp.y
  let ring_rx = 22.0
  let ring_ry = 7.5
  draw_solar_arc(
    surface,
    sat_center_x,
    sat_center_y,
    ring_rx,
    ring_ry,
    false,
    with_alpha(c_yellow, 150),
    2,
  )
  render_stage(
    surface,
    context.solar_scratch,
    context.solar_stage,
    context.solar_camera,
    0.0,
    c_ink,
  )
  draw_solar_arc(
    surface,
    sat_center_x,
    sat_center_y,
    ring_rx,
    ring_ry,
    true,
    with_alpha(c_yellow, 205),
    2,
  )
  draw_solar_arc(
    surface,
    sat_center_x,
    sat_center_y,
    ring_rx - 4.0,
    ring_ry - 1.4,
    true,
    with_alpha(c_orange, 130),
    1,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(surface, 8, 168, "06 SOLAR SYSTEM", label, 1))
}

///|
/// 07 City: twilight harbour, boats, floating islands and lighthouse beam.
pub fn showcase_draw_city(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_city_bg, surface)
  let mut s = 0
  while s < 46 {
    let x = (s * 71 + 9) % 320
    let y = (s * 31 + 3) % 56
    let hsh = showcase_hash(s, 13, 2)
    if hsh > 0.25 {
      let tw = 0.5 + 0.5 * @math.sin(t * 1.9 + s.to_double() * 0.9)
      let col = if hsh > 0.82 { c_white } else { c_steel }
      surface.set_pixel(x, y, with_alpha(col, round_int(90.0 + 150.0 * tw)))
    }
    s += 1
  }
  let yaw = 0.0
  context.city_camera.set_orbit(yaw, 0.62)
  context.city_camera.set_target(0.0, 0.0)
  let mut w = 0
  while w < 54 {
    let x = (w * 47 + 13) % 320
    let y = 122 + w * 23 % 52
    let hsh = showcase_hash(w, 7, 6)
    if x > 142 || y > 136 {
      let col = if x > 265 && hsh < 0.6 {
        mix(c_yellow, c_white, 0.25)
      } else if hsh > 0.62 {
        mix(c_orange, c_red, 0.35)
      } else if hsh > 0.35 {
        mix(c_navy, c_cyan, 0.35)
      } else {
        mix(c_navy, c_plum, 0.35)
      }
      let len = 2 + (showcase_hash(w, 9, 4) * 5.0).to_int()
      let dx = round_int(@math.sin(t * 1.3 + w.to_double()) * 1.5)
      draw_line(surface, x + dx, y, x + dx + len, y, with_alpha(col, 140))
    }
    w += 1
  }
  let beam_origin = context.city_camera.project(
    286.0 - 160.0,
    (118.0 - 112.0) / 0.62,
    19.0,
  )
  let ox = round_int(beam_origin.x)
  let oy = round_int(beam_origin.y)
  let sweep = @math.sin(t * 0.65)
  let bx = round_int(beam_origin.x - 115.0 + sweep * 42.0)
  let by = round_int(beam_origin.y + 18.0 + @math.sin(t * 0.9) * 8.0)
  let beam = FixedArray::from_array([ox, oy, bx, by - 11, bx + 14, by + 3])
  draw_polygon(surface, beam, with_alpha(c_yellow, 26), true)
  let bob_a = @math.sin(t * 0.7) * 2.2
  let bob_b = @math.sin(t * 0.55 + 1.1) * 1.5
  let ix_a = 236.0 + @math.sin(t * 0.18) * 4.0
  let iy_a = 47.0 + @math.cos(t * 0.23) * 2.0
  city_set_screen_pos(context.city_stage, 14, ix_a, iy_a, 24.0 + bob_a)
  context.city_stage.set_yaw(14, @math.sin(t * 0.22) * 0.14)
  city_set_screen_pos(
    context.city_stage,
    15,
    40.0 + @math.sin(t * 0.15 + 0.8) * 3.0,
    35.0 + @math.cos(t * 0.19) * 1.5,
    30.0 + bob_b,
  )
  context.city_stage.set_yaw(15, t * 0.16)
  let bx_a = 222.0 + @math.sin(t * 0.26) * 56.0
  let by_a = 133.0 + @math.sin(t * 1.1) * 1.5
  city_set_screen_pos(context.city_stage, 12, bx_a, by_a, 0.0)
  context.city_stage.set_yaw(12, @math.sin(t * 0.26 + 1.57) * 0.12)
  let bx_b = 266.0 + @math.sin(t * 0.2 + 2.2) * 34.0
  let by_b = 147.0 + @math.sin(t * 1.3 + 0.7) * 1.2
  city_set_screen_pos(context.city_stage, 13, bx_b, by_b, 0.0)
  context.city_stage.set_yaw(13, @math.sin(t * 0.2 + 3.5) * 0.1)
  render_stage(
    surface,
    context.city_scratch,
    context.city_stage,
    context.city_camera,
    0.0,
    c_ink,
  )
  let wf = context.city_camera.project(
    ix_a - 160.0 + 16.0,
    (iy_a - 112.0 + (24.0 + bob_a)) / 0.62 - 4.0,
    24.0 + bob_a,
  )
  let wfx = round_int(wf.x)
  let wfy = round_int(wf.y)
  for k in 0..<3 {
    let x = wfx + k * 2
    let mut yy = wfy
    let mut seg = 0
    while yy < 112 {
      let raw = t * 24.0 + seg.to_double() * 3.0 + k.to_double() * 1.8
      let phase = raw - @math.floor(raw / 6.0) * 6.0
      if phase < 3.2 {
        surface.set_pixel(
          x,
          yy,
          with_alpha(if phase < 1.3 { c_ice } else { c_cyan }, 180),
        )
        surface.set_pixel(x + 1, yy, with_alpha(c_cyan, 105))
      }
      yy += 2
      seg += 1
    }
  }
  draw_pixel_glow(surface, ox, oy, 18.0, 18.0, c_yellow, 95)
  draw_pixel_glow(surface, ox, oy, 7.0, 7.0, c_white, 120)
  draw_pixel_glow(surface, 84, 86, 52.0, 24.0, c_orange, 34)
  draw_line(
    surface,
    round_int(bx_a) - 18,
    round_int(by_a) + 4,
    round_int(bx_a) - 7,
    round_int(by_a) + 4,
    with_alpha(c_white, 120),
  )
  draw_line(
    surface,
    round_int(bx_b) - 15,
    round_int(by_b) + 4,
    round_int(bx_b) - 5,
    round_int(by_b) + 4,
    with_alpha(c_ice, 100),
  )
  let smoke = FixedArray::from_array([60.0, 70.0, 105.0, 72.0, 88.0, 56.0])
  for i in 0..<3 {
    let base = i * 2
    for k in 0..<4 {
      let raw_age = t * 0.32 + k.to_double() * 0.25 + i.to_double() * 0.4
      let age = raw_age - @math.floor(raw_age)
      let sx = round_int(
        smoke[base] + @math.sin(age * 6.0 + k.to_double()) * 3.0 + age * 4.0,
      )
      let sy = round_int(smoke[base + 1] - age * 16.0)
      draw_circle(
        surface,
        sx,
        sy,
        1 + (age * 2.0).to_int(),
        with_alpha(c_steel, round_int(110.0 * (1.0 - age))),
        true,
      )
    }
  }
  let mut f = 0
  while f < 26 {
    let fx = (f * 53 + 11) % 300
    let fy = 66 + f * 29 % 56
    let pulse = 0.5 + 0.5 * @math.sin(t * 2.2 + f.to_double() * 1.4)
    let rise = @math.sin(t * 0.5 + f.to_double()) * 3.0
    let col = if f % 4 == 0 {
      c_ice
    } else if f % 3 == 0 {
      c_yellow
    } else {
      c_orange
    }
    surface.set_pixel(
      round_int(fx.to_double() + @math.sin(t * 0.8 + f.to_double()) * 4.0),
      round_int(fy.to_double() + rise),
      with_alpha(col, round_int(70.0 + 170.0 * pulse)),
    )
    f += 1
  }
  for l in 0..<5 {
    let lt = l.to_double()
    let raw = t * 0.08 + lt * 0.19
    let age = raw - @math.floor(raw)
    let lx = 196.0 + l.to_double() * 17.0 + @math.sin(t * 0.5 + lt * 2.0) * 7.0
    let ly = 128.0 - age * 64.0
    draw_pixel_glow(
      surface,
      round_int(lx),
      round_int(ly),
      7.0,
      7.0,
      c_orange,
      90,
    )
    draw_circle(surface, round_int(lx), round_int(ly), 1, c_yellow, true)
    if age > 0.75 {
      surface.set_pixel(round_int(lx), round_int(ly), TRANSPARENT)
    }
  }
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(surface, 8, 168, "07 TWILIGHT HARBOUR", label, 1))
}
