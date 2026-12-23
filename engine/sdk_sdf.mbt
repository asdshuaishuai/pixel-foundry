///|
let g_sdf_fields : HandlePool[SdfField] = HandlePool::new(128)

///|
let g_sdf_atlases : HandlePool[SdfAtlas] = HandlePool::new(128)

///|
let g_sdf_atlas_handles : FixedArray[Int32] = FixedArray::make(16, 0)

///|
let g_sdf_atlas_entry : FixedArray[Int32] = FixedArray::make(4, 0)

///|
#export_name("pf_sdf_bake")
pub fn pf_sdf_bake(
  count : Int32,
  width : Int32,
  height : Int32,
  padding : Int32,
) -> Int32 {
  if width <= 2 || height <= 2 || width > 2048 || height > 2048 {
    return 0
  }
  g_sdf_fields.register(
    bake_sdf(curve_input(count, true), width, height, padding),
  )
}

///|
#export_name("pf_sdf_destroy")
pub fn pf_sdf_destroy(handle : Int32) -> Unit {
  g_sdf_fields.destroy(handle)
}

///|
#export_name("pf_sdf_width")
pub fn pf_sdf_width(handle : Int32) -> Int32 {
  match g_sdf_fields.lookup(handle) {
    Some(field) => field.width
    None => 0
  }
}

///|
#export_name("pf_sdf_height")
pub fn pf_sdf_height(handle : Int32) -> Int32 {
  match g_sdf_fields.lookup(handle) {
    Some(field) => field.height
    None => 0
  }
}

///|
#export_name("pf_sdf_data_ptr")
pub fn pf_sdf_data_ptr(handle : Int32) -> FixedArray[Int32] {
  match g_sdf_fields.lookup(handle) {
    Some(field) => field.data
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_sdf_sample")
pub fn pf_sdf_sample(handle : Int32, x : Double, y : Double) -> Double {
  match g_sdf_fields.lookup(handle) {
    Some(field) => sample_sdf(field, x, y)
    None => 1.0e30
  }
}

///|
#export_name("pf_sdf_draw")
pub fn pf_sdf_draw(
  surface_handle : Int32,
  sdf_handle : Int32,
  x : Int32,
  y : Int32,
  scale : Int32,
  color : Int32,
  edge : Double,
  glow : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), g_sdf_fields.lookup(sdf_handle)) {
    (Some(surface), Some(field)) =>
      draw_sdf(surface, field, x, y, scale, color, edge, glow)
    _ => ()
  }
}

///|
#export_name("pf_sdf_atlas_handles_ptr")
pub fn pf_sdf_atlas_handles_ptr() -> FixedArray[Int32] {
  g_sdf_atlas_handles
}

///|
#export_name("pf_sdf_atlas_build")
pub fn pf_sdf_atlas_build(
  count : Int32,
  padding : Int32,
  max_width : Int32,
) -> Int32 {
  let n = if count < 0 { 0 } else if count > 16 { 16 } else { count }
  let fields : Array[SdfField] = []
  for i in 0..<n {
    match g_sdf_fields.lookup(g_sdf_atlas_handles[i]) {
      Some(field) => fields.push(field)
      None => ()
    }
  }
  if fields.length() == 0 {
    return 0
  }
  g_sdf_atlases.register(build_sdf_atlas(fields, padding, max_width))
}

///|
#export_name("pf_sdf_atlas_destroy")
pub fn pf_sdf_atlas_destroy(handle : Int32) -> Unit {
  g_sdf_atlases.destroy(handle)
}

///|
#export_name("pf_sdf_atlas_width")
pub fn pf_sdf_atlas_width(handle : Int32) -> Int32 {
  match g_sdf_atlases.lookup(handle) {
    Some(atlas) => atlas.width
    None => 0
  }
}

///|
#export_name("pf_sdf_atlas_height")
pub fn pf_sdf_atlas_height(handle : Int32) -> Int32 {
  match g_sdf_atlases.lookup(handle) {
    Some(atlas) => atlas.height
    None => 0
  }
}

///|
#export_name("pf_sdf_atlas_data_ptr")
pub fn pf_sdf_atlas_data_ptr(handle : Int32) -> FixedArray[Int32] {
  match g_sdf_atlases.lookup(handle) {
    Some(atlas) => atlas.data
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_sdf_atlas_entry_count")
pub fn pf_sdf_atlas_entry_count(handle : Int32) -> Int32 {
  match g_sdf_atlases.lookup(handle) {
    Some(atlas) => atlas.entries.length()
    None => 0
  }
}

///|
#export_name("pf_sdf_atlas_entry_ptr")
pub fn pf_sdf_atlas_entry_ptr(
  handle : Int32,
  index : Int32,
) -> FixedArray[Int32] {
  match g_sdf_atlases.lookup(handle) {
    Some(atlas) => {
      if index >= 0 && index < atlas.entries.length() {
        let entry = atlas.entries[index]
        g_sdf_atlas_entry[0] = entry.x
        g_sdf_atlas_entry[1] = entry.y
        g_sdf_atlas_entry[2] = entry.width
        g_sdf_atlas_entry[3] = entry.height
      }
      g_sdf_atlas_entry
    }
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_sdf_atlas_sample")
pub fn pf_sdf_atlas_sample(
  handle : Int32,
  entry_index : Int32,
  x : Double,
  y : Double,
) -> Double {
  match g_sdf_atlases.lookup(handle) {
    Some(atlas) => sample_sdf_atlas(atlas, entry_index, x, y)
    None => 1.0e30
  }
}
