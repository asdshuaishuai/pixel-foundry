///|
/// 07 City — twilight harbour city on a terraced hill: ten sprite-slice
/// cottages/castle/lighthouse with emissive windows, slice-stack boats crossing
/// the bay, drifting floating islands with a waterfall, a sweeping lighthouse
/// beam, water shimmer, lantern fireflies, chimney smoke and a crescent moon.
/// Native twilight harbour capability sample (no GPU pipeline).
fn build_city_building(
  w : Int32,
  h : Int32,
  wall_layers : Int32,
  roof_layers : Int32,
  wall_dark : Int32,
  wall_light : Int32,
  roof_dark : Int32,
  roof_light : Int32,
  seed : Int32,
) -> SliceStack {
  let layers : Array[Sprite2D] = []
  for z in 0..<wall_layers {
    let s = Surface::new(w, h)
    for y in 0..<h {
      for x in 0..<w {
        let hsh = showcase_hash(x + seed * 3, y, z)
        let mut col = mix(wall_dark, wall_light, 0.4 + 0.25 * hsh)
        if x == 0 || y == 0 || x == w - 1 || y == h - 1 {
          col = mix(wall_dark, c_ink, 0.45)
        }
        s.set_pixel(x, y, col)
      }
    }
    // warm windows on the front and side facades, alternating lit/dark
    if z > 0 && (z % 2) == 1 {
      let mut x = 2
      while x < w - 1 {
        let lit = showcase_hash(x + seed * 5, z, 9) > 0.32
        let col = if lit { c_yellow } else { mix(wall_dark, c_ink, 0.6) }
        s.set_pixel(x, h - 1, col)
        if z > 2 && (x + 1) < w - 1 {
          let lit2 = showcase_hash(x + seed * 7, z, 4) > 0.55
          s.set_pixel(x, h - 2, if lit2 { c_yellow } else { col })
        }
        x += 2
      }
      s.set_pixel(w - 1, h / 2, if showcase_hash(z, seed, 5) > 0.4 { c_yellow } else { mix(wall_dark, c_ink, 0.6) })
    }
    // door pixel at ground level
    if z == 0 {
      s.set_pixel(w / 2, h - 1, c_ink)
      s.set_pixel(w / 2, h - 2, mix(c_plum, c_ink, 0.35))
    }
    layers.push(Sprite2D::from_surface(s))
  }
  for r in 0..<roof_layers {
    let s = Surface::new(w, h)
    let inset = if r > w / 3 { w / 3 } else { r }
    for y in inset..<(h - inset) {
      for x in inset..<(w - inset) {
        let hsh = showcase_hash(x + r * 7, y, r + seed)
        let base = mix(roof_dark, roof_light, 0.32 + 0.28 * r.to_double())
        let mut col = base
        if ((x + y + r) & 1) == 0 {
          col = mix(base, roof_light, 0.35)
        }
        if hsh > 0.86 {
          col = mix(base, roof_dark, 0.35)
        }
        s.set_pixel(x, y, col)
      }
    }
    layers.push(Sprite2D::from_surface(s))
  }
  let st = stack_from_slice_sprites(FixedArray::from_array(layers))
  st.build_normals()
  showcase_emissive_color(st, c_yellow, 225)
  st
}

///|
fn build_city_lighthouse() -> SliceStack {
  let w = 9
  let h = 9
  let n = 16
  let layers : Array[Sprite2D] = []
  let c = 4
  let cf = 4.0
  for z in 0..<n {
    let s = Surface::new(w, h)
    if z < 13 {
      let rr = if z < 3 { 3.6 } else { 3.1 - z.to_double() * 0.025 }
      for y in 0..<h {
        let dyf = y.to_double() - cf
        for x in 0..<w {
          let dxf = x.to_double() - cf
          if dxf * dxf + dyf * dyf <= rr * rr {
            let band = (z / 2) % 2
            let mut col = if band == 0 {
              mix(c_steel, c_white, 0.35 + 0.25 * showcase_hash(x, y, z))
            } else {
              mix(c_red, c_orange, 0.15 + 0.25 * showcase_hash(x, y, z))
            }
            if dxf + dyf > rr * 0.45 {
              col = mix(col, c_ink, 0.22)
            }
            s.set_pixel(x, y, col)
          }
        }
      }
      if z == 5 || z == 9 {
        s.set_pixel(c - 1, c, c_yellow)
        s.set_pixel(c + 1, c, c_yellow)
      }
    } else if z == 13 {
      // lantern room: dark gallery rim with bright emissive panes
      for y in 1..<8 {
        for x in 1..<8 {
          let dxf = x.to_double() - cf
          let dyf = y.to_double() - cf
          if dxf * dxf + dyf * dyf <= 8.5 {
            let col = if dxf * dxf + dyf * dyf <= 3.6 { c_yellow } else { c_ink }
            s.set_pixel(x, y, col)
          }
        }
      }
    } else if z == 14 {
      for y in 2..<7 {
        for x in 2..<7 {
          let dxf = x.to_double() - cf
          let dyf = y.to_double() - cf
          if dxf * dxf + dyf * dyf <= 5.0 {
            s.set_pixel(x, y, mix(c_plum, c_red, 0.45))
          }
        }
      }
    } else {
      s.set_pixel(c, c, c_red)
    }
    ignore(c)
    layers.push(Sprite2D::from_surface(s))
  }
  let st = stack_from_slice_sprites(FixedArray::from_array(layers))
  st.build_normals()
  showcase_emissive_color(st, c_yellow, 255)
  st
}

///|
fn build_city_boat(
  hull_dark : Int32,
  hull_light : Int32,
  deck : Int32,
  sail : Int32,
  accent : Int32,
) -> SliceStack {
  let w = 15
  let h = 7
  let n = 6
  let layers : Array[Sprite2D] = []
  let cf = 7.0
  let ch = 3.0
  for z in 0..<n {
    let s = Surface::new(w, h)
    for y in 0..<h {
      let dyf = y.to_double() - ch
      for x in 0..<w {
        let dxf = x.to_double() - cf
        let adx = if dxf < 0.0 { -dxf } else { dxf }
        let ady = if dyf < 0.0 { -dyf } else { dyf }
        // pointed hull: narrower toward bow and stern
        let hull_r = 6.4 - adx * 0.35
        let mut hit = false
        let mut col = hull_dark
        if z == 0 {
          if adx <= 6.4 && ady <= 2.6 - adx * 0.22 {
            hit = true
            col = if ady > 1.7 { mix(hull_dark, hull_light, 0.35) } else { hull_dark }
          }
        } else if z == 1 {
          if adx <= 5.8 && ady <= 2.2 - adx * 0.2 {
            hit = true
            col = if (x & 1) == 0 { hull_light } else { mix(hull_dark, hull_light, 0.45) }
          }
        } else if z == 2 {
          if adx <= 4.2 && ady <= 1.4 {
            hit = true
            col = deck
          }
        } else if z == 3 {
          if adx <= 2.6 && ady <= 1.2 {
            hit = true
            col = mix(sail, accent, 0.15)
          }
        } else if z == 4 {
          if adx <= 1.8 && ady <= 1.0 {
            hit = true
            col = sail
          }
        } else {
          if adx <= 0.8 && ady <= 0.8 {
            hit = true
            col = accent
          }
        }
        if hit && hull_r > 0.0 {
          s.set_pixel(x, y, col)
        }
        ignore(hull_r)
      }
    }
    layers.push(Sprite2D::from_surface(s))
  }
  let st = stack_from_slice_sprites(FixedArray::from_array(layers))
  st.build_normals()
  st
}

///|
let g_city_house_a : SliceStack = build_city_building(9, 7, 5, 3, c_plum, c_red, c_ink, c_red, 2)

///|
let g_city_house_b : SliceStack = build_city_building(9, 7, 4, 3, c_teal, c_cyan, c_plum, c_orange, 5)

///|
let g_city_house_c : SliceStack = build_city_building(7, 7, 4, 2, c_navy, c_blue, c_ink, c_plum, 7)

///|
let g_city_castle : SliceStack = build_city_building(11, 9, 9, 4, c_ink, c_slate, c_plum, c_red, 11)

///|
let g_city_tower : SliceStack = build_city_building(7, 7, 8, 3, c_dark, c_steel, c_red, c_orange, 13)

///|
let g_city_lighthouse : SliceStack = build_city_lighthouse()

///|
let g_city_boat_a : SliceStack = build_city_boat(c_plum, c_red, c_dark, c_white, c_yellow)

///|
let g_city_boat_b : SliceStack = build_city_boat(c_navy, c_teal, c_slate, c_orange, c_white)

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
  for y in 0..<118 {
    let t = y.to_double() / 117.0
    let mut idx = 1
    while idx < sy.length() - 1 && t > sy[idx] {
      idx += 1
    }
    let t0 = sy[idx - 1]
    let t1 = sy[idx]
    let k = clamp01((t - t0) / (t1 - t0))
    s.fill_rect(0, y, 320, 1, mix(sc[idx - 1], sc[idx], k))
  }
  // sea
  for y in 118..<180 {
    let t = (y - 118).to_double() / 61.0
    let col = mix(mix(c_plum, c_red, 0.18), mix(c_navy, c_ink, 0.5), 0.25 + t * 0.7)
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
      s, clouds[base], clouds[base + 1], clouds[base + 2], clouds[base + 3],
      with_alpha(mix(c_plum, c_orange, 0.35), 80), true,
    )
  }
  // far mountain silhouettes
  let far = FixedArray::from_array([
    0, 114, 0, 98, 22, 88, 44, 98, 66, 86, 90, 99, 118, 89, 148, 101, 178,
    92, 210, 100, 240, 88, 272, 99, 300, 92, 320, 101, 320, 120, 0, 120,
  ])
  draw_polygon(s, far, mix(c_plum, c_navy, 0.55), true)
  let far2 = FixedArray::from_array([
    120, 118, 150, 104, 184, 110, 220, 103, 252, 112, 286, 104, 320, 112,
    320, 122, 120, 122,
  ])
  draw_polygon(s, far2, mix(c_plum, c_ink, 0.45), true)
  // terraced hillside landmass
  let land = FixedArray::from_array([
    0, 114, 0, 88, 16, 86, 28, 78, 48, 76, 64, 68, 88, 62, 108, 66, 128, 78,
    142, 94, 154, 114, 138, 128, 104, 140, 58, 150, 0, 156,
  ])
  draw_polygon(s, land, mix(c_ink, c_plum, 0.35), true)
  // terraces: grass lip + retaining stone walls
  let terraces = FixedArray::from_array([
    4, 108, 138, 112, c_teal, c_dark,
    22, 96, 128, 100, c_teal, c_dark,
    40, 84, 116, 89, c_teal, c_slate,
    58, 73, 107, 78, c_teal, c_slate,
    72, 65, 102, 70, c_green, c_slate,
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
        if ((xx + i * 3) % 7 == 0) || ((yy == y0 + 2) && ((xx + i) % 2 == 0)) {
          s.set_pixel(xx, yy, mix(wcol, c_steel, 0.25))
        } else if showcase_hash(xx, yy, i) > 0.82 {
          s.set_pixel(xx, yy, mix(wcol, c_ink, 0.6))
        }
      }
    }
    // grassy lip
    s.fill_rect(x0, y0 - 2, x1 - x0, 2, mix(gcol, c_green, 0.35))
    for xx in x0..<x1 {
      if ((xx + i * 2) % 5) == 0 {
        s.set_pixel(xx, y0 - 3, mix(c_lime, gcol, 0.35))
      }
    }
    // lit path / steps down the terrace edges
    let step_x = x0 + (x1 - x0) / 2
    s.set_pixel(step_x, y0 - 1, c_slate)
    s.set_pixel(step_x + 1, y0 + 1, mix(c_slate, c_ink, 0.25))
  }
  // little pixel pines on the hill shoulders
  let pines = FixedArray::from_array([14, 104, 32, 92, 48, 90, 126, 92, 122, 80, 54, 82, 46, 70])
  for i in 0..<7 {
    let px = pines[i * 2]
    let py = pines[i * 2 + 1]
    s.fill_rect(px, py - 8, 2, 8, mix(c_plum, c_ink, 0.45))
    draw_polygon(
      s, FixedArray::from_array([px - 3, py - 5, px + 4, py - 5, px + 1, py - 13]),
      mix(c_teal, c_green, 0.4), true,
    )
  }
  // right harbour breakwater + wooden pier
  let shore = FixedArray::from_array([
    252, 124, 264, 118, 286, 120, 306, 124, 320, 122, 320, 134, 304, 136,
    282, 132, 260, 130,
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
    let y = 122 + (i * 17) % 54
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
    g_city_castle,
    g_city_house_a,
    g_city_house_b,
    g_city_tower,
    g_city_house_c,
    g_city_house_a,
    g_city_house_b,
    g_city_house_c,
    g_city_house_b,
    g_city_house_a,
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
      g_city_surface.set_pixel(x, y, with_alpha(col, round_int(90.0 + 150.0 * tw)))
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
    let y = 122 + (w * 23) % 52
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
        g_city_surface, x + dx, y, x + dx + len, y, with_alpha(col, 140),
      )
    }
    w += 1
  }
  // lighthouse beam sweeping across the bay, drawn behind the stage objects
  let beam_origin = g_city_camera.project(286.0 - 160.0, (118.0 - 112.0) / 0.62, 19.0)
  let ox = round_int(beam_origin.x)
  let oy = round_int(beam_origin.y)
  let sweep = @math.sin(t * 0.65)
  let bx = round_int(beam_origin.x - 115.0 + sweep * 42.0)
  let by = round_int(beam_origin.y + 18.0 + @math.sin(t * 0.9) * 8.0)
  let beam = FixedArray::from_array([
    ox, oy, bx, by - 11, bx + 14, by + 3,
  ])
  draw_polygon(g_city_surface, beam, with_alpha(c_yellow, 26), true)
  // floating islands drift + bob
  let bob_a = @math.sin(t * 0.7) * 2.2
  let bob_b = @math.sin(t * 0.55 + 1.1) * 1.5
  let ix_a = 236.0 + @math.sin(t * 0.18) * 4.0
  let iy_a = 47.0 + @math.cos(t * 0.23) * 2.0
  city_set_screen_pos(g_city_stage, 14, ix_a, iy_a, 24.0 + bob_a)
  g_city_stage.set_yaw(14, @math.sin(t * 0.22) * 0.14)
  city_set_screen_pos(g_city_stage, 15, 40.0 + @math.sin(t * 0.15 + 0.8) * 3.0, 35.0 + @math.cos(t * 0.19) * 1.5, 30.0 + bob_b)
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
  let wf = g_city_camera.project((ix_a - 160.0) + 16.0, ((iy_a - 112.0 + (24.0 + bob_a)) / 0.62) - 4.0, 24.0 + bob_a)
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
        g_city_surface.set_pixel(x, yy, with_alpha(if phase < 1.3 { c_ice } else { c_cyan }, 180))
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
  draw_line(g_city_surface, round_int(bx_a) - 18, round_int(by_a) + 4, round_int(bx_a) - 7, round_int(by_a) + 4, with_alpha(c_white, 120))
  draw_line(g_city_surface, round_int(bx_b) - 15, round_int(by_b) + 4, round_int(bx_b) - 5, round_int(by_b) + 4, with_alpha(c_ice, 100))
  // chimney smoke puffs
  let smoke = FixedArray::from_array([60.0, 70.0, 105.0, 72.0, 88.0, 56.0])
  for i in 0..<3 {
    let base = i * 2
    for k in 0..<4 {
      let raw_age = t * 0.32 + k.to_double() * 0.25 + i.to_double() * 0.4
      let age = raw_age - @math.floor(raw_age)
      let sx = round_int(smoke[base] + @math.sin(age * 6.0 + k.to_double()) * 3.0 + age * 4.0)
      let sy = round_int(smoke[base + 1] - age * 16.0)
      draw_circle(
        g_city_surface, sx, sy, 1 + (age * 2.0).to_int(),
        with_alpha(c_steel, round_int(110.0 * (1.0 - age))), true,
      )
    }
  }
  // fireflies and rising lanterns
  let mut f = 0
  while f < 26 {
    let fx = (f * 53 + 11) % 300
    let fy = 66 + (f * 29) % 56
    let pulse = 0.5 + 0.5 * @math.sin(t * 2.2 + f.to_double() * 1.4)
    let rise = @math.sin(t * 0.5 + f.to_double()) * 3.0
    let col = if f % 4 == 0 { c_ice } else if f % 3 == 0 { c_yellow } else { c_orange }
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
      g_city_surface, round_int(lx), round_int(ly), 7.0, 7.0, c_orange, 90,
    )
    draw_circle(g_city_surface, round_int(lx), round_int(ly), 1, c_yellow, true)
    if age > 0.75 {
      g_city_surface.set_pixel(round_int(lx), round_int(ly), TRANSPARENT)
    }
  }
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(g_city_surface, 8, 168, "07 TWILIGHT HARBOUR", label, 1))
}
