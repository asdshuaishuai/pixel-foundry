///|
/// Render a slice stack with the classic sprite-stacking loop, inverse-mapped
/// per screen pixel (watertight, nearest-neighbour):
///   rotate each slice around its symmetric centre, squash vertically,
///   lift it by round(z * spacing * scale), draw bottom to top.
///
/// `cx, cy` is the ground-contact centre in surface pixels (continuous floats;
/// motion stays smooth because snapping happens per output pixel);
/// `yaw` in radians; `squash` is camera pitch (1 = straight down, ~0.75 is
/// a pleasant top-down angle); `spacing` is art-pixel raise per slice;
/// `scale` is the integer pixel size; `sway_x`/`sway_phase` add optional
/// per-slice horizontal sway growing with z^2 (anchored at z = 0).

///|
fn shade_stack_voxel(
  color : Int32,
  index : Int32,
  normals : FixedArray[Int32]?,
  emissive : FixedArray[Int32]?,
  cos : Double,
  sin : Double,
  nlx : Double,
  nly : Double,
  nlz : Double,
  hx : Double,
  hy : Double,
  hz : Double,
  ambient : Double,
  spec : Double,
  shininess : Double,
  rim : Double,
  bands : Int32,
  shading : StackShading,
) -> Int32 {
  let source_alpha = alpha_of(color)
  let em = match emissive {
    Some(a) => a[index]
    None => 0
  }
  let packed = match normals {
    Some(a) => a[index]
    None => 0
  }
  let mut nxv = 0.0
  let mut nyv = 0.0
  let mut nzv = 1.0
  if packed != 0 {
    nxv = (((packed >> 16) & 0xFF) - 127).to_double() / 127.0
    nyv = (((packed >> 8) & 0xFF) - 127).to_double() / 127.0
    nzv = ((packed & 0xFF) - 127).to_double() / 127.0
  }
  let wx = nxv * cos - nyv * sin
  let wy = nxv * sin + nyv * cos
  match shading.pbr {
    Some(mat) => {
      let (r, g, b) = pbr_shade_rgb(
        color, wx, wy, nzv, nlx, nly, nlz, 0.0, 0.0, 1.0, mat, ambient,
      )
      let mut out_r = r.to_double()
      let mut out_g = g.to_double()
      let mut out_b = b.to_double()
      if em > 0 {
        let ek = em.to_double() / 255.0
        out_r = out_r + (red_of(color).to_double() - out_r) * ek
        out_g = out_g + (green_of(color).to_double() - out_g) * ek
        out_b = out_b + (blue_of(color).to_double() - out_b) * ek
      }
      rgba(round_int(out_r), round_int(out_g), round_int(out_b), source_alpha)
    }
    None => {
      let dot = wx * nlx + wy * nly + nzv * nlz
      let t = if dot < 0.0 { 0.0 } else if dot > 1.0 { 1.0 } else { dot }
      let mut t_used = t
      if bands > 1 {
        t_used = @math.floor(t * bands.to_double()) / bands.to_double()
      }
      let mut f = ambient + (1.0 - ambient) * t_used
      let mut add_white = 0.0
      if spec > 0.0 {
        let mut hd = wx * hx + wy * hy + nzv * hz
        if hd < 0.0 {
          hd = 0.0
        } else if hd > 1.0 {
          hd = 1.0
        }
        add_white += spec * @math.pow(hd, shininess)
      }
      if rim > 0.0 {
        let side = 1.0 - (if nzv < 0.0 { -nzv } else { nzv })
        add_white += rim * side * (1.0 - t_used) * 0.5
      }
      if em > 0 {
        let ek = em.to_double() / 255.0
        f = f + (1.0 - f) * ek
      }
      rgba(
        stack_byte(red_of(color).to_double() * f + 255.0 * add_white),
        stack_byte(green_of(color).to_double() * f + 255.0 * add_white),
        stack_byte(blue_of(color).to_double() * f + 255.0 * add_white),
        source_alpha,
      )
    }
  }
}

///|
fn draw_stack_pass(
  surface : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
  reveal : Double,
  reveal_blend : Double,
  reveal_on : Bool,
  shading : StackShading,
) -> Unit {
  let w = stack.width
  let h = stack.height
  let n = stack.count
  if w <= 0 || h <= 0 || n <= 0 {
    return
  }
  let light_on = shading.light_on
  let lx = shading.lx
  let ly = shading.ly
  let lz = shading.lz
  let ambient = shading.ambient
  let spec = shading.spec
  let shininess = shading.shininess
  let rim = shading.rim
  let bands = shading.bands
  let sq = if squash < 0.05 { 0.05 } else { squash }
  let sc = if scale < 1 { 1 } else { scale }
  let scf = sc.to_double()
  let cos = @math.cos(yaw)
  let sin = @math.sin(yaw)
  let acos = if cos < 0.0 { -cos } else { cos }
  let asin = if sin < 0.0 { -sin } else { sin }
  let half_w = (w - 1).to_double() * 0.5
  let half_h = (h - 1).to_double() * 0.5
  let ex = (acos * half_w + asin * half_h) * scf
  let ey = (asin * half_w + acos * half_h) * scf * sq
  let inv_sq = 1.0 / sq
  let inv_sc = 1.0 / scf
  let zc = (n - 1).to_double() * 0.5
  let sin_p = if pitch != 0.0 { @math.sin(pitch) } else { 0.0 }
  let sin_r = if roll != 0.0 { @math.sin(roll) } else { 0.0 }
  let tilt_on = sin_p != 0.0 || sin_r != 0.0
  let mut nlx = 0.0
  let mut nly = 0.0
  let mut nlz = 1.0
  if light_on {
    let ll = (lx * lx + ly * ly + lz * lz).sqrt()
    if ll > 0.000001 {
      nlx = lx / ll
      nly = ly / ll
      nlz = lz / ll
    }
  }
  let mut hx = 0.0
  let mut hy = 0.0
  let mut hz = 1.0
  if light_on && spec > 0.0 {
    let hlen = (nlx * nlx + nly * nly + (nlz + 1.0) * (nlz + 1.0)).sqrt()
    if hlen > 0.000001 {
      hx = nlx / hlen
      hy = nly / hlen
      hz = (nlz + 1.0) / hlen
    }
  }
  let pixels = surface.pixels
  let surface_w = surface.width
  let clip_x0 = surface.clip_x
  let clip_y0 = surface.clip_y
  let clip_x1 = surface.clip_x + surface.clip_w
  let clip_y1 = surface.clip_y + surface.clip_h
  let normals = stack.normals
  let emissive = stack.emissive
  let cache_on = light_on && sc > 1
  let cache_size = if cache_on { w * h * n } else { 0 }
  let shaded = FixedArray::make(cache_size, 0)
  let shaded_valid = FixedArray::make(cache_size, false)
  let mut z = 0
  while z < n {
    let mut lift = round_int(z.to_double() * spacing * scf)
    if reveal_on {
      let prog = (reveal - z.to_double()) / reveal_blend
      if prog <= 0.0 {
        z += 1
        continue
      }
      let e = if prog > 1.0 { 1.0 } else { prog }
      let ease = 1.0 - (1.0 - e) * (1.0 - e) * (1.0 - e)
      lift = round_int(z.to_double() * spacing * scf * ease)
    }
    let zt = if n > 1 { z.to_double() / (n - 1).to_double() } else { 0.0 }
    let sway = if sway_x != 0.0 {
      sway_x * @math.sin(sway_phase - z.to_double() * 0.55) * zt * zt * scf
    } else {
      0.0
    }
    let mut tilt_x = 0.0
    let mut tilt_y = 0.0
    if tilt_on {
      let dz = z.to_double() - zc
      let lox = dz * sin_r
      let loy = dz * sin_p
      tilt_x = (lox * cos - loy * sin) * scf
      tilt_y = (lox * sin + loy * cos) * scf * sq
    }
    let ccx = cx + sway + tilt_x
    let ccy = cy - lift.to_double() + tilt_y
    let px0 = @math.floor(ccx - ex).to_int()
    let px1 = @math.ceil(ccx + ex).to_int()
    let mut py = @math.floor(ccy - ey).to_int()
    let mut py1 = @math.ceil(ccy + ey).to_int()
    if py < clip_y0 {
      py = clip_y0
    }
    if py1 >= clip_y1 {
      py1 = clip_y1 - 1
    }
    let mut px_start = px0
    let mut px_end = px1
    if px_start < clip_x0 {
      px_start = clip_x0
    }
    if px_end >= clip_x1 {
      px_end = clip_x1 - 1
    }
    while py <= py1 {
      let dy = (py.to_double() - ccy) * inv_sq
      let mut px = px_start
      while px <= px_end {
        let dx = px.to_double() - ccx
        let local_x = (dx * cos + dy * sin) * inv_sc
        let local_y = (-dx * sin + dy * cos) * inv_sc
        let sx = round_int(local_x + half_w)
        let sy = round_int(local_y + half_h)
        if sx >= 0 && sx < w && sy >= 0 && sy < h {
          let idx = (z * h + sy) * w + sx
          let c = stack.data[idx]
          let source_alpha = alpha_of(c)
          if source_alpha != 0 {
            let mut out = c
            if light_on {
              let mut cached = false
              if cache_on && shaded_valid[idx] {
                out = shaded[idx]
                cached = true
              }
              if !cached {
                out = shade_stack_voxel(
                  c, idx, normals, emissive, cos, sin, nlx, nly, nlz, hx, hy, hz,
                  ambient, spec, shininess, rim, bands, shading,
                )
                if cache_on {
                  shaded[idx] = out
                  shaded_valid[idx] = true
                }
              }
            }
            let dst = py * surface_w + px
            pixels[dst] = if source_alpha == 255 {
              out
            } else {
              blend(out, pixels[dst])
            }
          }
        }
        px += 1
      }
      py += 1
    }
    z += 1
  }
}

///|
/// Render a slice stack (see `draw_stack_pass`); see `draw_stack_reveal` for
/// the bottom-to-top slice-bloom entrance.
pub fn draw_stack(
  surface : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
) -> Unit {
  draw_stack_pass(
    surface,
    stack,
    cx,
    cy,
    yaw,
    squash,
    spacing,
    scale,
    sway_x,
    sway_phase,
    0.0,
    0.0,
    0.0,
    1.0,
    false,
    StackShading::none(),
  )
}

///|
/// Draw a stack with per-slice pitch/roll tilt: the top of the stack leans
/// relative to its centre (zCenter = (count-1)/2). `pitch` tilts around the
/// local lateral axis (body-direction offset `(z-zc)*sin(pitch)`), `roll`
/// tilts around the local longitudinal axis (across offset `(z-zc)*sin(roll)`).
/// Offsets are in art pixels, rotated by `yaw` and scaled by `scale`, so the
/// whole stack reads as a tilting 3D body instead of a flat vertical lift.
pub fn draw_stack_tilt(
  surface : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
) -> Unit {
  draw_stack_pass(
    surface,
    stack,
    cx,
    cy,
    yaw,
    squash,
    spacing,
    scale,
    sway_x,
    sway_phase,
    pitch,
    roll,
    0.0,
    1.0,
    false,
    StackShading::none(),
  )
}

///|
/// Slice-bloom entrance: slices appear bottom-to-top as `reveal` sweeps from
/// 0 to count + blend. Each slice grows into its lift with a cubic ease-out
/// over `blend` slices of reveal progress, anchored at the ground (z = 0).
/// No opacity fade: the stack grows out of the ground like the sprite-stacking
/// skill recommends. Pass reveal >= count + blend for the settled stack.
pub fn draw_stack_reveal(
  surface : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  reveal : Double,
  blend : Double,
) -> Unit {
  let b = if blend <= 0.05 { 0.05 } else { blend }
  draw_stack_pass(
    surface,
    stack,
    cx,
    cy,
    yaw,
    squash,
    spacing,
    scale,
    sway_x,
    sway_phase,
    0.0,
    0.0,
    reveal,
    b,
    true,
    StackShading::none(),
  )
}

///|
/// Directionally lit stack render: uses the stack's normal map (call
/// `build_normals` first) and optional emissive map. Stack normals rotate with
/// `yaw`; the light direction is fixed in world space. `light.ambient` is the
/// unlit floor (0..1); lit surfaces range from ambient to the authored colour.
pub fn draw_stack_lit(
  surface : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  light : StackLight,
) -> Unit {
  draw_stack_pass(
    surface,
    stack,
    cx,
    cy,
    yaw,
    squash,
    spacing,
    scale,
    sway_x,
    sway_phase,
    0.0,
    0.0,
    0.0,
    1.0,
    false,
    StackShading::from_light(light),
  )
}
