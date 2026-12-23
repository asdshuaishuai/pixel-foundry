///|
/// Small deterministic hash for pixel-art surface patterns (0..1).
fn showcase_hash(a : Int32, b : Int32, c : Int32) -> Double {
  // 16-bit xor-shift-multiply mix: avoids the linear lattice of a plain LCG
  let mut h = (a * 25173 + b * 13849 + c * 40503 + 7) & 65535
  h = ((h ^ (h >> 7)) * 1731 + 12345) & 65535
  h = ((h ^ (h >> 5)) * 25717 + 97) & 65535
  h = h ^ (h >> 3)
  (h & 65535).to_double() / 65535.0
}

///|
/// Mark every opaque voxel of a stack as self-emissive (used for suns, stars,
/// lantern glass and glowing windows).
fn showcase_emissive_all(stack : SliceStack, strength : Int32) -> Unit {
  for z in 0..<stack.count {
    for y in 0..<stack.height {
      for x in 0..<stack.width {
        if alpha_of(stack.get(z, x, y)) != 0 {
          stack.set_emissive(z, x, y, strength)
        }
      }
    }
  }
}

///|
/// Mark voxels matching a colour as self-emissive (e.g. dark base palette
/// windows lit from inside).
fn showcase_emissive_color(
  stack : SliceStack,
  color : Int32,
  strength : Int32,
) -> Unit {
  for z in 0..<stack.count {
    for y in 0..<stack.height {
      for x in 0..<stack.width {
        if stack.get(z, x, y) == color {
          stack.set_emissive(z, x, y, strength)
        }
      }
    }
  }
}

///|
/// Build a pixel-art sphere out of sprite slices: each z layer is a horizontal
/// circle sprite, assembled by `stack_from_slice_sprites`, then given a normal
/// map from occupancy. `style`: 0 smooth/ceramic, 1 banded metal, 2 dielectric
/// glint, 3 banded gas giant with a spot, 4 earth/planet, 5 speckled rock.
fn build_sprite_sphere(
  size : Int32,
  count : Int32,
  p0 : Int32,
  p1 : Int32,
  p2 : Int32,
  p3 : Int32,
  style : Int32,
) -> SliceStack {
  let layers : Array[Sprite2D] = []
  let c = size / 2
  let cf = c.to_double()
  let rf = (size - 1).to_double() * 0.5
  for z in 0..<count {
    let s = Surface::new(size, size)
    let t = (z.to_double() + 0.5) / count.to_double()
    let dz = t * 2.0 - 1.0
    let rr = rf * (1.0 - dz * dz).sqrt()
    let rr2 = rr * rr
    for y in 0..<size {
      let dyf = y.to_double() - cf
      for x in 0..<size {
        let dxf = x.to_double() - cf
        if dxf * dxf + dyf * dyf <= rr2 + 0.2 {
          let mut col = mix(p0, p1, 0.35 + 0.45 * t)
          if style == 1 {
            let stripe = (y + z / 3) % 4
            if stripe == 0 {
              col = mix(col, p2, 0.55)
            } else if stripe == 2 {
              col = mix(col, p0, 0.35)
            }
          } else if style == 2 {
            if dxf + dyf < -rr * 0.55 {
              col = mix(p1, p2, 0.72)
            } else if dxf * dxf + dyf * dyf > rr2 * 0.72 {
              col = mix(col, p0, 0.35)
            }
          } else if style == 3 {
            let band = (t * 8.5).to_int() % 4
            let base = if band == 0 {
              mix(p0, p1, 0.55)
            } else if band == 1 {
              mix(p1, p2, 0.55)
            } else if band == 2 {
              mix(p1, p3, 0.4)
            } else {
              mix(p1, p0, 0.25)
            }
            col = base
            if t > 0.42 &&
              t < 0.62 &&
              dxf > 1.0 &&
              dxf < 4.5 &&
              dyf > 0.5 &&
              dyf < 3.5 {
              col = p3
            }
          } else if style == 4 {
            let h = showcase_hash(x + z * 5, y, z)
            if t < 0.12 || t > 0.9 {
              col = p3
            } else if h > 0.64 {
              col = mix(p2, p3, 0.2)
            } else if h < 0.18 {
              col = mix(p1, p0, 0.35)
            } else {
              col = p1
            }
          } else if style == 5 {
            let h = showcase_hash(x * 3, y * 5, z * 7)
            col = if h > 0.7 {
              mix(p1, p2, 0.5)
            } else if h < 0.25 {
              mix(p1, p0, 0.4)
            } else {
              mix(p0, p1, 0.6)
            }
          }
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
/// Build a pixel-art torus (donut) from annular sprite slices.
fn build_sprite_torus(
  size : Int32,
  count : Int32,
  major_r : Double,
  minor_r : Double,
  p0 : Int32,
  p1 : Int32,
  p2 : Int32,
  p3 : Int32,
) -> SliceStack {
  let layers : Array[Sprite2D] = []
  let c = size / 2
  let cf = c.to_double()
  for z in 0..<count {
    let s = Surface::new(size, size)
    let t = (z.to_double() + 0.5) / count.to_double()
    let dz = t * 2.0 - 1.0
    let tube = minor_r * (1.0 - dz * dz).sqrt()
    let inner = major_r - tube
    let outer = major_r + tube
    let inner2 = if inner < 0.0 { 0.0 } else { inner * inner }
    let outer2 = outer * outer
    for y in 0..<size {
      let dyf = y.to_double() - cf
      for x in 0..<size {
        let dxf = x.to_double() - cf
        let d2 = dxf * dxf + dyf * dyf
        if d2 >= inner2 && d2 <= outer2 {
          let d = d2.sqrt()
          let seg = (x * 3 + y * 5 + z * 2) / 3 % 4
          let mut col = mix(p0, p1, 0.35 + 0.45 * t)
          if seg == 0 {
            col = mix(col, p2, 0.55)
          } else if seg == 2 {
            col = mix(col, p0, 0.35)
          }
          if d > outer - 1.2 && t > 0.55 {
            col = mix(col, p3, 0.55)
          }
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
/// Build a fluted classical column slab stack with slightly wider cap slices.
fn build_sprite_column(
  size : Int32,
  count : Int32,
  p0 : Int32,
  p1 : Int32,
  p2 : Int32,
  p3 : Int32,
) -> SliceStack {
  let layers : Array[Sprite2D] = []
  let c = size / 2
  let cf = c.to_double()
  let rf = (size - 1).to_double() * 0.5
  for z in 0..<count {
    let s = Surface::new(size, size)
    let cap = z == 0 || z == count - 1
    let rr = if cap { rf } else { rf - 1.0 }
    let rr2 = rr * rr
    for y in 0..<size {
      let dyf = y.to_double() - cf
      for x in 0..<size {
        let dxf = x.to_double() - cf
        if dxf * dxf + dyf * dyf <= rr2 + 0.2 {
          let flute = x * 4 / size % 3
          let mut col = if flute == 0 {
            mix(p1, p0, 0.45)
          } else if flute == 1 {
            mix(p1, p2, 0.35)
          } else {
            p1
          }
          if cap {
            col = mix(col, p2, 0.35)
          }
          if z == count - 1 && dxf + dyf < -rr * 0.4 {
            col = mix(col, p3, 0.5)
          }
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
/// Build a bevelled box/plinth out of rectangular sprite slices. The top slice
/// gets a subtle grid/dither highlight; sides use darker gradient slices.
fn build_sprite_box(
  w : Int32,
  h : Int32,
  count : Int32,
  p0 : Int32,
  p1 : Int32,
  p2 : Int32,
  p3 : Int32,
) -> SliceStack {
  let layers : Array[Sprite2D] = []
  for z in 0..<count {
    let s = Surface::new(w, h)
    let t = (z.to_double() + 0.5) / count.to_double()
    let top = z == count - 1
    let base = if top { mix(p1, p2, 0.34) } else { mix(p0, p1, 0.2 + 0.45 * t) }
    for y in 1..<(h - 1) {
      for x in 1..<(w - 1) {
        let mut col = base
        let edge = x == 1 || y == 1 || x == w - 2 || y == h - 2
        if edge {
          col = if top { mix(p2, p3, 0.38) } else { mix(p0, p1, 0.32) }
        } else if top {
          if (x + y) % 8 == 0 {
            col = mix(base, p3, 0.2)
          } else if (x - y + 12) % 13 == 0 {
            col = mix(base, p3, 0.13)
          }
        }
        s.set_pixel(x, y, col)
      }
    }
    // cut the four corners for a beveled plinth silhouette
    layers.push(Sprite2D::from_surface(s))
  }
  let st = stack_from_slice_sprites(FixedArray::from_array(layers))
  st.build_normals()
  st
}

///|
/// Layered translucent ellipse glow (pixel-art bloom): three concentric ellipses
/// with increasing alpha toward the centre. Works with normal alpha blending
/// over any background; callers pass rx=ry for round halos.
fn draw_pixel_glow(
  surface : Surface,
  cx : Int32,
  cy : Int32,
  rx : Double,
  ry : Double,
  color : Int32,
  alpha : Int32,
) -> Unit {
  if alpha <= 0 || rx <= 0.0 || ry <= 0.0 {
    return
  }
  let layers = 6
  let per = round_int(alpha.to_double() / layers.to_double() * 1.25)
  if per <= 0 {
    return
  }
  let mut i = layers
  while i >= 1 {
    let f = i.to_double() / layers.to_double()
    draw_ellipse(
      surface,
      cx,
      cy,
      round_int(rx * f),
      round_int(ry * f),
      with_alpha(color, per),
      true,
    )
    i -= 1
  }
}

///|
/// Horizontal scanline split helper: fill a horizontal band with a gradient
/// between two colours.
fn fill_vgrad(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  top : Int32,
  bottom : Int32,
) -> Unit {
  if h <= 0 {
    return
  }
  for yy in 0..<h {
    let t = if h > 1 { yy.to_double() / (h - 1).to_double() } else { 0.0 }
    surface.fill_rect(x, y + yy, w, 1, mix(top, bottom, t))
  }
}
