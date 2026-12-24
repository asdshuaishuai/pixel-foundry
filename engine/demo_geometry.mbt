///|
let g_geometry_demo : Surface = Surface::new(320, 132)

///|
fn geometry_project_line(
  surface : Surface,
  camera : OrbitCamera,
  a : Vec3,
  b : Vec3,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let pa = camera.project(a.x, a.y, a.z)
  let pb = camera.project(b.x, b.y, b.z)
  draw_line_thick(
    surface,
    round_int(pa.x),
    round_int(pa.y),
    round_int(pb.x),
    round_int(pb.y),
    color,
    thickness,
  )
}

///|
fn build_geometry_demo_bg() -> Surface {
  let surface = Surface::new(320, 132)
  surface.clear(rgb(7, 11, 20))
  draw_grid(surface, 0, 0, 320, 132, 16, rgb(18, 27, 43))
  ignore(draw_text(surface, 8, 6, "SLICE PLANES", c_steel, 1))
  ignore(draw_text(surface, 112, 6, "LIGHT FRUSTUM", c_steel, 1))
  ignore(draw_text(surface, 224, 6, "JOIN / MEET", c_steel, 1))
  surface
}

///|
let g_geometry_demo_bg : Surface = build_geometry_demo_bg()

///|
fn render_geometry_demo(t : Double) -> Unit {
  labs_draw_geometry(
    g_geometry_demo,
    LabParams::default(),
    t,
    g_lab_render_context,
  )
}
