///|
/// Compact metallic-roughness material for slice-stack PBR. The existing
/// StackMaterial path remains unchanged; this is an opt-in shading model.
pub struct StackPbrMaterial {
  metallic : Double
  roughness : Double
  coat : Double
  coat_roughness : Double
  ibl : Double
}

///|
pub fn StackPbrMaterial::new(
  metallic : Double,
  roughness : Double,
  coat : Double,
  coat_roughness : Double,
) -> StackPbrMaterial {
  {
    metallic: pbr_clamp01(metallic),
    roughness: pbr_clamp01(roughness),
    coat: pbr_clamp01(coat),
    coat_roughness: pbr_clamp01(coat_roughness),
    ibl: 0.0,
  }
}

///|
pub fn StackPbrMaterial::none() -> StackPbrMaterial {
  StackPbrMaterial::new(0.0, 0.55, 0.0, 0.12)
}

///|
pub fn StackPbrMaterial::with_ibl(
  self : StackPbrMaterial,
  intensity : Double,
) -> StackPbrMaterial {
  { ..self, ibl: pbr_clamp01(intensity), }
}

///|
fn pbr_clamp01(value : Double) -> Double {
  if value < 0.0 {
    0.0
  } else if value > 1.0 {
    1.0
  } else {
    value
  }
}

///|
fn pbr_normalize(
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
fn pbr_ggx(n_dot_h : Double, roughness : Double) -> Double {
  let r = if roughness < 0.001 { 0.001 } else { roughness }
  let a = r * r
  let a2 = a * a
  let d = n_dot_h * n_dot_h * (a2 - 1.0) + 1.0
  a2 / (3.141592653589793 * d * d)
}

///|
fn pbr_smith(n_dot_v : Double, n_dot_l : Double, roughness : Double) -> Double {
  let r = if roughness < 0.001 { 0.001 } else { roughness }
  let k = (r + 1.0) * (r + 1.0) / 8.0
  let gv = n_dot_v / (n_dot_v * (1.0 - k) + k)
  let gl = n_dot_l / (n_dot_l * (1.0 - k) + k)
  gv * gl
}

///|
fn pbr_fresnel(f0 : Double, cos_theta : Double) -> Double {
  let c = if cos_theta < 0.0 {
    0.0
  } else if cos_theta > 1.0 {
    1.0
  } else {
    cos_theta
  }
  f0 + (1.0 - f0) * (1.0 - c) * (1.0 - c) * (1.0 - c) * (1.0 - c) * (1.0 - c)
}

///|
fn pbr_ibl_glint(
  nx : Double,
  ny : Double,
  nz : Double,
  vx : Double,
  vy : Double,
  vz : Double,
  roughness : Double,
) -> (Double, Double, Double) {
  let n_dot_v = nx * vx + ny * vy + nz * vz
  let rx = 2.0 * nx * n_dot_v - vx
  let ry = 2.0 * ny * n_dot_v - vy
  let rz = 2.0 * nz * n_dot_v - vz
  let exponent = 256.0 - roughness * 248.0
  let directions : FixedArray[(Double, Double, Double)] = FixedArray::from_array([
      (0.35, 0.75, 0.56),
      (-0.62, 0.28, 0.73),
      (0.12, -0.68, 0.72),
    ],
  )
  let mut out_r = 0.0
  let mut out_g = 0.0
  let mut out_b = 0.0
  for i in 0..<directions.length() {
    let (dx, dy, dz) = directions[i]
    let dot = rx * dx + ry * dy + rz * dz
    if dot > 0.0 {
      let glint = @math.pow(dot, exponent)
      if i == 0 {
        out_r += glint
        out_g += glint * 0.86
        out_b += glint * 0.62
      } else if i == 1 {
        out_r += glint * 0.45
        out_g += glint * 0.72
        out_b += glint
      } else {
        out_r += glint * 0.9
        out_g += glint * 0.95
        out_b += glint
      }
    }
  }
  (out_r, out_g, out_b)
}

///|
/// Evaluate a metallic-roughness BRDF plus an optional dielectric coat lobe.
/// Returns linear RGB scaled to 0..255; alpha is handled by the caller.
pub fn pbr_shade_rgb(
  base : Int32,
  nx : Double,
  ny : Double,
  nz : Double,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  view_x : Double,
  view_y : Double,
  view_z : Double,
  material : StackPbrMaterial,
  ambient : Double,
) -> (Int32, Int32, Int32) {
  let (nx, ny, nz) = pbr_normalize(nx, ny, nz)
  let (lx, ly, lz) = pbr_normalize(light_x, light_y, light_z)
  let (vx, vy, vz) = pbr_normalize(view_x, view_y, view_z)
  let n_dot_l = nx * lx + ny * ly + nz * lz
  let n_dot_v = nx * vx + ny * vy + nz * vz
  let br = red_of(base).to_double() / 255.0
  let bg = green_of(base).to_double() / 255.0
  let bb = blue_of(base).to_double() / 255.0
  let mut out_r = br * ambient
  let mut out_g = bg * ambient
  let mut out_b = bb * ambient
  if n_dot_l > 0.0 && n_dot_v > 0.0 {
    let hx = lx + vx
    let hy = ly + vy
    let hz = lz + vz
    let (hx, hy, hz) = pbr_normalize(hx, hy, hz)
    let n_dot_h = nx * hx + ny * hy + nz * hz
    let v_dot_h = vx * hx + vy * hy + vz * hz
    let d = pbr_ggx(n_dot_h, material.roughness)
    let g = pbr_smith(n_dot_v, n_dot_l, material.roughness)
    let f0 = 0.04 * (1.0 - material.metallic)
    let f = pbr_fresnel(f0, v_dot_h)
    let spec = d * g * f / (4.0 * n_dot_v * n_dot_l + 0.000001)
    let diffuse = (1.0 - material.metallic) * (1.0 - f) / 3.141592653589793
    out_r += (br * diffuse + spec * (f0 + (br - f0) * material.metallic)) *
      n_dot_l
    out_g += (bg * diffuse + spec * (f0 + (bg - f0) * material.metallic)) *
      n_dot_l
    out_b += (bb * diffuse + spec * (f0 + (bb - f0) * material.metallic)) *
      n_dot_l
    if material.coat > 0.0 {
      let coat_d = pbr_ggx(n_dot_h, material.coat_roughness)
      let coat_g = pbr_smith(n_dot_v, n_dot_l, material.coat_roughness)
      let coat_f = pbr_fresnel(0.04, v_dot_h)
      let coat = coat_d * coat_g * coat_f / (4.0 * n_dot_v * n_dot_l + 0.000001)
      out_r += coat * material.coat * n_dot_l
      out_g += coat * material.coat * n_dot_l
      out_b += coat * material.coat * n_dot_l
    }
  }
  if material.ibl > 0.0 && n_dot_v > 0.0 {
    let (glint_r, glint_g, glint_b) = pbr_ibl_glint(
      nx,
      ny,
      nz,
      vx,
      vy,
      vz,
      material.roughness,
    )
    out_r += glint_r * material.ibl
    out_g += glint_g * material.ibl
    out_b += glint_b * material.ibl
  }
  (
    round_int(pbr_clamp01(out_r) * 255.0),
    round_int(pbr_clamp01(out_g) * 255.0),
    round_int(pbr_clamp01(out_b) * 255.0),
  )
}

///|
pub fn pbr_shade(
  base : Int32,
  nx : Double,
  ny : Double,
  nz : Double,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  view_x : Double,
  view_y : Double,
  view_z : Double,
  material : StackPbrMaterial,
  ambient : Double,
) -> Int32 {
  let (r, g, b) = pbr_shade_rgb(
    base, nx, ny, nz, light_x, light_y, light_z, view_x, view_y, view_z, material,
    ambient,
  )
  rgba(r, g, b, alpha_of(base))
}
