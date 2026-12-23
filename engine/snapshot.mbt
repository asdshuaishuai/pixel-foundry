///|
/// A portable snapshot of a Surface: dimensions, clip rect and a deep copy of
/// all pixels. `encode_snapshot` / `decode_snapshot` serialise it as a compact
/// run-length token array (header + [run, colour] pairs).
pub struct Snapshot {
  width : Int32
  height : Int32
  clip_x : Int32
  clip_y : Int32
  clip_w : Int32
  clip_h : Int32
  pixels : FixedArray[Int32]
}

///|
pub const SNAPSHOT_MAGIC : Int32 = 0x534e4150

///|
pub const SNAPSHOT_VERSION : Int32 = 1

///|
pub fn snapshot_surface(surface : Surface) -> Snapshot {
  let n = surface.width * surface.height
  let px = FixedArray::make(n, 0)
  for i in 0..<n {
    px[i] = surface.pixels[i]
  }
  {
    width: surface.width,
    height: surface.height,
    clip_x: surface.clip_x,
    clip_y: surface.clip_y,
    clip_w: surface.clip_w,
    clip_h: surface.clip_h,
    pixels: px,
  }
}

///|
/// Restore a snapshot into a surface of the same dimensions (pixels and clip).
/// Returns false without modifying the surface when dimensions differ.
pub fn restore_snapshot(snapshot : Snapshot, surface : Surface) -> Bool {
  if snapshot.width != surface.width || snapshot.height != surface.height {
    return false
  }
  let n = surface.width * surface.height
  for i in 0..<n {
    surface.pixels[i] = snapshot.pixels[i]
  }
  surface.clip_x = snapshot.clip_x
  surface.clip_y = snapshot.clip_y
  surface.clip_w = snapshot.clip_w
  surface.clip_h = snapshot.clip_h
  true
}

///|
pub fn snapshot_equal(a : Snapshot, b : Snapshot) -> Bool {
  if a.width != b.width ||
    a.height != b.height ||
    a.clip_x != b.clip_x ||
    a.clip_y != b.clip_y ||
    a.clip_w != b.clip_w ||
    a.clip_h != b.clip_h {
    return false
  }
  for i in 0..<a.pixels.length() {
    if a.pixels[i] != b.pixels[i] {
      return false
    }
  }
  true
}

///|
/// Serialise a snapshot to a token array:
/// [magic, version, width, height, clip_x, clip_y, clip_w, clip_h, run, colour, ...]
pub fn encode_snapshot(snapshot : Snapshot) -> FixedArray[Int32] {
  let out : Array[Int32] = []
  out.push(SNAPSHOT_MAGIC)
  out.push(SNAPSHOT_VERSION)
  out.push(snapshot.width)
  out.push(snapshot.height)
  out.push(snapshot.clip_x)
  out.push(snapshot.clip_y)
  out.push(snapshot.clip_w)
  out.push(snapshot.clip_h)
  let n = snapshot.width * snapshot.height
  let mut i = 0
  while i < n {
    let c = snapshot.pixels[i]
    let mut run = 1
    while i + run < n && snapshot.pixels[i + run] == c && run < 1000000 {
      run += 1
    }
    out.push(run)
    out.push(c)
    i += run
  }
  FixedArray::from_array(out)
}

///|
/// Decode a token array back into a Snapshot; returns None on bad magic,
/// unsupported version, invalid dimensions or truncated / overflowing runs.
pub fn decode_snapshot(data : FixedArray[Int32]) -> Snapshot? {
  if data.length() < 8 {
    return None
  }
  if data[0] != SNAPSHOT_MAGIC || data[1] != SNAPSHOT_VERSION {
    return None
  }
  let w = data[2]
  let h = data[3]
  if w <= 0 || h <= 0 || w > 8192 || h > 8192 {
    return None
  }
  let n = w * h
  let pixels = FixedArray::make(n, 0)
  let mut pos = 0
  let mut i = 8
  while i < data.length() {
    if i + 1 >= data.length() {
      return None
    }
    let run = data[i]
    let c = data[i + 1]
    i += 2
    if run <= 0 || pos + run > n {
      return None
    }
    let end = pos + run
    while pos < end {
      pixels[pos] = c
      pos += 1
    }
  }
  if pos != n {
    return None
  }
  let snap : Snapshot = {
    width: w,
    height: h,
    clip_x: data[4],
    clip_y: data[5],
    clip_w: data[6],
    clip_h: data[7],
    pixels,
  }
  Some(snap)
}
