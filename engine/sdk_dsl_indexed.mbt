///|
#export_name("pf_dsl_indices")
pub fn pf_dsl_indices(handle : Int32) -> FixedArray[Byte] {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.indexed_output {
        Some(output) => output.frame.pixels
        None => FixedArray::make(0, 0)
      }
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_dsl_palette")
pub fn pf_dsl_palette(handle : Int32) -> FixedArray[Int32] {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.indexed_output {
        Some(output) => {
          let colors = FixedArray::make(output.palette.length(), 0)
          for i in 0..<output.palette.length() {
            colors[i] = output.palette.color(i)
          }
          colors
        }
        None => FixedArray::make(0, 0)
      }
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_dsl_palette_count")
pub fn pf_dsl_palette_count(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.indexed_output {
        Some(output) => output.palette.length()
        None => 0
      }
    None => 0
  }
}

///|
#export_name("pf_dsl_unique_colors")
pub fn pf_dsl_unique_colors(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.indexed_output {
        Some(_) => unique_rgba_colors(scene.surface)
        None => 0
      }
    None => 0
  }
}
