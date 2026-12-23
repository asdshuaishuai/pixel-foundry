///|
/// Checked 4/8-bpp indexed storage. Four-bpp pixels pack the smaller x into
/// the high nibble; every row is byte-aligned and odd-row padding stays zero.
pub struct IndexedSurface {
  width : Int32
  height : Int32
  bpp : Int32
  row_bytes : Int32
  pixels : FixedArray[Byte]
  mut clip_x : Int32
  mut clip_y : Int32
  mut clip_w : Int32
  mut clip_h : Int32
  mut transparent_index : Int32
}

///|
fn IndexedSurface::empty() -> IndexedSurface {
  {
    width: 0,
    height: 0,
    bpp: 8,
    row_bytes: 0,
    pixels: FixedArray::make(0, 0),
    clip_x: 0,
    clip_y: 0,
    clip_w: 0,
    clip_h: 0,
    transparent_index: 0,
  }
}

///|
fn indexed_row_bytes(width : Int32, bpp : Int32) -> Int64? {
  match checked_product(width.to_int64(), bpp.to_int64()) {
    Some(bits) if bits <= INT64_MAX - 7L => Some((bits + 7L) / 8L)
    _ => None
  }
}

///|
fn indexed_byte_length(
  width : Int32,
  height : Int32,
  bpp : Int32,
) -> (Int64, Int64)? {
  match indexed_row_bytes(width, bpp) {
    Some(row_bytes) =>
      match checked_product(row_bytes, height.to_int64()) {
        Some(bytes) => Some((row_bytes, bytes))
        None => None
      }
    None => None
  }
}

///|
fn index_capacity(bpp : Int32) -> Int32 {
  if bpp == 4 {
    16
  } else if bpp == 8 {
    256
  } else {
    0
  }
}

///|
/// Allocate indexed storage under the same pixel budget as `Surface`. Byte
/// counts and stride rounding are checked in Int64 before allocation. Palettes
/// may be empty, but cannot contain more entries than the bpp can represent.
pub fn IndexedSurface::try_new(
  width : Int32,
  height : Int32,
  bpp : Int32,
  palette : IndexedPalette,
) -> IndexedSurface? {
  if (bpp != 4 && bpp != 8) || palette.length() > index_capacity(bpp) {
    return None
  }
  match pixel_area(width, height) {
    Some(_) =>
      match indexed_byte_length(width, height, bpp) {
        Some((row_bytes, bytes)) if bytes <= MAX_PIXELS * 4L =>
          Some({
            width,
            height,
            bpp,
            row_bytes: row_bytes.to_int(),
            pixels: FixedArray::make(bytes.to_int(), 0),
            clip_x: 0,
            clip_y: 0,
            clip_w: width,
            clip_h: height,
            transparent_index: 0,
          })
        _ => None
      }
    None => None
  }
}

///|
pub fn IndexedSurface::byte_length(self : IndexedSurface) -> Int32 {
  self.pixels.length()
}

///|
pub fn IndexedSurface::set_clip(
  self : IndexedSurface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  // Int64 endpoints avoid overflow for extreme caller-supplied rectangles.
  let x64 = x.to_int64()
  let y64 = y.to_int64()
  let x0 = if x64 < 0L { 0L } else { x64 }
  let y0 = if y64 < 0L { 0L } else { y64 }
  let x1 = if x64 + w.to_int64() > self.width.to_int64() {
    self.width.to_int64()
  } else {
    x64 + w.to_int64()
  }
  let y1 = if y64 + h.to_int64() > self.height.to_int64() {
    self.height.to_int64()
  } else {
    y64 + h.to_int64()
  }
  self.clip_x = x0.to_int()
  self.clip_y = y0.to_int()
  self.clip_w = if x1 > x0 { (x1 - x0).to_int() } else { 0 }
  self.clip_h = if y1 > y0 { (y1 - y0).to_int() } else { 0 }
}

///|
pub fn IndexedSurface::reset_clip(self : IndexedSurface) -> Unit {
  self.clip_x = 0
  self.clip_y = 0
  self.clip_w = self.width
  self.clip_h = self.height
}

///|
pub fn IndexedSurface::in_clip(
  self : IndexedSurface,
  x : Int32,
  y : Int32,
) -> Bool {
  x >= self.clip_x &&
  y >= self.clip_y &&
  x < self.clip_x + self.clip_w &&
  y < self.clip_y + self.clip_h
}

///|
fn IndexedSurface::store_index(
  self : IndexedSurface,
  x : Int32,
  y : Int32,
  index : Int32,
) -> Unit {
  let offset = y * self.row_bytes + (if self.bpp == 8 { x } else { x / 2 })
  if self.bpp == 8 {
    self.pixels[offset] = index.to_byte()
  } else if (x & 1) == 0 {
    self.pixels[offset] = ((self.pixels[offset].to_int() & 0x0F) | (index << 4)).to_byte()
  } else {
    self.pixels[offset] = ((self.pixels[offset].to_int() & 0xF0) | index).to_byte()
  }
}

///|
/// Out-of-bounds reads return the transparent index; writes are clipped and
/// indices outside the bpp range are ignored.
pub fn IndexedSurface::get_index(
  self : IndexedSurface,
  x : Int32,
  y : Int32,
) -> Int32 {
  if x < 0 || y < 0 || x >= self.width || y >= self.height {
    return self.transparent_index
  }
  let offset = y * self.row_bytes + (if self.bpp == 8 { x } else { x / 2 })
  let packed = self.pixels[offset].to_int()
  if self.bpp == 8 {
    packed
  } else if (x & 1) == 0 {
    (packed >> 4) & 0x0F
  } else {
    packed & 0x0F
  }
}

///|
pub fn IndexedSurface::set_index(
  self : IndexedSurface,
  x : Int32,
  y : Int32,
  index : Int32,
) -> Unit {
  if !self.in_clip(x, y) || index < 0 || index >= index_capacity(self.bpp) {
    return
  }
  self.store_index(x, y, index)
}

///|
fn IndexedSurface::safe_transparent_index(self : IndexedSurface) -> Int32 {
  if self.transparent_index >= 0 &&
    self.transparent_index < index_capacity(self.bpp) {
    self.transparent_index
  } else {
    0
  }
}

///|
/// Expand through `palette`; out-of-bounds reads are transparent.
pub fn IndexedSurface::get_rgba(
  self : IndexedSurface,
  palette : IndexedPalette,
  x : Int32,
  y : Int32,
) -> Int32 {
  if x < 0 || y < 0 || x >= self.width || y >= self.height {
    TRANSPARENT
  } else {
    palette.color(self.get_index(x, y))
  }
}

///|
/// Alpha-zero input always selects `transparent_index`; other input uses the
/// nearest palette RGB and therefore inherits the palette entry's alpha.
pub fn IndexedSurface::set_rgba(
  self : IndexedSurface,
  palette : IndexedPalette,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  let index = if alpha_of(color) == 0 {
    self.safe_transparent_index()
  } else {
    nearest_palette_index(palette, color)
  }
  self.set_index(x, y, index)
}

///|
/// Clear the entire allocation, ignoring the clip, to the transparent index.
pub fn IndexedSurface::clear_index(self : IndexedSurface) -> Unit {
  let index = self.safe_transparent_index()
  for y in 0..<self.height {
    for x in 0..<self.width {
      self.store_index(x, y, index)
    }
  }
}

///|
/// Expand every stored index to a regular RGBA `Surface`, preserving its clip.
pub fn IndexedSurface::to_surface(
  self : IndexedSurface,
  palette : IndexedPalette,
) -> Surface {
  let output = match Surface::try_new(self.width, self.height) {
    Some(surface) => surface
    None => Surface::new(0, 0)
  }
  for y in 0..<self.height {
    for x in 0..<self.width {
      output.pixels[y * self.width + x] = palette.color(self.get_index(x, y))
    }
  }
  output.set_clip(self.clip_x, self.clip_y, self.clip_w, self.clip_h)
  output
}
