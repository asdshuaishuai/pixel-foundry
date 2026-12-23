///|
pub struct SdfAtlasEntry {
  x : Int32
  y : Int32
  width : Int32
  height : Int32
  field_index : Int32
}

///|
pub struct SdfAtlas {
  width : Int32
  height : Int32
  data : FixedArray[Int32]
  entries : Array[SdfAtlasEntry]
  quantization : Int32
}

///|
/// Shelf-pack SDF fields into one atlas. Placement is deterministic and keeps
/// input order; padding prevents bilinear bleeding between adjacent entries.
pub fn build_sdf_atlas(
  fields : Array[SdfField],
  padding : Int32,
  max_width : Int32,
) -> SdfAtlas {
  let pad = if padding < 1 { 1 } else { padding }
  let limit = if max_width < 64 { 64 } else { max_width }
  let entries : Array[SdfAtlasEntry] = []
  let mut cursor_x = pad
  let mut cursor_y = pad
  let mut row_height = 0
  let mut atlas_width = pad * 2
  let mut atlas_height = pad * 2
  let mut quantization = 0
  for field_index in 0..<fields.length() {
    let field = fields[field_index]
    if field.width <= 0 || field.height <= 0 || field.quantization <= 0 {
      continue
    }
    if field.quantization > quantization {
      quantization = field.quantization
    }
    if cursor_x > pad && cursor_x + field.width + pad > limit {
      cursor_x = pad
      cursor_y += row_height + pad
      row_height = 0
    }
    entries.push({
      x: cursor_x,
      y: cursor_y,
      width: field.width,
      height: field.height,
      field_index,
    })
    cursor_x += field.width + pad
    if field.height > row_height {
      row_height = field.height
    }
    if cursor_x + pad > atlas_width {
      atlas_width = cursor_x + pad
    }
    let bottom = cursor_y + field.height + pad
    if bottom > atlas_height {
      atlas_height = bottom
    }
  }
  let quantization = if quantization > 0 { quantization } else { 256 }
  let far_value = 1000000 * quantization
  let data = FixedArray::make(atlas_width * atlas_height, far_value)
  for i in 0..<entries.length() {
    let entry = entries[i]
    let field = fields[entry.field_index]
    let rescale = quantization.to_double() / field.quantization.to_double()
    for y in 0..<field.height {
      for x in 0..<field.width {
        data[(entry.y + y) * atlas_width + entry.x + x] = round_int(
          field.data[y * field.width + x].to_double() * rescale,
        )
      }
    }
  }
  { width: atlas_width, height: atlas_height, data, entries, quantization, }
}

///|
pub fn sample_sdf_atlas(
  atlas : SdfAtlas,
  entry_index : Int32,
  x : Double,
  y : Double,
) -> Double {
  if entry_index < 0 || entry_index >= atlas.entries.length() {
    return 1.0e30
  }
  let entry = atlas.entries[entry_index]
  if entry.width <= 0 || entry.height <= 0 {
    return 1.0e30
  }
  // Clamp to the entry's own pixel grid like `sample_sdf`: out-of-range
  // coordinates take the nearest edge texel and never touch atlas padding or
  // neighbouring entries.
  let max_x = entry.width.to_double() - 1.0
  let max_y = entry.height.to_double() - 1.0
  let lx = if x < 0.0 { 0.0 } else if x > max_x { max_x } else { x }
  let ly = if y < 0.0 { 0.0 } else if y > max_y { max_y } else { y }
  let fx = lx + entry.x.to_double()
  let fy = ly + entry.y.to_double()
  let x0 = @math.floor(fx).to_int()
  let y0 = @math.floor(fy).to_int()
  let x1 = if x0 + 1 < entry.x + entry.width { x0 + 1 } else { x0 }
  let y1 = if y0 + 1 < entry.y + entry.height { y0 + 1 } else { y0 }
  let tx = fx - x0.to_double()
  let ty = fy - y0.to_double()
  let a = atlas.data[y0 * atlas.width + x0].to_double() /
    atlas.quantization.to_double()
  let b = atlas.data[y0 * atlas.width + x1].to_double() /
    atlas.quantization.to_double()
  let c = atlas.data[y1 * atlas.width + x0].to_double() /
    atlas.quantization.to_double()
  let d = atlas.data[y1 * atlas.width + x1].to_double() /
    atlas.quantization.to_double()
  let top = a + (b - a) * tx
  let bottom = c + (d - c) * tx
  top + (bottom - top) * ty
}
