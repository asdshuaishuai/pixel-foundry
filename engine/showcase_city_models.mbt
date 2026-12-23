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
    if z > 0 && z % 2 == 1 {
      let mut x = 2
      while x < w - 1 {
        let lit = showcase_hash(x + seed * 5, z, 9) > 0.32
        let col = if lit { c_yellow } else { mix(wall_dark, c_ink, 0.6) }
        s.set_pixel(x, h - 1, col)
        if z > 2 && x + 1 < w - 1 {
          let lit2 = showcase_hash(x + seed * 7, z, 4) > 0.55
          s.set_pixel(x, h - 2, if lit2 { c_yellow } else { col })
        }
        x += 2
      }
      s.set_pixel(
        w - 1,
        h / 2,
        if showcase_hash(z, seed, 5) > 0.4 {
          c_yellow
        } else {
          mix(wall_dark, c_ink, 0.6)
        },
      )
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
            let band = z / 2 % 2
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
            let col = if dxf * dxf + dyf * dyf <= 3.6 {
              c_yellow
            } else {
              c_ink
            }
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
        let mut hit = false
        let mut col = hull_dark
        if z == 0 {
          if adx <= 6.4 && ady <= 2.6 - adx * 0.22 {
            hit = true
            col = if ady > 1.7 {
              mix(hull_dark, hull_light, 0.35)
            } else {
              hull_dark
            }
          }
        } else if z == 1 {
          if adx <= 5.8 && ady <= 2.2 - adx * 0.2 {
            hit = true
            col = if (x & 1) == 0 {
              hull_light
            } else {
              mix(hull_dark, hull_light, 0.45)
            }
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
        } else if adx <= 0.8 && ady <= 0.8 {
          hit = true
          col = accent
        }
        if hit {
          s.set_pixel(x, y, col)
        }
      }
    }
    layers.push(Sprite2D::from_surface(s))
  }
  let st = stack_from_slice_sprites(FixedArray::from_array(layers))
  st.build_normals()
  st
}

///|
let g_city_house_a : SliceStack = build_city_building(
  9, 7, 5, 3, c_plum, c_red, c_ink, c_red, 2,
)

///|
let g_city_house_b : SliceStack = build_city_building(
  9, 7, 4, 3, c_teal, c_cyan, c_plum, c_orange, 5,
)

///|
let g_city_house_c : SliceStack = build_city_building(
  7, 7, 4, 2, c_navy, c_blue, c_ink, c_plum, 7,
)

///|
let g_city_castle : SliceStack = build_city_building(
  11, 9, 9, 4, c_ink, c_slate, c_plum, c_red, 11,
)

///|
let g_city_tower : SliceStack = build_city_building(
  7, 7, 8, 3, c_dark, c_steel, c_red, c_orange, 13,
)

///|
let g_city_lighthouse : SliceStack = build_city_lighthouse()

///|
let g_city_boat_a : SliceStack = build_city_boat(
  c_plum, c_red, c_dark, c_white, c_yellow,
)

///|
let g_city_boat_b : SliceStack = build_city_boat(
  c_navy, c_teal, c_slate, c_orange, c_white,
)

///|
