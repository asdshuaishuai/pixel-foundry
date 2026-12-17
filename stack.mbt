///|
/// A pseudo-3D sprite built the sprite-stacking way: `count` flat horizontal
/// slices (z = 0 is the ground slice, z = count-1 the top), each `width` x
/// `height` art pixels of 0xAABBGGRR colour (0 = transparent).
pub struct SliceStack {
  width : Int32
  height : Int32
  count : Int32
  data : FixedArray[Int32]
  mut normals : FixedArray[Int32]?
  mut emissive : FixedArray[Int32]?
}

///|
pub fn SliceStack::new(
  width : Int32,
  height : Int32,
  count : Int32,
) -> SliceStack {
  {
    width,
    height,
    count,
    data: FixedArray::make(width * height * count, 0),
    normals: None,
    emissive: None,
  }
}

///|
pub fn SliceStack::set(
  self : SliceStack,
  z : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  if z >= 0 &&
    z < self.count &&
    x >= 0 &&
    x < self.width &&
    y >= 0 &&
    y < self.height {
    self.data[(z * self.height + y) * self.width + x] = color
  }
}

///|
pub fn SliceStack::paint(
  self : SliceStack,
  z : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  if z >= 0 &&
    z < self.count &&
    x >= 0 &&
    x < self.width &&
    y >= 0 &&
    y < self.height {
    let i = (z * self.height + y) * self.width + x
    self.data[i] = blend(color, self.data[i])
  }
}

///|
pub fn SliceStack::get(
  self : SliceStack,
  z : Int32,
  x : Int32,
  y : Int32,
) -> Int32 {
  if z < 0 ||
    z >= self.count ||
    x < 0 ||
    y < 0 ||
    x >= self.width ||
    y >= self.height {
    return TRANSPARENT
  }
  self.data[(z * self.height + y) * self.width + x]
}

///|
/// Paint a filled ellipse onto one slice (art-pixel coordinates).
pub fn SliceStack::slice_ellipse(
  self : SliceStack,
  z : Int32,
  cx : Int32,
  cy : Int32,
  rx : Int32,
  ry : Int32,
  color : Int32,
) -> Unit {
  if rx <= 0 || ry <= 0 {
    return
  }
  let rxr = rx.to_double()
  let ryr = ry.to_double()
  for dy in -ry..<=ry {
    let t = dy.to_double() / ryr
    let dx = @math.floor(rxr * (1.0 - t * t).sqrt()).to_int()
    for xx in (cx - dx)..<=(cx + dx) {
      self.paint(z, xx, cy + dy, color)
    }
  }
}

///|
/// Assemble a SliceStack from already-painted sprite slices (bottom-to-top):
/// each Sprite2D is one horizontal layer, so existing 2D sprite art can be
/// "cut" into a pixel-3D stack without touching pixels by hand. All layers
/// must share the first layer's dimensions; mismatched layers stay transparent.
pub fn stack_from_slice_sprites(layers : FixedArray[Sprite2D]) -> SliceStack {
  let n = layers.length()
  if n == 0 {
    return SliceStack::new(1, 1, 1)
  }
  let w = layers[0].width
  let h = layers[0].height
  let st = SliceStack::new(w, h, n)
  for z in 0..<n {
    let sp = layers[z]
    if sp.width == w && sp.height == h {
      for y in 0..<h {
        for x in 0..<w {
          st.data[(z * h + y) * w + x] = sp.pixels[y * w + x]
        }
      }
    }
  }
  st
}

///|
fn stack_byte(v : Double) -> Int32 {
  let x = round_int(v)
  if x < 0 {
    0
  } else if x > 255 {
    255
  } else {
    x
  }
}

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
/// Pixel material controls layered on top of normal-map lighting: a Blinn
/// specular lobe (facing a top-down view), a rim-light term on side-facing
/// voxels, and optional toon banding of the diffuse term (bands <= 1 = smooth).
pub struct StackMaterial {
  specular : Double
  shininess : Double
  rim : Double
  bands : Int32
}

///|
pub fn StackMaterial::new(
  specular : Double,
  shininess : Double,
  rim : Double,
  bands : Int32,
) -> StackMaterial {
  { specular, shininess, rim, bands }
}

///|
pub fn StackMaterial::none() -> StackMaterial {
  StackMaterial::new(0.0, 16.0, 0.0, 0)
}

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
  blend : Double,
  reveal_on : Bool,
  light_on : Bool,
  lx : Double,
  ly : Double,
  lz : Double,
  ambient : Double,
  spec : Double,
  shininess : Double,
  rim : Double,
  bands : Int32,
) -> Unit {
  let w = stack.width
  let h = stack.height
  let n = stack.count
  if w <= 0 || h <= 0 || n <= 0 {
    return
  }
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
  let mut z = 0
  while z < n {
    let mut lift = round_int(z.to_double() * spacing * scf)
    if reveal_on {
      let prog = (reveal - z.to_double()) / blend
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
    let mut py = @math.floor(ccy - ey).to_int()
    let py1 = @math.ceil(ccy + ey).to_int()
    while py <= py1 {
      if py >= surface.clip_y && py < surface.clip_y + surface.clip_h {
        let dy = (py.to_double() - ccy) * inv_sq
        let mut px = @math.floor(ccx - ex).to_int()
        let px1 = @math.ceil(ccx + ex).to_int()
        while px <= px1 {
          if px >= surface.clip_x && px < surface.clip_x + surface.clip_w {
            let dx = px.to_double() - ccx
            let lx = (dx * cos + dy * sin) * inv_sc
            let ly = (-dx * sin + dy * cos) * inv_sc
            let sx = round_int(lx + half_w)
            let sy = round_int(ly + half_h)
            if sx >= 0 && sx < w && sy >= 0 && sy < h {
              let idx = (z * h + sy) * w + sx
              let c = stack.data[idx]
              if alpha_of(c) != 0 {
                let mut out = c
                if light_on {
                  let em = match stack.emissive {
                    Some(a) => a[idx]
                    None => 0
                  }
                  let packed = match stack.normals {
                    Some(a) => a[idx]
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
                  let dot = wx * nlx + wy * nly + nzv * nlz
                  let t = if dot < 0.0 {
                    0.0
                  } else if dot > 1.0 {
                    1.0
                  } else {
                    dot
                  }
                  let mut t_used = t
                  if bands > 1 {
                    t_used = @math.floor(t * bands.to_double()) / bands.to_double()
                  }
                  let mut f = ambient + (1.0 - ambient) * t_used
                  let mut add_white = 0.0
                  if spec > 0.0 {
                    let hlen = (nlx * nlx + nly * nly + (nlz + 1.0) * (nlz + 1.0)).sqrt()
                    if hlen > 0.000001 {
                      let hx = nlx / hlen
                      let hy = nly / hlen
                      let hz = (nlz + 1.0) / hlen
                      let mut hd = wx * hx + wy * hy + nzv * hz
                      if hd < 0.0 {
                        hd = 0.0
                      } else if hd > 1.0 {
                        hd = 1.0
                      }
                      add_white += spec * @math.pow(hd, shininess)
                    }
                  }
                  if rim > 0.0 {
                    let side = 1.0 - (if nzv < 0.0 { -nzv } else { nzv })
                    add_white += rim * side * (1.0 - t_used) * 0.5
                  }
                  if em > 0 {
                    let ek = em.to_double() / 255.0
                    f = f + (1.0 - f) * ek
                  }
                  out = rgba(
                    stack_byte(red_of(c).to_double() * f + 255.0 * add_white),
                    stack_byte(green_of(c).to_double() * f + 255.0 * add_white),
                    stack_byte(blue_of(c).to_double() * f + 255.0 * add_white),
                    alpha_of(c),
                  )
                }
                surface.set_pixel(px, py, out)
              }
            }
          }
          px += 1
        }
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
    surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, 0.0,
    0.0, 0.0, 1.0, false, false, 0.0, 0.0, 1.0, 1.0, 0.0, 16.0, 0.0, 0,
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
    surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
    roll, 0.0, 1.0, false, false, 0.0, 0.0, 1.0, 1.0, 0.0, 16.0, 0.0, 0,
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
    surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, 0.0,
    0.0, reveal, b, true, false, 0.0, 0.0, 1.0, 1.0, 0.0, 16.0, 0.0, 0,
  )
}

///|
/// A frame-animated slice stack: several SliceStacks (same size/count) with
/// explicit frame durations and an Animation loop mode. Sample with `index_at`.
pub struct StackClip {
  frames : FixedArray[SliceStack]
  durations : FixedArray[Double]
  loop_mode : Int32
}

///|
pub fn StackClip::new(
  frames : FixedArray[SliceStack],
  durations : FixedArray[Double],
  loop_mode : Int32,
) -> StackClip {
  { frames, durations, loop_mode, }
}

///|
pub fn StackClip::frame_count(self : StackClip) -> Int32 {
  self.frames.length()
}

///|
pub fn StackClip::index_at(self : StackClip, time : Double) -> Int32 {
  frame_at(time, self.durations, self.loop_mode)
}

///|
pub fn StackClip::frame_at(self : StackClip, time : Double) -> SliceStack {
  let i = self.index_at(time)
  if i < 0 || i >= self.frames.length() {
    return SliceStack::new(0, 0, 0)
  }
  self.frames[i]
}

///|
/// Draw a stack with a crisp 1px outer outline (traced once around the whole
/// rendered stack, never per slice). `scratch` must match `surface`'s size; it
/// is cleared and reused each call. Falls back to a plain draw if sizes differ.
pub fn draw_stack_outlined(
  surface : Surface,
  scratch : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  outline_color : Int32,
) -> Unit {
  if surface.width != scratch.width || surface.height != scratch.height {
    draw_stack(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    )
    return
  }
  scratch.clear(TRANSPARENT)
  scratch.reset_clip()
  draw_stack(
    scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
  )
  outline_surface(scratch, outline_color)
  blit_surface(surface, scratch)
}

///|
/// Outlined variant of `draw_stack_tilt` (same 1px whole-stack outline rule).
pub fn draw_stack_tilt_outlined(
  surface : Surface,
  scratch : Surface,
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
  outline_color : Int32,
) -> Unit {
  if surface.width != scratch.width || surface.height != scratch.height {
    draw_stack_tilt(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
      roll,
    )
    return
  }
  scratch.clear(TRANSPARENT)
  scratch.reset_clip()
  draw_stack_tilt(
    scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
    roll,
  )
  outline_surface(scratch, outline_color)
  blit_surface(surface, scratch)
}

///|
/// Directional light for `draw_stack_lit`: `(x, y, z)` points toward the light
/// source in world space (normalized internally); `ambient` is the unlit floor
/// (0..1); lit surfaces range from ambient to 1.0. Normals rotate with `yaw`.
pub struct StackLight {
  x : Double
  y : Double
  z : Double
  ambient : Double
}

///|
fn normal_pack(nx : Double, ny : Double, nz : Double) -> Int32 {
  let l = (nx * nx + ny * ny + nz * nz).sqrt()
  let mut fx = nx
  let mut fy = ny
  let mut fz = nz
  if l > 0.000001 {
    fx = nx / l
    fy = ny / l
    fz = nz / l
  } else {
    fx = 0.0
    fy = 0.0
    fz = 1.0
  }
  let bx = round_int(fx * 127.0) + 127
  let by = round_int(fy * 127.0) + 127
  let bz = round_int(fz * 127.0) + 127
  let x = if bx < 0 { 0 } else if bx > 255 { 255 } else { bx }
  let y = if by < 0 { 0 } else if by > 255 { 255 } else { by }
  let z = if bz < 0 { 0 } else if bz > 255 { 255 } else { bz }
  (x << 16) | (y << 8) | z
}

///|
fn SliceStack::emissive_array(self : SliceStack) -> FixedArray[Int32] {
  match self.emissive {
    Some(a) => a
    None => {
      let a = FixedArray::make(self.width * self.height * self.count, 0)
      self.emissive = Some(a)
      a
    }
  }
}

///|
/// Mark a voxel as self-emissive (0..255); emissive voxels bypass directional
/// shading and stay at their authored colour. Auto-allocates the emissive map.
pub fn SliceStack::set_emissive(
  self : SliceStack,
  z : Int32,
  x : Int32,
  y : Int32,
  strength : Int32,
) -> Unit {
  if z < 0 ||
    z >= self.count ||
    x < 0 ||
    x >= self.width ||
    y < 0 ||
    y >= self.height {
    return
  }
  let a = self.emissive_array()
  let v = if strength < 0 { 0 } else if strength > 255 { 255 } else { strength }
  a[(z * self.height + y) * self.width + x] = v
}

///|
pub fn SliceStack::get_emissive(
  self : SliceStack,
  z : Int32,
  x : Int32,
  y : Int32,
) -> Int32 {
  if z < 0 ||
    z >= self.count ||
    x < 0 ||
    x >= self.width ||
    y < 0 ||
    y >= self.height {
    return 0
  }
  match self.emissive {
    Some(a) => a[(z * self.height + y) * self.width + x]
    None => 0
  }
}

///|
/// Build a normal map from occupancy: each surface voxel points toward the
/// empty neighbours (central differences of the solid mask, zero fallback up).
/// Call once after filling the slices; `draw_stack_lit` uses it.
pub fn SliceStack::build_normals(self : SliceStack) -> Unit {
  let w = self.width
  let h = self.height
  let n = self.count
  let norm = FixedArray::make(w * h * n, 0)
  let solid = fn(z : Int32, x : Int32, y : Int32) -> Bool {
    z >= 0 &&
    z < n &&
    x >= 0 &&
    y >= 0 &&
    x < w &&
    y < h &&
    alpha_of(self.data[(z * h + y) * w + x]) != 0
  }
  for z in 0..<n {
    for y in 0..<h {
      for x in 0..<w {
        if !solid(z, x, y) {
          continue
        }
        let mut nx = 0.0
        let mut ny = 0.0
        let mut nz = 0.0
        if solid(z, x - 1, y) {
          nx += 1.0
        }
        if solid(z, x + 1, y) {
          nx -= 1.0
        }
        if solid(z, x, y - 1) {
          ny += 1.0
        }
        if solid(z, x, y + 1) {
          ny -= 1.0
        }
        if solid(z - 1, x, y) {
          nz += 1.0
        }
        if solid(z + 1, x, y) {
          nz -= 1.0
        }
        norm[(z * h + y) * w + x] = normal_pack(nx, ny, nz)
      }
    }
  }
  self.normals = Some(norm)
}

///|
pub fn SliceStack::get_normal(
  self : SliceStack,
  z : Int32,
  x : Int32,
  y : Int32,
) -> Int32 {
  if z < 0 ||
    z >= self.count ||
    x < 0 ||
    x >= self.width ||
    y < 0 ||
    y >= self.height {
    return 0
  }
  match self.normals {
    Some(a) => a[(z * self.height + y) * self.width + x]
    None => 0
  }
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
    true,
    light.x,
    light.y,
    light.z,
    light.ambient,
    0.0,
    16.0,
    0.0,
    0,
  )
}

///|
/// Outlined variant of `draw_stack_lit` (one 1px outline around the finished
/// lit stack, traced once on a reusable scratch surface).
pub fn draw_stack_lit_outlined(
  surface : Surface,
  scratch : Surface,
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
  outline_color : Int32,
) -> Unit {
  if surface.width != scratch.width || surface.height != scratch.height {
    draw_stack_lit(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, light,
    )
    return
  }
  scratch.clear(TRANSPARENT)
  scratch.reset_clip()
  draw_stack_lit(
    scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, light,
  )
  outline_surface(scratch, outline_color)
  blit_surface(surface, scratch)
}

///|
/// Full material shading wrapper: combines per-slice pitch/roll tilt, normal-map
/// lighting, emissive, specular, rim and toon banding. Preview of the look:
/// `draw_stack_shaded_outlined` adds the usual one-pixel whole-stack outline.
pub fn draw_stack_shaded(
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
  light : StackLight,
  mat : StackMaterial,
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
    true,
    light.x,
    light.y,
    light.z,
    light.ambient,
    mat.specular,
    mat.shininess,
    mat.rim,
    mat.bands,
  )
}

///|
pub fn draw_stack_shaded_outlined(
  surface : Surface,
  scratch : Surface,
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
  light : StackLight,
  mat : StackMaterial,
  outline_color : Int32,
) -> Unit {
  if surface.width != scratch.width || surface.height != scratch.height {
    draw_stack_shaded(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
      pitch, roll, light, mat,
    )
    return
  }
  scratch.clear(TRANSPARENT)
  scratch.reset_clip()
  draw_stack_shaded(
    scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
    roll, light, mat,
  )
  outline_surface(scratch, outline_color)
  blit_surface(surface, scratch)
}
