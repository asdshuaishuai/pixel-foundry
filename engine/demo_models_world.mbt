///|
/// A floating crystal gem: 26 diamond slices with a sharp linear bipyramid
/// profile (tiny bottom tip -> widest at 38% -> long point), a navy->blue->cyan->ice
/// gradient, four-way facet lighting, bright rim and sparkles.
fn build_gem() -> SliceStack {
  let w = 32
  let h = 32
  let n = 26
  let st = SliceStack::new(w, h, n)
  let cx = 15.5
  let cy = 15.5
  for z in 0..<n {
    let t = (z.to_double() + 0.5) / n.to_double()
    let radius = if t < 0.38 {
      1.0 + 12.0 * (t / 0.38)
    } else {
      1.0 + 12.0 * ((1.0 - t) / 0.62)
    }
    let k1 = clamp01(t * 1.25)
    let k2 = clamp01((t - 0.58) * 1.9)
    let base = mix(mix(c_blue, c_cyan, k1), c_ice, k2)
    for y in 0..<h {
      let dy = y.to_double() - cy
      let ady = if dy < 0.0 { -dy } else { dy }
      for x in 0..<w {
        let dx = x.to_double() - cx
        let adx = if dx < 0.0 { -dx } else { dx }
        let man = adx + ady
        if man <= radius {
          let edge = man / radius
          let mut c = base
          if adx > ady {
            if dx < 0.0 {
              c = mix(c, c_white, 0.22)
            } else {
              c = mix(c, c_navy, 0.28)
            }
          } else if dy < 0.0 {
            c = mix(c, c_ice, 0.25)
          } else {
            c = mix(c, c_navy, 0.30)
          }
          if edge > 0.80 {
            c = mix(c, c_white, 0.36)
          }
          if edge < 0.42 {
            c = mix(c, c_white, 0.10)
          }
          let sparkle = (x * 7 + y * 13 + z * 17) % 53 == 0
          if sparkle {
            c = c_white
          }
          st.set(z, x, y, c)
          if sparkle {
            st.set_emissive(z, x, y, 255)
          }
        }
      }
    }
  }
  st.build_normals()
  st
}

///|
/// A round-canopy tree: 6 trunk slices + 18 foliage slices.
fn build_tree() -> SliceStack {
  let w = 26
  let h = 26
  let n = 24
  let st = SliceStack::new(w, h, n)
  let cx = 12.5
  let cy = 12.5
  for z in 0..<n {
    if z < 6 {
      let trunk_base = mix(c_orange, c_ink, 0.45)
      for y in 0..<h {
        let dy = y.to_double() - cy
        for x in 0..<w {
          let dx = x.to_double() - cx
          if dx * dx + dy * dy <= 2.3 * 2.3 {
            let mut c = trunk_base
            if dx < -0.5 {
              c = mix(c, c_orange, 0.35)
            } else if dx > 0.5 {
              c = mix(c, c_ink, 0.25)
            }
            st.set(z, x, y, c)
          }
        }
      }
    } else {
      let t = (z - 6).to_double() / (n - 7).to_double()
      let radius = 1.2 + 10.5 * @math.sin(@math.PI * (0.10 + 0.88 * t))
      let base = mix(c_teal, c_green, 0.35 + 0.45 * t)
      for y in 0..<h {
        let dy = y.to_double() - cy
        for x in 0..<w {
          let dx = x.to_double() - cx
          let d2 = dx * dx + dy * dy
          if d2 <= radius * radius {
            let edge = d2.sqrt() / radius
            let mut c = mix(base, c_lime, 0.45 * (1.0 - edge))
            if dx > 1.0 {
              c = mix(c, c_teal, 0.30)
            } else if dx < -1.0 {
              c = mix(c, c_lime, 0.18)
            }
            if edge > 0.82 {
              c = mix(c, c_teal, 0.35)
            }
            if hash01(x * 31 + y * 17 + z * 13) < 0.035 {
              c = c_lime
            }
            st.set(z, x, y, c)
          }
        }
      }
    }
  }
  st.build_normals()
  st
}

///|
/// A spotted mushroom: 10 stem slices + 10 cap slices.
fn build_mushroom() -> SliceStack {
  let w = 24
  let h = 24
  let n = 20
  let st = SliceStack::new(w, h, n)
  let cx = 11.5
  let cy = 11.5
  let mut z = 0
  while z < n {
    let mut y = 0
    while y < h {
      let dy = y.to_double() - cy
      let mut x = 0
      while x < w {
        let dx = x.to_double() - cx
        if z < 10 {
          if dx * dx + dy * dy <= 2.9 * 2.9 {
            let mut c = mix(c_yellow, c_white, 0.55)
            if dx < -1.0 {
              c = mix(c, c_white, 0.35)
            } else if dx > 1.0 {
              c = mix(c, c_steel, 0.35)
            }
            st.set(z, x, y, c)
          }
        } else {
          let t = (z - 10).to_double() / 9.0
          let radius = 1.0 + 10.3 * @math.sin(@math.PI * (0.15 + 0.78 * t))
          let d2 = dx * dx + dy * dy
          if d2 <= radius * radius {
            let edge = d2.sqrt() / radius
            let mut c = mix(c_red, c_orange, 0.32 + 0.32 * t)
            if dx < -1.0 {
              c = mix(c, c_yellow, 0.30)
            } else if dx > 1.0 {
              c = mix(c, c_plum, 0.25)
            }
            if edge > 0.82 {
              c = mix(c, c_plum, 0.30)
            }
            if z >= 11 {
              let spot_a = (x - 9) * (x - 9) + (y - 10) * (y - 10) <= 2
              let spot_b = (x - 14) * (x - 14) + (y - 12) * (y - 12) <= 2
              let spot_c = (x - 11) * (x - 11) + (y - 14) * (y - 14) <= 1
              if spot_a || spot_b || spot_c {
                c = mix(c_white, c_yellow, 0.20)
                st.set_emissive(z, x, y, 190)
              }
            }
            st.set(z, x, y, c)
          }
        }
        x += 1
      }
      y += 1
    }
    z += 1
  }
  st.build_normals()
  st
}
