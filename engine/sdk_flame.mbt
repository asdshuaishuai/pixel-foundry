///|
#export_name("pf_flame_render")
pub fn pf_flame_render(
  width : Int32,
  height : Int32,
  seed : Int32,
  preset : Int32,
  samples : Int32,
) -> Int32 {
  sdk_surface_register(
    render_fractal_flame(width, height, seed, preset, samples),
  )
}

///|
#export_name("pf_flame_preview")
pub fn pf_flame_preview(
  surface_handle : Int32,
  x : Int32,
  y : Int32,
  scale : Int32,
  seed : Int32,
  preset : Int32,
  samples : Int32,
) -> Unit {
  match sdk_surface_lookup(surface_handle) {
    Some(surface) =>
      draw_fractal_flame_preview(surface, x, y, scale, seed, preset, samples)
    None => ()
  }
}
