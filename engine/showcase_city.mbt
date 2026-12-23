///|
let g_city_scratch : Surface = Surface::new(320, 180)

///|
let g_city_light : StackLight = { x: -0.42, y: -0.25, z: 0.85, ambient: 0.42, }

///|
let g_city_camera : OrbitCamera = OrbitCamera::new(160.0, 112.0, 0.0, 0.62, 1.0)

///|
/// helper: place a stage entity so its base lands at screen (sx, sy) for a
/// chosen world height z (camera fixed at origin 160,112, yaw 0, elev 0.62).
fn city_set_screen_pos(
  stage : Stage,
  idx : Int32,
  sx : Double,
  sy : Double,
  z : Double,
) -> Unit {
  let wx = sx - 160.0
  let wy = (sy - 112.0 + z) / 0.62
  stage.set_pos(idx, wx, wy, z)
}

///|
fn build_city_stage() -> Stage {
  let st = Stage::new(g_city_light)
  // static houses: models and per-house screen placement
  let models = FixedArray::from_array([
    g_city_castle, g_city_house_a, g_city_house_b, g_city_tower, g_city_house_c,
    g_city_house_a, g_city_house_b, g_city_house_c, g_city_house_b, g_city_house_a,
    g_city_house_c,
  ])
  let hx = FixedArray::from_array([
    88.0, 60.0, 108.0, 102.0, 36.0, 70.0, 90.0, 128.0, 20.0, 54.0, 122.0,
  ])
  let hy = FixedArray::from_array([
    73.0, 81.0, 82.0, 73.0, 94.0, 94.0, 95.0, 96.0, 106.0, 107.0, 108.0,
  ])
  let hr = FixedArray::from_array([
    10.0, 8.0, 8.0, 7.0, 7.0, 8.0, 8.0, 7.0, 8.0, 8.0, 7.0,
  ])
  for i in 0..<11 {
    let e = StageEntity::new(models[i])
    let wx = hx[i] - 160.0
    let wy = (hy[i] - 112.0) / 0.62
    e.set_pos(wx, wy, 0.0)
    e.set_scale(2, 0.92)
    e.set_material(StackMaterial::new(0.16, 7.0, 0.16, 3))
    e.set_shadow(hr[i], 96)
    ignore(st.add(e))
  }
  // lighthouse on the harbour mole (base around screen 286, 118)
  let lh = StageEntity::new(g_city_lighthouse)
  let lwx = 286.0 - 160.0
  let lwy = (118.0 - 112.0) / 0.62
  lh.set_pos(lwx, lwy, 0.0)
  lh.set_scale(2, 0.8)
  lh.set_material(StackMaterial::new(0.28, 9.0, 0.3, 0))
  lh.set_shadow(9.0, 80)
  ignore(st.add(lh))
  // boats
  let boat_a = StageEntity::new(g_city_boat_a)
  boat_a.set_scale(2, 0.95)
  boat_a.set_material(StackMaterial::new(0.22, 8.0, 0.18, 3))
  boat_a.set_shadow(0.0, 0)
  ignore(st.add(boat_a))
  let boat_b = StageEntity::new(g_city_boat_b)
  boat_b.set_scale(2, 0.95)
  boat_b.set_material(StackMaterial::new(0.22, 8.0, 0.18, 3))
  boat_b.set_shadow(0.0, 0)
  ignore(st.add(boat_b))
  // floating islands (reuse the carved island stack from Atmosphere)
  let isl_a = StageEntity::new(g_atm_island)
  isl_a.set_scale(2, 0.75)
  isl_a.set_material(StackMaterial::new(0.1, 6.0, 0.2, 3))
  isl_a.set_shadow(0.0, 0)
  ignore(st.add(isl_a))
  let isl_b = StageEntity::new(g_atm_island)
  isl_b.set_scale(1, 0.72)
  isl_b.set_material(StackMaterial::new(0.1, 6.0, 0.2, 3))
  isl_b.set_shadow(0.0, 0)
  ignore(st.add(isl_b))
  // indices: 0..10 houses/tower/castle, 11 lighthouse, 12 boat_a, 13 boat_b, 14 isl_a, 15 isl_b
  st
}

///|
let g_city_stage : Stage = build_city_stage()

///|
fn render_showcase_city(t : Double) -> Unit {
  copy_surface(g_city_bg, g_city_surface)
  // twinkling stars in upper sky
  let mut s = 0
  while s < 46 {
    let x = (s * 71 + 9) % 320
    let y = (s * 31 + 3) % 56
    let hsh = showcase_hash(s, 13, 2)
    if hsh > 0.25 {
      let tw = 0.5 + 0.5 * @math.sin(t * 1.9 + s.to_double() * 0.9)
      let col = if hsh > 0.82 { c_white } else { c_steel }
      g_city_surface.set_pixel(
        x,
        y,
        with_alpha(col, round_int(90.0 + 150.0 * tw)),
      )
    }
    s += 1
  }
  let yaw = 0.0
  g_city_camera.set_orbit(yaw, 0.62)
  g_city_camera.set_target(0.0, 0.0)
  // water shimmer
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
      draw_line(
        g_city_surface,
        x + dx,
        y,
        x + dx + len,
        y,
        with_alpha(col, 140),
      )
    }
    w += 1
  }
  // lighthouse beam sweeping across the bay, drawn behind the stage objects
  let beam_origin = g_city_camera.project(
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
  draw_polygon(g_city_surface, beam, with_alpha(c_yellow, 26), true)
  // floating islands drift + bob
  let bob_a = @math.sin(t * 0.7) * 2.2
  let bob_b = @math.sin(t * 0.55 + 1.1) * 1.5
  let ix_a = 236.0 + @math.sin(t * 0.18) * 4.0
  let iy_a = 47.0 + @math.cos(t * 0.23) * 2.0
  city_set_screen_pos(g_city_stage, 14, ix_a, iy_a, 24.0 + bob_a)
  g_city_stage.set_yaw(14, @math.sin(t * 0.22) * 0.14)
  city_set_screen_pos(
    g_city_stage,
    15,
    40.0 + @math.sin(t * 0.15 + 0.8) * 3.0,
    35.0 + @math.cos(t * 0.19) * 1.5,
    30.0 + bob_b,
  )
  g_city_stage.set_yaw(15, t * 0.16)
  // boats cross the harbour and bob
  let bx_a = 222.0 + @math.sin(t * 0.26) * 56.0
  let by_a = 133.0 + @math.sin(t * 1.1) * 1.5
  city_set_screen_pos(g_city_stage, 12, bx_a, by_a, 0.0)
  g_city_stage.set_yaw(12, @math.sin(t * 0.26 + 1.57) * 0.12)
  let bx_b = 266.0 + @math.sin(t * 0.2 + 2.2) * 34.0
  let by_b = 147.0 + @math.sin(t * 1.3 + 0.7) * 1.2
  city_set_screen_pos(g_city_stage, 13, bx_b, by_b, 0.0)
  g_city_stage.set_yaw(13, @math.sin(t * 0.2 + 3.5) * 0.1)
  // render buildings/boats/islands
  render_stage(
    g_city_surface, g_city_scratch, g_city_stage, g_city_camera, 0.0, c_ink,
  )
  // waterfall off the big floating island
  let wf = g_city_camera.project(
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
        g_city_surface.set_pixel(
          x,
          yy,
          with_alpha(if phase < 1.3 { c_ice } else { c_cyan }, 180),
        )
        g_city_surface.set_pixel(x + 1, yy, with_alpha(c_cyan, 105))
      }
      yy += 2
      seg += 1
    }
  }
  // lighthouse lantern glow + beam core
  draw_pixel_glow(g_city_surface, ox, oy, 18.0, 18.0, c_yellow, 95)
  draw_pixel_glow(g_city_surface, ox, oy, 7.0, 7.0, c_white, 120)
  // warm window/lantern halos around town
  draw_pixel_glow(g_city_surface, 84, 86, 52.0, 24.0, c_orange, 34)
  // boat wakes + reflections
  draw_line(
    g_city_surface,
    round_int(bx_a) - 18,
    round_int(by_a) + 4,
    round_int(bx_a) - 7,
    round_int(by_a) + 4,
    with_alpha(c_white, 120),
  )
  draw_line(
    g_city_surface,
    round_int(bx_b) - 15,
    round_int(by_b) + 4,
    round_int(bx_b) - 5,
    round_int(by_b) + 4,
    with_alpha(c_ice, 100),
  )
  // chimney smoke puffs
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
        g_city_surface,
        sx,
        sy,
        1 + (age * 2.0).to_int(),
        with_alpha(c_steel, round_int(110.0 * (1.0 - age))),
        true,
      )
    }
  }
  // fireflies and rising lanterns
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
    g_city_surface.set_pixel(
      round_int(fx.to_double() + @math.sin(t * 0.8 + f.to_double()) * 4.0),
      round_int(fy.to_double() + rise),
      with_alpha(col, round_int(70.0 + 170.0 * pulse)),
    )
    f += 1
  }
  // lanterns floating up from the harbour
  for l in 0..<5 {
    let lt = l.to_double()
    let raw = t * 0.08 + lt * 0.19
    let age = raw - @math.floor(raw)
    let lx = 196.0 + l.to_double() * 17.0 + @math.sin(t * 0.5 + lt * 2.0) * 7.0
    let ly = 128.0 - age * 64.0
    draw_pixel_glow(
      g_city_surface,
      round_int(lx),
      round_int(ly),
      7.0,
      7.0,
      c_orange,
      90,
    )
    draw_circle(g_city_surface, round_int(lx), round_int(ly), 1, c_yellow, true)
    if age > 0.75 {
      g_city_surface.set_pixel(round_int(lx), round_int(ly), TRANSPARENT)
    }
  }
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(g_city_surface, 8, 168, "07 TWILIGHT HARBOUR", label, 1))
}
