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
fn SliceStack::empty() -> SliceStack {
  {
    width: 0,
    height: 0,
    count: 0,
    data: FixedArray::make(0, 0),
    normals: None,
    emissive: None,
  }
}

///|
fn SliceStack::try_new(
  width : Int32,
  height : Int32,
  count : Int32,
) -> SliceStack? {
  match pixel_volume(width, height, count) {
    Some(voxel_count) =>
      Some({
        width,
        height,
        count,
        data: FixedArray::make(voxel_count, 0),
        normals: None,
        emissive: None,
      })
    None => None
  }
}

///|
/// Compatibility constructor. Invalid or over-budget dimensions produce an
/// empty stack instead of allocating a wrapped or excessive voxel buffer.
pub fn SliceStack::new(
  width : Int32,
  height : Int32,
  count : Int32,
) -> SliceStack {
  match SliceStack::try_new(width, height, count) {
    Some(stack) => stack
    None => SliceStack::empty()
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
  match SliceStack::try_new(w, h, n) {
    Some(st) => {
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
    None => SliceStack::empty()
  }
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
