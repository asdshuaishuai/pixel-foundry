///|
fn draw_stack_transmittance_atlas(
  surface : Surface,
  stack : SliceStack,
  atlas : SliceTransmittanceAtlas,
  prelude : TransPrelude,
  light : StackLight,
  material : StackPbrMaterial,
  settings : StackTransmittanceSettings,
) -> Unit {
  let w = stack.width
  let h = stack.height
  let n = stack.count
  let centers_x = prelude.centers_x
  let centers_y = prelude.centers_y
  let active = prelude.active
  let cos = prelude.cos
  let sin = prelude.sin
  let inv_sq = prelude.inv_sq
  let inv_sc = prelude.inv_sc
  let half_w = prelude.half_w
  let half_h = prelude.half_h
  let min_x = prelude.min_x
  let min_y = prelude.min_y
  let max_x = prelude.max_x
  let max_y = prelude.max_y
  let pixels = surface.pixels
  let surface_w = surface.width
  let normals = stack.normals
  let emissive = stack.emissive
  let soft_shadow = if settings.soft_shadow > 0.0 {
    Some(build_slice_soft_shadow(atlas, 2))
  } else {
    None
  }
  let samples = settings.area_samples
  let area_directions = FixedArray::make(samples * 3, 0.0)
  for i in 0..<samples {
    let (lx, ly, lz) = trans_area_direction(
      atlas.basis,
      i,
      samples,
      settings.area_radius,
    )
    area_directions[i * 3] = lx
    area_directions[i * 3 + 1] = ly
    area_directions[i * 3 + 2] = lz
  }
  let shaded = FixedArray::make(w * h * n, 0)
  for z in 0..<n {
    if !active[z] {
      continue
    }
    for y in 0..<h {
      for x in 0..<w {
        let index = (z * h + y) * w + x
        let color = stack.data[index]
        let source_alpha = alpha_of(color)
        if source_alpha == 0 {
          continue
        }
        let packed = match normals {
          Some(a) => a[index]
          None => 0
        }
        let mut nx = 0.0
        let mut ny = 0.0
        let mut nz = 1.0
        if packed != 0 {
          nx = (((packed >> 16) & 0xFF) - 127).to_double() / 127.0
          ny = (((packed >> 8) & 0xFF) - 127).to_double() / 127.0
          nz = ((packed & 0xFF) - 127).to_double() / 127.0
        }
        let wx = nx * cos - ny * sin
        let wy = nx * sin + ny * cos
        let (out_r, out_g, out_b) = trans_shade_rgb(
          color, wx, wy, nz, z, x, y, atlas, soft_shadow, light, material, settings,
          area_directions,
        )
        let mut shaded_r = out_r.to_double()
        let mut shaded_g = out_g.to_double()
        let mut shaded_b = out_b.to_double()
        let em = match emissive {
          Some(a) => a[index]
          None => 0
        }
        if em > 0 {
          let ek = em.to_double() / 255.0
          shaded_r += (red_of(color).to_double() - shaded_r) * ek
          shaded_g += (green_of(color).to_double() - shaded_g) * ek
          shaded_b += (blue_of(color).to_double() - shaded_b) * ek
        }
        shaded[index] = rgba(
          round_int(shaded_r),
          round_int(shaded_g),
          round_int(shaded_b),
          source_alpha,
        )
      }
    }
  }
  for py in min_y..<=max_y {
    for px in min_x..<=max_x {
      let mut transmittance = 1.0
      let mut acc_r = 0.0
      let mut acc_g = 0.0
      let mut acc_b = 0.0
      let mut z = n - 1
      while z >= 0 {
        if active[z] {
          let dx = px.to_double() - centers_x[z]
          let dy = (py.to_double() - centers_y[z]) * inv_sq
          let local_x = (dx * cos + dy * sin) * inv_sc
          let local_y = (-dx * sin + dy * cos) * inv_sc
          let sx = round_int(local_x + half_w)
          let sy = round_int(local_y + half_h)
          if sx >= 0 && sx < w && sy >= 0 && sy < h {
            let index = (z * h + sy) * w + sx
            let color = shaded[index]
            let source_alpha = alpha_of(color)
            if source_alpha != 0 {
              let alpha = source_alpha.to_double() / 255.0
              let weight = transmittance * alpha
              acc_r += red_of(color).to_double() / 255.0 * weight
              acc_g += green_of(color).to_double() / 255.0 * weight
              acc_b += blue_of(color).to_double() / 255.0 * weight
              transmittance *= 1.0 - alpha
              if transmittance <= 0.0001 {
                transmittance = 0.0
                break
              }
            }
          }
        }
        z -= 1
      }
      if transmittance < 0.999999 {
        let dst = py * surface_w + px
        pixels[dst] = trans_composite_premultiplied(
          pixels[dst],
          acc_r,
          acc_g,
          acc_b,
          transmittance,
        )
      }
    }
  }
}
