///|
/// Render all demo workbench canvases for a timestamp in milliseconds.
#export_name("pf_render_all")
pub fn pf_render_all(time_ms : Double) -> Unit {
  let t = time_ms / 1000.0
  render_scene(t)
  render_lab(t)
  render_tokens(t)
  render_forge(t)
  render_rig(t)
  render_blend(t)
  render_pattern(t)
  render_snapshot(t)
  render_timeline(t)
  render_math(t)
  render_field(t)
  render_warp(t)
  render_curve(t)
  render_sdf(t)
  render_pbr(t)
  render_transmittance(t)
  render_fourier_demo(t)
  render_grammar_demo(t)
  render_grid_demo(t)
  render_geometry_demo(t)
  render_flame_demo(t)
  render_hq_demo(t)
}

///|
#export_name("pf_render_pbr")
pub fn pf_render_pbr(time_ms : Double) -> Unit {
  render_pbr(time_ms / 1000.0)
}

///|
#export_name("pf_render_transmittance")
pub fn pf_render_transmittance(time_ms : Double) -> Unit {
  render_transmittance(time_ms / 1000.0)
}

///|
#export_name("pf_render_fourier")
pub fn pf_render_fourier(time_ms : Double) -> Unit {
  render_fourier_demo(time_ms / 1000.0)
}

///|
#export_name("pf_render_grammar")
pub fn pf_render_grammar(time_ms : Double) -> Unit {
  render_grammar_demo(time_ms / 1000.0)
}

///|
#export_name("pf_render_grid")
pub fn pf_render_grid(time_ms : Double) -> Unit {
  render_grid_demo(time_ms / 1000.0)
}

///|
#export_name("pf_render_geometry")
pub fn pf_render_geometry(time_ms : Double) -> Unit {
  render_geometry_demo(time_ms / 1000.0)
}

///|
#export_name("pf_render_flame")
pub fn pf_render_flame(time_ms : Double) -> Unit {
  render_flame_demo(time_ms / 1000.0)
}

///|
#export_name("pf_render_hq")
pub fn pf_render_hq(time_ms : Double) -> Unit {
  render_hq_demo(time_ms / 1000.0)
}

///|
#export_name("pf_render_showcase")
pub fn pf_render_showcase(time_ms : Double) -> Unit {
  let t = time_ms / 1000.0
  render_showcase_studio(t)
  render_showcase_gallery(t)
  render_showcase_orrery(t)
  render_showcase_physics(t)
  render_showcase_atmosphere(t)
  render_showcase_solar(t)
  render_showcase_city(t)
  render_showcase_blackhole(t)
}
