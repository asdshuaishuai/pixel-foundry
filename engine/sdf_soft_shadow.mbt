///|
/// Low-resolution, screen-independent soft shadow projected from a slice
/// transmittance atlas. Values are 0..255 shadow intensity.
pub struct SliceSoftShadow {
  width : Int32
  height : Int32
  data : FixedArray[Int32]
  min_u : Double
  min_v : Double
  scale_u : Double
  scale_v : Double
}

///|
fn soft_box_blur(
  input : FixedArray[Int32],
  width : Int32,
  height : Int32,
  radius : Int32,
) -> FixedArray[Int32] {
  let horizontal = FixedArray::make(width * height, 0)
  let output = FixedArray::make(width * height, 0)
  let diameter = radius * 2 + 1
  for y in 0..<height {
    for x in 0..<width {
      let mut sum = 0
      for offset in -radius..<=radius {
        let xx = x + offset
        if xx >= 0 && xx < width {
          sum += input[y * width + xx]
        }
      }
      horizontal[y * width + x] = sum / diameter
    }
  }
  for y in 0..<height {
    for x in 0..<width {
      let mut sum = 0
      for offset in -radius..<=radius {
        let yy = y + offset
        if yy >= 0 && yy < height {
          sum += horizontal[yy * width + x]
        }
      }
      output[y * width + x] = sum / diameter
    }
  }
  output
}

///|
/// Collapse the depth atlas to its maximum occupancy and apply a deterministic
/// separable box blur. This is intentionally lower frequency than the hard
/// transmittance stencil and never allocates screen-sized buffers.
pub fn build_slice_soft_shadow(
  atlas : SliceTransmittanceAtlas,
  radius : Int32,
) -> SliceSoftShadow {
  let base = FixedArray::make(atlas.width * atlas.height, 0)
  for z in 0..<atlas.count {
    for index in 0..<base.length() {
      let value = atlas.data[z * base.length() + index]
      if value > base[index] {
        base[index] = value
      }
    }
  }
  let blur_radius = if radius < 1 { 1 } else if radius > 4 { 4 } else { radius }
  {
    width: atlas.width,
    height: atlas.height,
    data: soft_box_blur(base, atlas.width, atlas.height, blur_radius),
    min_u: atlas.min_u,
    min_v: atlas.min_v,
    scale_u: atlas.scale_u,
    scale_v: atlas.scale_v,
  }
}

///|
pub fn sample_slice_soft_shadow(
  shadow : SliceSoftShadow,
  u : Double,
  v : Double,
) -> Int32 {
  let x = round_int((u - shadow.min_u) * shadow.scale_u)
  let y = round_int((v - shadow.min_v) * shadow.scale_v)
  if x < 0 || y < 0 || x >= shadow.width || y >= shadow.height {
    return 0
  }
  shadow.data[y * shadow.width + x]
}
