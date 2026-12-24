///|
/// 17 Fourier Lab: contour morph, ghost traces and rotating epicycles.
pub fn labs_draw_fourier(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_fourier_demo_bg, surface)
  let blend = 0.5 + @math.sin(t * 0.45) * 0.5
  let morphed = fourier_morph(
    g_fourier_star_contour, g_fourier_square_contour, blend, 7,
  )
  let ghost_a = fourier_offset_points(
    g_fourier_star_contour.low_pass(7).to_points(96),
    80.0,
    72.0,
  )
  let ghost_b = fourier_offset_points(
    g_fourier_square_contour.low_pass(7).to_points(96),
    80.0,
    72.0,
  )
  let ghost_a_int = FixedArray::make(ghost_a.length(), 0)
  let ghost_b_int = FixedArray::make(ghost_b.length(), 0)
  for i in 0..<ghost_a.length() {
    ghost_a_int[i] = round_int(ghost_a[i])
    ghost_b_int[i] = round_int(ghost_b[i])
  }
  draw_polyline(surface, ghost_a_int, rgb(45, 65, 92), 1, true)
  draw_polyline(surface, ghost_b_int, rgb(35, 55, 78), 1, true)
  let points = fourier_offset_points(morphed.to_points(96), 80.0, 72.0)
  let output = FixedArray::make(points.length(), 0)
  for i in 0..<points.length() {
    output[i] = round_int(points[i])
  }
  draw_polyline(surface, output, c_cyan, 2, true)
  let phase_raw = t * 0.12
  let phase = phase_raw - @math.floor(phase_raw)
  let epicycles = g_fourier_epi_contour.low_pass(6)
  ignore(draw_fourier_epicycles(surface, epicycles, phase, c_orange, 1))
  let trace = epicycles.to_int_points(96)
  draw_polyline(surface, trace, rgb(90, 65, 45), 1, true)
}

///|
/// 18 Grammar Lab: three procedural plants advancing through growth steps.
pub fn labs_draw_grammar(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_grammar_demo_bg, surface)
  let step = 1 + @math.floor(t * 0.7).to_int() % 4
  let yaw = t * 0.18
  let plant_camera = OrbitCamera::new(56.0, 116.0, yaw, 0.72, 0.9)
  let tree_camera = OrbitCamera::new(160.0, 116.0, -yaw * 0.8, 0.72, 0.8)
  let coral_camera = OrbitCamera::new(264.0, 116.0, yaw * 0.65, 0.76, 0.9)
  draw_grammar_plant(
    surface,
    plant_camera,
    g_grammar_plant_steps[step],
    1.0,
    rgb(105, 72, 42),
    rgb(65, 190, 85),
    28,
  )
  draw_grammar_plant(
    surface,
    tree_camera,
    g_grammar_tree_steps[step],
    1.0,
    rgb(125, 88, 52),
    rgb(85, 175, 75),
    32,
  )
  draw_grammar_plant(
    surface,
    coral_camera,
    g_grammar_coral_steps[step],
    1.0,
    rgb(170, 95, 105),
    rgb(240, 130, 150),
    24,
  )
  let label = "STEP " + step.to_string()
  ignore(draw_text(surface, 144, 120, label, c_steel, 1))
}

///|
/// 19 Grid Lab: raw/smoothed scalar fields and isolate cleanup.
pub fn labs_draw_grid(
  surface : Surface,
  _params : LabParams,
  _time : Double,
  _context : LabRenderContext,
) -> Unit {
  copy_surface(g_grid_demo_bg, surface)
  draw_grid_field(
    surface,
    g_grid_raw,
    8,
    24,
    3,
    rgb(20, 35, 55),
    rgb(80, 190, 170),
  )
  draw_grid_outline(surface, g_grid_raw, 8, 24, 3, 0.08, rgb(120, 170, 210))
  draw_grid_field(
    surface,
    g_grid_smooth,
    112,
    24,
    3,
    rgb(35, 30, 55),
    rgb(190, 110, 190),
  )
  draw_grid_outline(
    surface,
    g_grid_smooth,
    112,
    24,
    3,
    0.04,
    rgb(230, 160, 220),
  )
  draw_grid_field(
    surface,
    g_grid_cleanup_before,
    216,
    24,
    3,
    rgb(60, 35, 35),
    rgb(180, 80, 70),
  )
  draw_grid_field(
    surface,
    g_grid_cleanup_after,
    216,
    24,
    3,
    rgb(25, 50, 40),
    rgb(90, 210, 130),
  )
  draw_grid_outline(
    surface,
    g_grid_cleanup_after,
    216,
    24,
    3,
    0.02,
    rgb(160, 240, 190),
  )
  ignore(draw_text(surface, 8, 116, "COTANGENT / GRID WEIGHTS", c_steel, 1))
  ignore(draw_text(surface, 216, 116, "ISOLATES + HOLES", c_steel, 1))
}

///|
/// 20 Geometry Lab: slice planes, camera frustum and plane join/meet.
pub fn labs_draw_geometry(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_geometry_demo_bg, surface)
  let camera = OrbitCamera::new(56.0, 104.0, t * 0.22, 0.68, 7.0)
  let plane_colors : FixedArray[Int32] = FixedArray::from_array([
    c_cyan, c_blue, c_orange,
  ])
  for z in 0..<3 {
    let plane = slice_plane(z.to_double())
    let color = plane_colors[z]
    for i in -4..<=4 {
      geometry_project_line(
        surface,
        camera,
        Vec3::new(i.to_double(), -4.0, z.to_double()),
        Vec3::new(i.to_double(), 4.0, z.to_double()),
        color,
        1,
      )
      geometry_project_line(
        surface,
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
      surface,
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
      surface,
      screen_camera,
      corners[i],
      corners[(i + 1) % 4],
      c_steel,
      1,
    )
    geometry_project_line(
      surface,
      screen_camera,
      corners[i + 4],
      corners[(i + 1) % 4 + 4],
      c_steel,
      1,
    )
    geometry_project_line(
      surface,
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
      surface,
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
    surface,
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
  draw_circle(surface, round_int(p.x), round_int(p.y), 3, c_white, true)
}

///|
/// 21 Flame Lab: fixed-seed fractal-flame sprite variants.
pub fn labs_draw_flame(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_flame_demo_bg, surface)
  let variant = @math.floor(t * 0.4).to_int() % 2
  draw_sprite(surface, g_flame_spiral[variant], 8, 36, 1, false, false)
  draw_sprite(surface, g_flame_coral[variant], 112, 36, 1, false, false)
  draw_sprite(surface, g_flame_galaxy[variant], 216, 36, 1, false, false)
  stroke_rect(surface, 8, 36, 96, 64, rgb(35, 48, 72), 1)
  stroke_rect(surface, 112, 36, 96, 64, rgb(35, 48, 72), 1)
  stroke_rect(surface, 216, 36, 96, 64, rgb(35, 48, 72), 1)
  ignore(
    draw_text(
      surface, 8, 112, "FIXED SEED / FIXED SAMPLES / LOG DENSITY", c_steel, 1,
    ),
  )
}

///|
/// 22 HQ Lab: nearest-neighbour and edge-aware 4x pixel-art scaling.
pub fn labs_draw_hq(
  surface : Surface,
  _params : LabParams,
  _time : Double,
  _context : LabRenderContext,
) -> Unit {
  copy_surface(g_hq_bg, surface)
  draw_sprite(surface, g_hq_nearest_sprite, 8, 29, 4, false, false)
  draw_sprite(surface, g_hq_scaled_sprite, 164, 29, 1, false, false)
}
