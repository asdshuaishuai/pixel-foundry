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
  copy_surface(g_geometry_demo_bg, g_geometry_demo)
  let camera = OrbitCamera::new(56.0, 104.0, t * 0.22, 0.68, 7.0)
  let plane_colors : FixedArray[Int32] = FixedArray::from_array([
    c_cyan, c_blue, c_orange,
  ])
  for z in 0..<3 {
    let plane = slice_plane(z.to_double())
    let color = plane_colors[z]
    for i in -4..<=4 {
      geometry_project_line(
        g_geometry_demo,
        camera,
        Vec3::new(i.to_double(), -4.0, z.to_double()),
        Vec3::new(i.to_double(), 4.0, z.to_double()),
        color,
        1,
      )
      geometry_project_line(
        g_geometry_demo,
        camera,
        Vec3::new(-4.0, i.to_double(), z.to_double()),
        Vec3::new(4.0, i.to_double(), z.to_double()),
        color,
        1,
      )
    }
    let sample = HPoint::from_vec(Vec3::new(0.0, 0.0, z.to_double()))
    let distance = point_plane_distance(sample, plane)
    let p = camera.project(0.0, 0.0, z.to_double())
    draw_circle(
      g_geometry_demo,
      round_int(p.x),
      round_int(p.y),
      2,
      if distance < 0.0001 {
        c_white
      } else {
        c_red
      },
      true,
    )
  }

  let eye = Vec3::new(160.0, 92.0, 64.0)
  let target = Vec3::new(160.0, 70.0, 0.0)
  let up = Vec3::new(0.0, 1.0, 0.0)
  let frustum = frustum_from_camera(eye, target, up, 50.0, 1.25, 8.0, 90.0)
  let forward = Vec3::sub(target, eye).normalize()
  let right = Vec3::cross(forward, up).normalize()
  let camera_up = Vec3::cross(right, forward).normalize()
  let tan_half = @math.tan(25.0 * 0.017453292519943295)
  let corners : Array[Vec3] = []
  for depth in FixedArray::from_array([8.0, 90.0]) {
    let center = Vec3::add(eye, Vec3::scale(forward, depth))
    let half_h = tan_half * depth
    let half_w = half_h * 1.25
    corners.push(
      Vec3::add(
        center,
        Vec3::add(Vec3::scale(right, -half_w), Vec3::scale(camera_up, -half_h)),
      ),
    )
    corners.push(
      Vec3::add(
        center,
        Vec3::add(Vec3::scale(right, half_w), Vec3::scale(camera_up, -half_h)),
      ),
    )
    corners.push(
      Vec3::add(
        center,
        Vec3::add(Vec3::scale(right, half_w), Vec3::scale(camera_up, half_h)),
      ),
    )
    corners.push(
      Vec3::add(
        center,
        Vec3::add(Vec3::scale(right, -half_w), Vec3::scale(camera_up, half_h)),
      ),
    )
  }
  let screen_camera = OrbitCamera::new(
    160.0,
    104.0,
    -0.4 + t * 0.08,
    0.72,
    0.72,
  )
  for i in 0..<4 {
    geometry_project_line(
      g_geometry_demo,
      screen_camera,
      corners[i],
      corners[(i + 1) % 4],
      c_steel,
      1,
    )
    geometry_project_line(
      g_geometry_demo,
      screen_camera,
      corners[i + 4],
      corners[(i + 1) % 4 + 4],
      c_steel,
      1,
    )
    geometry_project_line(
      g_geometry_demo,
      screen_camera,
      corners[i],
      corners[i + 4],
      c_cyan,
      1,
    )
  }
  for corner in corners {
    let p = screen_camera.project(corner.x, corner.y, corner.z)
    let inside = frustum_contains(frustum, HPoint::from_vec(corner))
    draw_circle(
      g_geometry_demo,
      round_int(p.x),
      round_int(p.y),
      2,
      if inside {
        c_cyan
      } else {
        c_orange
      },
      true,
    )
  }

  let x_plane = HPlane::new(1.0, 0.0, 0.0, 0.0)
  let y_plane = HPlane::new(0.0, 1.0, 0.0, 0.0)
  let line = meet_planes(x_plane, y_plane).unwrap_or(
    HLine::new(Vec3::new(0.0, 0.0, 1.0), Vec3::zero()),
  )
  let center = line.closest_point()
  let direction = line.direction.normalize()
  let line_camera = OrbitCamera::new(264.0, 104.0, t * 0.25, 0.7, 10.0)
  geometry_project_line(
    g_geometry_demo,
    line_camera,
    Vec3::sub(center, Vec3::scale(direction, 5.0)),
    Vec3::add(center, Vec3::scale(direction, 5.0)),
    c_orange,
    2,
  )
  let hit = meet_line_plane(line, slice_plane(2.0)).unwrap_or(
    HPoint::new(0.0, 0.0, 2.0, 1.0),
  )
  let p = line_camera.project(hit.x, hit.y, hit.z)
  draw_circle(g_geometry_demo, round_int(p.x), round_int(p.y), 3, c_white, true)
}
