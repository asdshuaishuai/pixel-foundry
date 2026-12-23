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
fn build_normal_lut() -> FixedArray[Int32] {
  let lut = FixedArray::make(27, 0)
  for ix in 0..<3 {
    let nx = ix - 1
    for iy in 0..<3 {
      let ny = iy - 1
      for iz in 0..<3 {
        let nz = iz - 1
        let index = (nx + 1) * 9 + (ny + 1) * 3 + (nz + 1)
        lut[index] = normal_pack(nx.to_double(), ny.to_double(), nz.to_double())
      }
    }
  }
  lut
}

///|
let g_normal_lut : FixedArray[Int32] = build_normal_lut()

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
        let mut nx = 0
        let mut ny = 0
        let mut nz = 0
        if solid(z, x - 1, y) {
          nx += 1
        }
        if solid(z, x + 1, y) {
          nx -= 1
        }
        if solid(z, x, y - 1) {
          ny += 1
        }
        if solid(z, x, y + 1) {
          ny -= 1
        }
        if solid(z - 1, x, y) {
          nz += 1
        }
        if solid(z + 1, x, y) {
          nz -= 1
        }
        let normal_index = (nx + 1) * 9 + (ny + 1) * 3 + (nz + 1)
        norm[(z * h + y) * w + x] = g_normal_lut[normal_index]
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
