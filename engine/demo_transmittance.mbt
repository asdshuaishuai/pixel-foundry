///|
let g_transmittance : Surface = Surface::new(320, 132)

///|
fn build_transmittance_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(7, 12, 22))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(18, 28, 46))
  ignore(draw_text(s, 8, 6, "GLASS STACK", c_steel, 1))
  ignore(draw_text(s, 112, 6, "DENSE VOLUME", c_steel, 1))
  ignore(draw_text(s, 224, 6, "8-TAP AREA", c_steel, 1))
  s
}

///|
let g_transmittance_bg : Surface = build_transmittance_bg()

///|
let g_trans_glass : SliceStack = slice_sphere(
  13,
  13,
  FixedArray::from_array([
    rgba(20, 90, 130, 120),
    rgba(40, 180, 220, 150),
    rgba(150, 240, 255, 180),
    rgba(235, 255, 255, 210),
  ]),
  STYLE_DIELECTRIC,
)

///|
let g_trans_dense : SliceStack = slice_torus(
  15,
  11,
  4.2,
  1.8,
  FixedArray::from_array([
    rgba(70, 20, 110, 170),
    rgba(150, 50, 200, 190),
    rgba(235, 120, 255, 210),
    rgba(255, 220, 255, 230),
  ]),
)

///|
let g_trans_area : SliceStack = slice_sphere(
  13,
  13,
  FixedArray::from_array([
    rgba(150, 60, 10, 140),
    rgba(245, 130, 30, 165),
    rgba(255, 220, 110, 195),
    rgba(255, 250, 220, 220),
  ]),
  STYLE_SMOOTH,
)

///|
fn render_transmittance(t : Double) -> Unit {
  labs_draw_transmittance(
    g_transmittance,
    LabParams::default(),
    t,
    g_lab_render_context,
  )
}
