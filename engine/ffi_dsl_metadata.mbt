///|
let g_dsl_name_empty : FixedArray[Byte] = FixedArray::make(
  0,
  (0).to_byte(),
)

///|
/// UTF-8 bytes for the compiled scene's declared name. The bytes are immutable
/// and owned by the scene handle, so no mutable metadata scratch is needed.
#export_name("pf_dsl_name_ptr")
pub fn pf_dsl_name_ptr(handle : Int32) -> FixedArray[Byte] {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.name_bytes
    None => g_dsl_name_empty
  }
}

///|
#export_name("pf_dsl_name_len")
pub fn pf_dsl_name_len(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.name_bytes.length()
    None => 0
  }
}
