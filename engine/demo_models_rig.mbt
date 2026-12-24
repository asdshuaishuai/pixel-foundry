///|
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
/// A vertical tyre stack: slice z is wheel height, y is the circular chord,
/// and x is axle thickness. The wheel therefore stands in the y/z plane like a
/// real car wheel, with its axle running left-to-right along x.
pub fn car_wheel_animate(stack : SliceStack, phase : Double) -> Unit {
  let marker_y = round_int(4.0 + @math.cos(phase) * 2.15)
  let marker_z = round_int(3.0 + @math.sin(phase) * 2.15)
  for z in 0..<stack.count {
    let dz = (z - 3).to_double()
    let adz = if dz < 0.0 { -dz } else { dz }
    for y in 0..<stack.height {
      let dy = (y - 4).to_double()
      let ady = if dy < 0.0 { -dy } else { dy }
      let radius = (dy * dy + dz * dz).sqrt()
      for x in 0..<stack.width {
        if radius > 3.25 {
          stack.set(z, x, y, TRANSPARENT)
          continue
        }
        let sidewall = x == 0 || x == stack.width - 1
        let mut color = if radius > 2.55 {
          if sidewall { mix(c_ink, c_slate, 0.18) } else { mix(c_ink, c_slate, 0.38) }
        } else {
          if sidewall { mix(c_steel, c_slate, 0.42) } else { mix(c_steel, c_slate, 0.22) }
        }
        if radius > 3.02 {
          color = c_ink
        }
        if radius <= 2.45 && (ady < 0.7 || adz < 0.7 || (dy + dz).abs() < 0.75 || (dy - dz).abs() < 0.75) {
          color = c_yellow
        }
        if radius <= 1.10 {
          color = c_orange
        }
        if y == marker_y && z == marker_z {
          color = c_red
        }
        stack.set(z, x, y, color)
      }
    }
  }
}

///|
fn build_wheel() -> SliceStack {
  let stack = SliceStack::new(5, 9, 7)
  car_wheel_animate(stack, 0.0)
  stack.build_normals()
  stack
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
