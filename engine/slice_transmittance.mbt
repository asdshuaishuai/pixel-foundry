///|
/// Orthonormal basis for projecting slice art into light space. `d` points
/// toward the light; `r` and `u` span the plane perpendicular to it.
pub struct SliceLightBasis {
  dx : Double
  dy : Double
  dz : Double
  rx : Double
  ry : Double
  rz : Double
  ux : Double
  uy : Double
  uz : Double
}

///|
/// A depth slice atlas projected from the light side. Each depth plane stores
/// 0..255 occupancy, independent of the destination framebuffer resolution.
pub struct SliceTransmittanceAtlas {
  width : Int32
  height : Int32
  count : Int32
  art_width : Int32
  art_height : Int32
  data : FixedArray[Int32]
  min_u : Double
  min_v : Double
  scale_u : Double
  scale_v : Double
  basis : SliceLightBasis
}

///|
fn trans_clamp01(value : Double) -> Double {
  if value < 0.0 {
    0.0
  } else if value > 1.0 {
    1.0
  } else {
    value
  }
}

///|
fn trans_normalize(
  x : Double,
  y : Double,
  z : Double,
) -> (Double, Double, Double) {
  let length = (x * x + y * y + z * z).sqrt()
  if length <= 0.000001 {
    (0.0, 0.0, 1.0)
  } else {
    (x / length, y / length, z / length)
  }
}

///|
pub fn slice_light_basis(light : StackLight) -> SliceLightBasis {
  let (dx, dy, dz) = trans_normalize(light.x, light.y, light.z)
  let mut rx = -dy
  let mut ry = dx
  let mut rz = 0.0
  let rlen = (rx * rx + ry * ry + rz * rz).sqrt()
  if rlen <= 0.000001 {
    rx = 1.0
    ry = 0.0
    rz = 0.0
  } else {
    rx /= rlen
    ry /= rlen
  }
  let (ux, uy, uz) = trans_normalize(
    dy * rz - dz * ry,
    dz * rx - dx * rz,
    dx * ry - dy * rx,
  )
  { dx, dy, dz, rx, ry, rz, ux, uy, uz, }
}

///|
fn atlas_project(
  basis : SliceLightBasis,
  x : Double,
  y : Double,
  z : Double,
) -> (Double, Double) {
  (
    x * basis.rx + y * basis.ry + z * basis.rz,
    x * basis.ux + y * basis.uy + z * basis.uz,
  )
}

///|
fn atlas_splat(
  atlas : SliceTransmittanceAtlas,
  z : Int32,
  u : Double,
  v : Double,
  alpha : Int32,
) -> Unit {
  if alpha <= 0 {
    return
  }
  let fx = (u - atlas.min_u) * atlas.scale_u
  let fy = (v - atlas.min_v) * atlas.scale_v
  let xx = round_int(fx)
  let yy = round_int(fy)
  if xx < 0 || xx >= atlas.width || yy < 0 || yy >= atlas.height {
    return
  }
  let index = z * atlas.width * atlas.height + yy * atlas.width + xx
  if alpha > atlas.data[index] {
    atlas.data[index] = alpha
  }
}

///|
/// Project every occupied sprite pixel into a light-side depth atlas. The
/// atlas size is explicit and clamped to 16..256, so shadow detail never
/// depends on screen resolution.
pub fn build_slice_transmittance_atlas(
  stack : SliceStack,
  light : StackLight,
  atlas_size : Int32,
) -> SliceTransmittanceAtlas {
  let size = if atlas_size < 16 {
    16
  } else if atlas_size > 256 {
    256
  } else {
    atlas_size
  }
  let empty = {
    width: size,
    height: size,
    count: stack.count,
    art_width: stack.width,
    art_height: stack.height,
    data: FixedArray::make(size * size * stack.count, 0),
    min_u: 0.0,
    min_v: 0.0,
    scale_u: 1.0,
    scale_v: 1.0,
    basis: slice_light_basis(light),
  }
  if stack.width <= 0 || stack.height <= 0 || stack.count <= 0 {
    return empty
  }
  let basis = empty.basis
  let half_w = (stack.width - 1).to_double() * 0.5
  let half_h = (stack.height - 1).to_double() * 0.5
  let half_z = (stack.count - 1).to_double() * 0.5
  let mut min_u = 0.0
  let mut min_v = 0.0
  let mut max_u = 0.0
  let mut max_v = 0.0
  let mut first = true
  for zi in 0..<2 {
    let z = (if zi == 0 { 0.0 } else { (stack.count - 1).to_double() }) - half_z
    for yi in 0..<2 {
      let y = (if yi == 0 { 0.0 } else { (stack.height - 1).to_double() }) -
        half_h
      for xi in 0..<2 {
        let x = (if xi == 0 { 0.0 } else { (stack.width - 1).to_double() }) -
          half_w
        let (u, v) = atlas_project(basis, x, y, z)
        if first {
          min_u = u
          max_u = u
          min_v = v
          max_v = v
          first = false
        } else {
          if u < min_u {
            min_u = u
          }
          if u > max_u {
            max_u = u
          }
          if v < min_v {
            min_v = v
          }
          if v > max_v {
            max_v = v
          }
        }
      }
    }
  }
  let span_u = if max_u - min_u < 0.001 { 1.0 } else { max_u - min_u }
  let span_v = if max_v - min_v < 0.001 { 1.0 } else { max_v - min_v }
  let atlas = {
    ..empty,
    min_u: min_u - 1.0,
    min_v: min_v - 1.0,
    scale_u: (size - 1).to_double() / (span_u + 2.0),
    scale_v: (size - 1).to_double() / (span_v + 2.0),
  }
  for z in 0..<stack.count {
    for y in 0..<stack.height {
      for x in 0..<stack.width {
        let alpha = alpha_of(
          stack.data[(z * stack.height + y) * stack.width + x],
        )
        if alpha == 0 {
          continue
        }
        let (u, v) = atlas_project(
          basis,
          x.to_double() - half_w,
          y.to_double() - half_h,
          z.to_double() - half_z,
        )
        atlas_splat(atlas, z, u, v, alpha)
      }
    }
  }
  atlas
}

///|
fn atlas_sample(
  atlas : SliceTransmittanceAtlas,
  z : Int32,
  u : Double,
  v : Double,
) -> Int32 {
  if z < 0 || z >= atlas.count {
    return 0
  }
  let fx = (u - atlas.min_u) * atlas.scale_u
  let fy = (v - atlas.min_v) * atlas.scale_v
  let xx = round_int(fx)
  let yy = round_int(fy)
  if xx < 0 || xx >= atlas.width || yy < 0 || yy >= atlas.height {
    return 0
  }
  atlas.data[z * atlas.width * atlas.height + yy * atlas.width + xx]
}

///|
/// Beer-Lambert visibility from one sprite voxel toward the light. Horizontal
/// slice planes are intersected analytically; side-on light has no slice
/// ordering and therefore returns full visibility.
pub fn slice_transmittance_visibility(
  atlas : SliceTransmittanceAtlas,
  z : Int32,
  x : Int32,
  y : Int32,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  absorption : Double,
) -> Double {
  let (dx, dy, dz) = trans_normalize(light_x, light_y, light_z)
  let dz_abs = if dz < 0.0 { -dz } else { dz }
  if dz_abs < 0.001 {
    return 1.0
  }
  let half_w = (atlas.art_width - 1).to_double() * 0.5
  let half_h = (atlas.art_height - 1).to_double() * 0.5
  let half_z = (atlas.count - 1).to_double() * 0.5
  let px = x.to_double() - half_w
  let py = y.to_double() - half_h
  let pz = z.to_double() - half_z
  let step = if dz > 0.0 { 1 } else { -1 }
  let density = trans_clamp01(absorption)
  let mut transmittance = 1.0
  let mut slice = z + step
  while slice >= 0 && slice < atlas.count {
    let distance = (slice.to_double() - z.to_double()) / dz
    if distance <= 0.0 {
      break
    }
    let (u, v) = atlas_project(
      atlas.basis,
      px + dx * distance,
      py + dy * distance,
      pz + dz * distance,
    )
    let alpha = atlas_sample(atlas, slice, u, v)
    transmittance *= 1.0 - alpha.to_double() / 255.0 * density
    if transmittance <= 0.001 {
      return 0.0
    }
    slice += step
  }
  transmittance
}

///|
/// Settings for the opt-in transmittance renderer. Area lights use four or
/// eight fixed disk samples; absorption is the per-slice optical density.
pub struct StackTransmittanceSettings {
  atlas_size : Int32
  area_samples : Int32
  area_radius : Double
  absorption : Double
  soft_shadow : Double
}

///|
pub fn StackTransmittanceSettings::new(
  atlas_size : Int32,
  area_samples : Int32,
  area_radius : Double,
  absorption : Double,
) -> StackTransmittanceSettings {
  {
    atlas_size: if atlas_size < 16 {
      16
    } else if atlas_size > 256 {
      256
    } else {
      atlas_size
    },
    area_samples: if area_samples < 8 {
      4
    } else {
      8
    },
    area_radius: trans_clamp01(area_radius),
    absorption: trans_clamp01(absorption),
    soft_shadow: 0.0,
  }
}

///|
pub fn StackTransmittanceSettings::with_soft_shadow(
  self : StackTransmittanceSettings,
  intensity : Double,
) -> StackTransmittanceSettings {
  { ..self, soft_shadow: trans_clamp01(intensity), }
}

///|
pub fn StackTransmittanceSettings::default() -> StackTransmittanceSettings {
  StackTransmittanceSettings::new(64, 4, 0.22, 0.16)
}
