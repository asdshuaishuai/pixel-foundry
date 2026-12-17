///|
/// Sweetie-16 palette.
let c_ink : Int32 = rgb(26, 28, 44)

///|
let c_plum : Int32 = rgb(93, 39, 93)

///|
let c_red : Int32 = rgb(177, 62, 83)

///|
let c_orange : Int32 = rgb(239, 125, 87)

///|
let c_yellow : Int32 = rgb(255, 205, 117)

///|
let c_lime : Int32 = rgb(167, 240, 112)

///|
let c_green : Int32 = rgb(56, 183, 100)

///|
let c_teal : Int32 = rgb(37, 113, 121)

///|
let c_navy : Int32 = rgb(41, 54, 111)

///|
let c_blue : Int32 = rgb(59, 93, 201)

///|
let c_cyan : Int32 = rgb(65, 166, 246)

///|
let c_ice : Int32 = rgb(115, 239, 247)

///|
let c_white : Int32 = rgb(244, 244, 244)

///|
let c_steel : Int32 = rgb(148, 176, 194)

///|
let c_slate : Int32 = rgb(86, 108, 134)

///|
let c_dark : Int32 = rgb(51, 60, 87)

///|
fn hash01(n : Int32) -> Double {
  let v = (n * 73 + 41) % 251
  v.to_double() / 251.0
}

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

///|
/// Draw one upright rocket profile (side/front/back views share it).
fn draw_rocket_profile(surf : Surface) -> Unit {
  let hull = mix(c_white, c_steel, 0.28)
  let shade = mix(c_steel, c_slate, 0.35)
  let fin_shade = mix(c_orange, c_red, 0.35)
  let body_shade = mix(c_red, c_ink, 0.25)
  // fins at the base
  draw_polygon(surf, [3, 21, 0, 27, 5, 27, 5, 23], c_orange, true)
  draw_polygon(surf, [15, 21, 18, 27, 13, 27, 13, 23], fin_shade, true)
  // nozzle
  surf.fill_rect(6, 25, 7, 3, c_ink)
  // hull body (13 wide, centred on x = 9)
  surf.fill_rect(3, 6, 13, 20, hull)
  // shade the right flank
  surf.fill_rect(12, 6, 3, 20, shade)
  // nose cone
  draw_polygon(surf, [9, 0, 14, 6, 4, 6], hull, true)
  draw_polygon(surf, [10, 1, 14, 6, 10, 6], shade, true)
  // red stripe band
  surf.fill_rect(3, 13, 13, 3, c_red)
  surf.fill_rect(12, 13, 3, 3, body_shade)
  // porthole
  draw_circle(surf, 8, 10, 2, c_ink, true)
  draw_circle(surf, 8, 10, 1, c_cyan, true)
  surf.set_pixel(7, 9, c_ice)
  // rivets on the left edge
  let mut r = 8
  while r < 24 {
    if r < 12 || r > 16 {
      surf.set_pixel(4, r, mix(hull, c_steel, 0.6))
    }
    r += 3
  }
}

///|
/// Four pixel-art views of a little rocket: top 19x19, side/front/back 19x28.
fn build_rocket_views() -> FourViews {
  let top_s = Surface::new(19, 19)
  let hull = mix(c_white, c_steel, 0.28)
  // top view: nose tip centre, round hull, four cardinal fins
  draw_circle(top_s, 9, 9, 6, hull, true)
  draw_circle(
    top_s,
    10,
    10,
    5,
    with_alpha(mix(c_white, c_steel, 0.15), 90),
    true,
  )
  top_s.fill_rect(1, 8, 3, 3, c_orange)
  top_s.fill_rect(15, 8, 3, 3, c_orange)
  top_s.fill_rect(8, 1, 3, 3, c_orange)
  top_s.fill_rect(8, 15, 3, 3, c_orange)
  draw_circle(top_s, 9, 9, 3, c_red, true)
  draw_circle(top_s, 9, 9, 1, c_yellow, true)
  let side_s = Surface::new(19, 28)
  draw_rocket_profile(side_s)
  let front_s = Surface::new(19, 28)
  draw_rocket_profile(front_s)
  let back_s = Surface::new(19, 28)
  draw_rocket_profile(back_s)
  {
    top: Sprite2D::from_surface(top_s),
    side: Sprite2D::from_surface(side_s),
    front: Sprite2D::from_surface(front_s),
    back: Sprite2D::from_surface(back_s),
  }
}

///|
/// A 4-frame z-slice slime blob for stack animation: tall -> squash (blink) ->
/// stretch -> settle. 21x21 footprint, 14 slices per frame.
fn build_bounce_slime_clip() -> StackClip {
  let w = 21
  let l = 21
  let n = 14
  let cx = 10
  let cy = 10
  let frames = FixedArray::make(4, SliceStack::new(w, l, n))
  let mut f = 0
  while f < 4 {
    let st = SliceStack::new(w, l, n)
    let n_occ = if f == 0 {
      13
    } else if f == 1 {
      9
    } else if f == 2 {
      11
    } else {
      12
    }
    let max_r = if f == 0 {
      5.6
    } else if f == 1 {
      8.2
    } else if f == 2 {
      6.8
    } else {
      6.2
    }
    let mut z = 0
    while z < n_occ {
      let t = z.to_double() / (n_occ - 1).to_double()
      let prof = @math.sin(@math.PI * (0.10 + 0.80 * t))
      let radius = max_r * (0.35 + 0.65 * prof)
      let r2 = radius * radius
      let base = mix(c_blue, c_cyan, 0.25 + 0.55 * t)
      let mut y = 0
      while y < l {
        let dy = (y - cy).to_double()
        let mut x = 0
        while x < w {
          let dx = (x - cx).to_double()
          let d2 = dx * dx + dy * dy
          if d2 <= r2 {
            let edge = d2.sqrt() / radius
            let mut c = base
            if dx < -1.0 {
              c = mix(c, c_ice, 0.25)
            } else if dx > 1.0 {
              c = mix(c, c_navy, 0.20)
            }
            if edge > 0.80 {
              c = mix(c, c_navy, 0.25)
            }
            if z == n_occ - 1 {
              c = mix(c, c_ice, 0.35)
            }
            if hash01(x * 31 + y * 17 + z * 13 + f * 7) < 0.02 {
              c = c_white
            }
            st.set(z, x, y, c)
          }
          x += 1
        }
        y += 1
      }
      z += 1
    }
    // face: two 2x2 eyes painted on the topmost slice (nothing is drawn above
    // them, so they stay visible while the stack turns)
    let topz = n_occ - 1
    let eyes = [8, 11]
    let mut ei = 0
    while ei < 2 {
      let ex = eyes[ei]
      if f == 1 {
        let mut xx = ex
        while xx < ex + 2 {
          if alpha_of(st.get(topz, xx, 9)) != 0 {
            st.set(topz, xx, 9, c_ink)
          }
          xx += 1
        }
      } else {
        let mut yy = 8
        while yy < 10 {
          let mut xx = ex
          while xx < ex + 2 {
            if alpha_of(st.get(topz, xx, yy)) != 0 {
              if yy == 8 && xx == ex {
                st.set(topz, xx, yy, c_white)
              } else {
                st.set(topz, xx, yy, c_ink)
              }
            }
            xx += 1
          }
          yy += 1
        }
      }
      ei += 1
    }
    st.build_normals()
    frames[f] = st
    f += 1
  }
  let durs = FixedArray::make(4, 0.12)
  durs[0] = 0.22
  durs[1] = 0.09
  durs[2] = 0.16
  durs[3] = 0.11
  StackClip::new(frames, durs, LOOP_LOOP)
}

///|
/// Carve the four-view rocket, mark the cyan/ice porthole voxels as emissive,
/// then build the normal map for directional lighting.
fn build_rocket_carved() -> SliceStack {
  let st = carve_four_views(build_rocket_views())
  for z in 0..<st.count {
    for y in 0..<st.height {
      for x in 0..<st.width {
        let c = st.get(z, x, y)
        if c == c_cyan || c == c_ice {
          st.set_emissive(z, x, y, 255)
        }
      }
    }
  }
  st.build_normals()
  st
}

///|
/// Top-down pixel car body: 7 slices, 16x24 art pixels (front = -y).
/// Red superellipse chassis with twin pale racing stripes and head/tail lights,
/// smaller hood layer, then a cabin with cyan windshield/rear window and sunroof.
fn build_car_body() -> SliceStack {
  let w = 16
  let l = 24
  let n = 7
  let st = SliceStack::new(w, l, n)
  let cx = 7.5
  let cy = 11.5
  for z in 0..<n {
    for y in 0..<l {
      let dy = y.to_double() - cy
      for x in 0..<w {
        let dx = x.to_double() - cx
        let adx = if dx < 0.0 { -dx } else { dx }
        if z < 4 {
          let qx = dx / 7.6 * (dx / 7.6)
          let qy = dy / 11.6 * (dy / 11.6)
          let s = qx * qx + qy * qy
          if s <= 1.0 {
            let mut c = mix(c_red, c_orange, 0.22)
            if dx < -2.5 {
              c = mix(c, c_orange, 0.26)
            } else if dx > 2.5 {
              c = mix(c, c_plum, 0.36)
            }
            if (dx > -1.7 && dx < -0.6) || (dx > 0.6 && dx < 1.7) {
              c = mix(c_white, c_yellow, 0.35)
            }
            if s > 0.82 {
              c = mix(c, c_plum, 0.38)
            }
            if z == 3 {
              if adx > 4.0 && adx < 6.2 && y <= 1 {
                c = c_yellow
              } else if adx > 4.0 && adx < 6.2 && y >= 22 {
                c = mix(c_orange, c_white, 0.35)
              }
            }
            st.set(z, x, y, c)
          }
        } else if z == 4 {
          let qx = dx / 7.0 * (dx / 7.0)
          let qy = dy / 11.0 * (dy / 11.0)
          let s = qx * qx + qy * qy
          if s <= 1.0 {
            let mut c = mix(c_red, c_orange, 0.30)
            if dx < -2.5 {
              c = mix(c, c_orange, 0.28)
            } else if dx > 2.5 {
              c = mix(c, c_plum, 0.34)
            }
            if (dx > -1.7 && dx < -0.6) || (dx > 0.6 && dx < 1.7) {
              c = mix(c_white, c_yellow, 0.35)
            }
            if s > 0.82 {
              c = mix(c, c_plum, 0.35)
            }
            st.set(z, x, y, c)
          }
        } else {
          // cabin: shifted slightly toward the rear (+y)
          let cdy = dy - 1.2
          let rx = if z == 5 { 6.0 } else { 5.1 }
          let ry = if z == 5 { 6.4 } else { 5.2 }
          let qx = dx / rx * (dx / rx)
          let qy = cdy / ry * (cdy / ry)
          let s = qx * qx + qy * qy
          if s <= 1.0 {
            let mut c = mix(c_red, c_orange, 0.36)
            if dx < -2.5 {
              c = mix(c, c_orange, 0.20)
            } else if dx > 2.5 {
              c = mix(c, c_plum, 0.30)
            }
            if s > 0.84 {
              c = mix(c, c_plum, 0.42)
            }
            if z == 5 {
              if cdy < -0.8 && cdy > -5.2 && adx < 4.6 {
                c = if cdy < -3.6 { c_ice } else { c_cyan }
              } else if cdy > 2.2 && cdy < 5.2 && adx < 4.2 {
                c = mix(c_cyan, c_blue, 0.35)
              }
            } else if adx < 2.4 && cdy > -1.8 && cdy < 1.8 {
              c = mix(c_cyan, c_ice, 0.30)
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
/// A 9x9x4 wheel stack: dark tyre ring / rim with an 8-spoke star and an
/// off-centre orange marker so yaw rotation reads as spinning.
fn build_wheel() -> SliceStack {
  let w = 9
  let l = 9
  let n = 4
  let st = SliceStack::new(w, l, n)
  for z in 0..<n {
    for y in 0..<l {
      let dy = (y - 4).to_double()
      let ady = if dy < 0.0 { -dy } else { dy }
      for x in 0..<w {
        let dx = (x - 4).to_double()
        let adx = if dx < 0.0 { -dx } else { dx }
        let r = (dx * dx + dy * dy).sqrt()
        if r > 4.25 {
          continue
        }
        if z < 3 {
          let mut c = if r > 3.0 {
            mix(c_ink, c_slate, 0.35)
          } else {
            mix(c_steel, c_slate, 0.30)
          }
          if r > 4.05 {
            c = c_ink
          }
          st.set(z, x, y, c)
        } else {
          let mut c = if r > 3.0 {
            mix(c_ink, c_slate, 0.35)
          } else {
            mix(c_steel, c_slate, 0.25)
          }
          if r > 4.05 {
            c = c_ink
          }
          if r <= 3.35 {
            let dsum = (dx + dy).abs()
            if adx < 0.8 || ady < 0.8 || dsum < 0.85 || (dx - dy).abs() < 0.85 {
              c = c_yellow
            }
          }
          if r <= 1.25 {
            c = c_orange
          }
          // asymmetric rim marker shows the spin direction
          if x == 7 && y == 4 {
            c = c_red
          }
          st.set(z, x, y, c)
        }
      }
    }
  }
  st.build_normals()
  st
}

///|
/// A small turret / radar dish stack (7x7x4) with an asymmetric white arm on
/// the top slice so its independent yaw rotation is clearly visible.
fn build_radar() -> SliceStack {
  let w = 7
  let l = 7
  let n = 4
  let st = SliceStack::new(w, l, n)
  for z in 0..<n {
    for y in 0..<l {
      let dy = (y - 3).to_double()
      for x in 0..<w {
        let dx = (x - 3).to_double()
        let r = (dx * dx + dy * dy).sqrt()
        if z < 2 {
          if r <= 3.05 {
            let c = if r > 2.4 {
              mix(c_ink, c_slate, 0.4)
            } else {
              mix(c_slate, c_steel, 0.35)
            }
            st.set(z, x, y, c)
          }
        } else if z == 2 {
          if r <= 2.6 {
            let c = if r > 2.0 {
              mix(c_steel, c_slate, 0.25)
            } else {
              mix(c_cyan, c_blue, 0.35)
            }
            st.set(z, x, y, c)
          }
        } else if r <= 2.85 {
          let mut c = mix(c_cyan, c_blue, 0.30)
          if r > 2.3 {
            c = mix(c_steel, c_slate, 0.30)
          }
          let ady = if dy < 0.0 { -dy } else { dy }
          if ady < 0.6 && dx > -0.5 {
            c = c_white
          }
          if r <= 0.9 {
            c = c_orange
          }
          if x == 5 && y == 3 {
            c = c_yellow
          }
          st.set(z, x, y, c)
        }
      }
    }
  }
  st.build_normals()
  st
}

///|
/// A 6-part rig: car body root (part 0), four shared wheel stacks at the
/// corners (parts 1-4, spinning around their own centre), and a radar turret
/// mounted on the roof at offset_z=6 (part 5, independent yaw).
fn build_car_rig() -> Rig {
  let body = build_car_body()
  let wheel = build_wheel()
  let radar = build_radar()
  Rig::new(
    FixedArray::from_array([
      RigPart::new(body, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(wheel, 0, -8.5, -7.2, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(wheel, 0, 8.5, -7.2, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(wheel, 0, -8.5, 7.2, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(wheel, 0, 8.5, 7.2, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(radar, 0, 0.0, 1.2, 6.0, 0.0, 0.0, 0.0),
    ]),
  )
}
