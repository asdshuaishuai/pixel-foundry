///|
/// Handle-based SDK for deterministic HQ pixel-art upscaling.
#export_name("pf_hq_scale")
pub fn pf_hq_scale(surface_handle : Int32, factor : Int32) -> Int32 {
  if !sdk_surfaces.has_capacity() {
    return 0
  }
  match sdk_surface_lookup(surface_handle) {
    Some(surface) =>
      match hq_scale(surface, factor) {
        Some(out) => sdk_surface_register(out)
        None => 0
      }
    None => 0
  }
}
