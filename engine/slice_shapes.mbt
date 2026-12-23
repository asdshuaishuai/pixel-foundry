///|
/// Engine-level slice shape generators (the same sprite-slice workflow used by
/// the native showcase, exposed for the .pxs DSL and external callers).
/// `colors` supplies four palette colours [shadow, base, highlight, bright];
/// missing entries fall back to the last available colour.
fn shape_color(colors : FixedArray[Int32], index : Int32) -> Int32 {
  let n = colors.length()
  if n == 0 {
    return rgb(128, 128, 128)
  } else if index < n {
    colors[index]
  } else {
    colors[n - 1]
  }
}

///|
pub fn slice_sphere(
  size : Int32,
  count : Int32,
  colors : FixedArray[Int32],
  style : Int32,
) -> SliceStack {
  build_sprite_sphere(
    size,
    count,
    shape_color(colors, 0),
    shape_color(colors, 1),
    shape_color(colors, 2),
    shape_color(colors, 3),
    style,
  )
}

///|
pub fn slice_torus(
  size : Int32,
  count : Int32,
  major_r : Double,
  minor_r : Double,
  colors : FixedArray[Int32],
) -> SliceStack {
  build_sprite_torus(
    size,
    count,
    major_r,
    minor_r,
    shape_color(colors, 0),
    shape_color(colors, 1),
    shape_color(colors, 2),
    shape_color(colors, 3),
  )
}

///|
pub fn slice_column(
  size : Int32,
  count : Int32,
  colors : FixedArray[Int32],
) -> SliceStack {
  build_sprite_column(
    size,
    count,
    shape_color(colors, 0),
    shape_color(colors, 1),
    shape_color(colors, 2),
    shape_color(colors, 3),
  )
}

///|
pub fn slice_box(
  w : Int32,
  h : Int32,
  count : Int32,
  colors : FixedArray[Int32],
) -> SliceStack {
  build_sprite_box(
    w,
    h,
    count,
    shape_color(colors, 0),
    shape_color(colors, 1),
    shape_color(colors, 2),
    shape_color(colors, 3),
  )
}

///|
/// A tapering pixel cone built from circular sprite slices (wide base at
/// z=0, narrow tip at the top), with normal map from occupancy.
pub fn slice_cone(
  size : Int32,
  count : Int32,
  colors : FixedArray[Int32],
) -> SliceStack {
  let layers : Array[Sprite2D] = []
  let c = size / 2
  let cf = c.to_double()
  let rf = (size - 1).to_double() * 0.5
  let p0 = shape_color(colors, 0)
  let p1 = shape_color(colors, 1)
  let p2 = shape_color(colors, 2)
  let p3 = shape_color(colors, 3)
  for z in 0..<count {
    let s = Surface::new(size, size)
    let t = (z.to_double() + 0.5) / count.to_double()
    let rr = rf * (1.0 - t * 0.86)
    let rr2 = rr * rr
    for y in 0..<size {
      let dyf = y.to_double() - cf
      for x in 0..<size {
        let dxf = x.to_double() - cf
        if dxf * dxf + dyf * dyf <= rr2 + 0.2 {
          let mut col = mix(p0, p1, 0.3 + 0.5 * t)
          if (y + z / 2) % 4 == 0 {
            col = mix(col, p2, 0.45)
          } else if (x + z) % 5 == 0 && t > 0.5 {
            col = mix(col, p3, 0.25)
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
