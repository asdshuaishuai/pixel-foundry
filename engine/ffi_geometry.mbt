///|
let g_geometry_output : FixedArray[Double] = FixedArray::make(8, 0.0)

///|
#export_name("pf_geometry_output_ptr")
pub fn pf_geometry_output_ptr() -> FixedArray[Double] {
  g_geometry_output
}

///|
#export_name("pf_geometry_plane_from_points")
pub fn pf_geometry_plane_from_points(
  ax : Double,
  ay : Double,
  az : Double,
  aw : Double,
  bx : Double,
  by : Double,
  bz : Double,
  bw : Double,
  cx : Double,
  cy : Double,
  cz : Double,
  cw : Double,
) -> Int32 {
  match
    plane_from_points(
      HPoint::new(ax, ay, az, aw),
      HPoint::new(bx, by, bz, bw),
      HPoint::new(cx, cy, cz, cw),
    ) {
    Some(plane) => {
      g_geometry_output[0] = plane.x
      g_geometry_output[1] = plane.y
      g_geometry_output[2] = plane.z
      g_geometry_output[3] = plane.w
      4
    }
    None => 0
  }
}

///|
#export_name("pf_geometry_join_points")
pub fn pf_geometry_join_points(
  ax : Double,
  ay : Double,
  az : Double,
  aw : Double,
  bx : Double,
  by : Double,
  bz : Double,
  bw : Double,
) -> Int32 {
  match join_points(HPoint::new(ax, ay, az, aw), HPoint::new(bx, by, bz, bw)) {
    Some(line) => {
      g_geometry_output[0] = line.direction.x
      g_geometry_output[1] = line.direction.y
      g_geometry_output[2] = line.direction.z
      g_geometry_output[3] = line.moment.x
      g_geometry_output[4] = line.moment.y
      g_geometry_output[5] = line.moment.z
      6
    }
    None => 0
  }
}

///|
#export_name("pf_geometry_meet_planes")
pub fn pf_geometry_meet_planes(
  ax : Double,
  ay : Double,
  az : Double,
  aw : Double,
  bx : Double,
  by : Double,
  bz : Double,
  bw : Double,
) -> Int32 {
  match meet_planes(HPlane::new(ax, ay, az, aw), HPlane::new(bx, by, bz, bw)) {
    Some(line) => {
      g_geometry_output[0] = line.direction.x
      g_geometry_output[1] = line.direction.y
      g_geometry_output[2] = line.direction.z
      g_geometry_output[3] = line.moment.x
      g_geometry_output[4] = line.moment.y
      g_geometry_output[5] = line.moment.z
      6
    }
    None => 0
  }
}

///|
#export_name("pf_geometry_point_plane_distance")
pub fn pf_geometry_point_plane_distance(
  px : Double,
  py : Double,
  pz : Double,
  pw : Double,
  ax : Double,
  ay : Double,
  az : Double,
  aw : Double,
) -> Double {
  point_plane_distance(HPoint::new(px, py, pz, pw), HPlane::new(ax, ay, az, aw))
}

///|
#export_name("pf_geometry_frustum_contains")
pub fn pf_geometry_frustum_contains(
  eye_x : Double,
  eye_y : Double,
  eye_z : Double,
  target_x : Double,
  target_y : Double,
  target_z : Double,
  up_x : Double,
  up_y : Double,
  up_z : Double,
  fov : Double,
  aspect : Double,
  near : Double,
  far : Double,
  point_x : Double,
  point_y : Double,
  point_z : Double,
  point_w : Double,
) -> Int32 {
  let frustum = frustum_from_camera(
    Vec3::new(eye_x, eye_y, eye_z),
    Vec3::new(target_x, target_y, target_z),
    Vec3::new(up_x, up_y, up_z),
    fov,
    aspect,
    near,
    far,
  )
  if frustum_contains(frustum, HPoint::new(point_x, point_y, point_z, point_w)) {
    1
  } else {
    0
  }
}
