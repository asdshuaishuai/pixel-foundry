///|
/// Pixel buffers are returned by pointer; pixels are 0xAABBGGRR, so in the
/// exported little-endian linear memory their bytes are [R,G,B,A] per pixel.
#export_name("pf_scene_pixels")
pub fn pf_scene_pixels() -> FixedArray[Int32] {
  g_scene.pixels
}

///|
#export_name("pf_lab_pixels")
pub fn pf_lab_pixels() -> FixedArray[Int32] {
  g_lab.pixels
}

///|
#export_name("pf_tokens_pixels")
pub fn pf_tokens_pixels() -> FixedArray[Int32] {
  g_tokens.pixels
}

///|
#export_name("pf_scene_size")
pub fn pf_scene_size() -> Int32 {
  320
}

///|
#export_name("pf_lab_size")
pub fn pf_lab_size() -> Int32 {
  240
}

///|
#export_name("pf_tokens_size")
pub fn pf_tokens_size() -> Int32 {
  240
}

///|
#export_name("pf_scene_height")
pub fn pf_scene_height() -> Int32 {
  180
}

///|
#export_name("pf_lab_height")
pub fn pf_lab_height() -> Int32 {
  144
}

///|
#export_name("pf_tokens_height")
pub fn pf_tokens_height() -> Int32 {
  72
}

///|
#export_name("pf_forge_pixels")
pub fn pf_forge_pixels() -> FixedArray[Int32] {
  g_forge.pixels
}

///|
#export_name("pf_forge_size")
pub fn pf_forge_size() -> Int32 {
  320
}

///|
#export_name("pf_forge_height")
pub fn pf_forge_height() -> Int32 {
  132
}

///|
#export_name("pf_rig_pixels")
pub fn pf_rig_pixels() -> FixedArray[Int32] {
  g_rig.pixels
}

///|
#export_name("pf_rig_size")
pub fn pf_rig_size() -> Int32 {
  320
}

///|
#export_name("pf_rig_height")
pub fn pf_rig_height() -> Int32 {
  132
}

///|
#export_name("pf_blend_pixels")
pub fn pf_blend_pixels() -> FixedArray[Int32] {
  g_blend.pixels
}

///|
#export_name("pf_blend_size")
pub fn pf_blend_size() -> Int32 {
  320
}

///|
#export_name("pf_blend_height")
pub fn pf_blend_height() -> Int32 {
  132
}

///|
#export_name("pf_pattern_pixels")
pub fn pf_pattern_pixels() -> FixedArray[Int32] {
  g_pattern.pixels
}

///|
#export_name("pf_pattern_size")
pub fn pf_pattern_size() -> Int32 {
  320
}

///|
#export_name("pf_pattern_height")
pub fn pf_pattern_height() -> Int32 {
  132
}

///|
#export_name("pf_snapshot_pixels")
pub fn pf_snapshot_pixels() -> FixedArray[Int32] {
  g_snapshot.pixels
}

///|
#export_name("pf_snapshot_size")
pub fn pf_snapshot_size() -> Int32 {
  320
}

///|
#export_name("pf_snapshot_height")
pub fn pf_snapshot_height() -> Int32 {
  132
}

///|
#export_name("pf_timeline_pixels")
pub fn pf_timeline_pixels() -> FixedArray[Int32] {
  g_timeline.pixels
}

///|
#export_name("pf_timeline_size")
pub fn pf_timeline_size() -> Int32 {
  320
}

///|
#export_name("pf_timeline_height")
pub fn pf_timeline_height() -> Int32 {
  132
}

///|
#export_name("pf_math_pixels")
pub fn pf_math_pixels() -> FixedArray[Int32] {
  g_math.pixels
}

///|
#export_name("pf_math_size")
pub fn pf_math_size() -> Int32 {
  320
}

///|
#export_name("pf_math_height")
pub fn pf_math_height() -> Int32 {
  180
}

///|
#export_name("pf_field_pixels")
pub fn pf_field_pixels() -> FixedArray[Int32] {
  g_field.pixels
}

///|
#export_name("pf_field_size")
pub fn pf_field_size() -> Int32 {
  320
}

///|
#export_name("pf_field_height")
pub fn pf_field_height() -> Int32 {
  132
}

///|
#export_name("pf_warp_pixels")
pub fn pf_warp_pixels() -> FixedArray[Int32] {
  g_warp.pixels
}

///|
#export_name("pf_warp_size")
pub fn pf_warp_size() -> Int32 {
  320
}

///|
#export_name("pf_warp_height")
pub fn pf_warp_height() -> Int32 {
  132
}

///|
#export_name("pf_curve_pixels")
pub fn pf_curve_pixels() -> FixedArray[Int32] {
  g_curve.pixels
}

///|
#export_name("pf_curve_size")
pub fn pf_curve_size() -> Int32 {
  320
}

///|
#export_name("pf_curve_height")
pub fn pf_curve_height() -> Int32 {
  132
}

///|
#export_name("pf_sdf_surface_pixels")
pub fn pf_sdf_surface_pixels() -> FixedArray[Int32] {
  g_sdf.pixels
}

///|
#export_name("pf_sdf_surface_size")
pub fn pf_sdf_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_sdf_surface_height")
pub fn pf_sdf_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_pbr_surface_pixels")
pub fn pf_pbr_surface_pixels() -> FixedArray[Int32] {
  g_pbr.pixels
}

///|
#export_name("pf_pbr_surface_size")
pub fn pf_pbr_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_pbr_surface_height")
pub fn pf_pbr_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_transmittance_surface_pixels")
pub fn pf_transmittance_surface_pixels() -> FixedArray[Int32] {
  g_transmittance.pixels
}

///|
#export_name("pf_transmittance_surface_size")
pub fn pf_transmittance_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_transmittance_surface_height")
pub fn pf_transmittance_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_fourier_surface_pixels")
pub fn pf_fourier_surface_pixels() -> FixedArray[Int32] {
  g_fourier_demo.pixels
}

///|
#export_name("pf_fourier_surface_size")
pub fn pf_fourier_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_fourier_surface_height")
pub fn pf_fourier_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_grammar_surface_pixels")
pub fn pf_grammar_surface_pixels() -> FixedArray[Int32] {
  g_grammar_demo.pixels
}

///|
#export_name("pf_grammar_surface_size")
pub fn pf_grammar_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_grammar_surface_height")
pub fn pf_grammar_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_grid_surface_pixels")
pub fn pf_grid_surface_pixels() -> FixedArray[Int32] {
  g_grid_demo.pixels
}

///|
#export_name("pf_grid_surface_size")
pub fn pf_grid_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_grid_surface_height")
pub fn pf_grid_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_geometry_surface_pixels")
pub fn pf_geometry_surface_pixels() -> FixedArray[Int32] {
  g_geometry_demo.pixels
}

///|
#export_name("pf_geometry_surface_size")
pub fn pf_geometry_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_geometry_surface_height")
pub fn pf_geometry_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_flame_surface_pixels")
pub fn pf_flame_surface_pixels() -> FixedArray[Int32] {
  g_flame_demo.pixels
}

///|
#export_name("pf_flame_surface_size")
pub fn pf_flame_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_flame_surface_height")
pub fn pf_flame_surface_height() -> Int32 {
  132
}

///|
#export_name("pf_hq_surface_pixels")
pub fn pf_hq_surface_pixels() -> FixedArray[Int32] {
  g_hq_demo.pixels
}

///|
#export_name("pf_hq_surface_size")
pub fn pf_hq_surface_size() -> Int32 {
  320
}

///|
#export_name("pf_hq_surface_height")
pub fn pf_hq_surface_height() -> Int32 {
  132
}
