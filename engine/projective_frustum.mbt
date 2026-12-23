///|
/// A six-plane projective light/view frustum.
pub struct Frustum3 {
  planes : FixedArray[HPlane]
}

///|
pub fn slice_plane(z : Double) -> HPlane {
  HPlane::new(0.0, 0.0, 1.0, -z)
}

///|
pub fn frustum_from_camera(
  eye : Vec3,
  target : Vec3,
  up_hint : Vec3,
  fov_degrees : Double,
  aspect : Double,
  near : Double,
  far : Double,
) -> Frustum3 {
  let forward = Vec3::sub(target, eye).normalize()
  let right = Vec3::cross(forward, up_hint).normalize()
  let up = Vec3::cross(right, forward).normalize()
  let fov = if fov_degrees < 1.0 {
    1.0
  } else if fov_degrees > 179.0 {
    179.0
  } else {
    fov_degrees
  }
  let tan_half = @math.tan(fov * 0.008726646259971648)
  let ratio = if aspect <= 0.000001 { 1.0 } else { aspect }
  let near_distance = if near <= 0.000001 { 0.000001 } else { near }
  let far_distance = if far <= near_distance {
    near_distance + 0.000001
  } else {
    far
  }
  let near_point = Vec3::add(eye, Vec3::scale(forward, near_distance))
  let far_point = Vec3::add(eye, Vec3::scale(forward, far_distance))
  let near_plane = HPlane::new(
    -forward.x,
    -forward.y,
    -forward.z,
    Vec3::dot(forward, near_point),
  )
  let far_plane = HPlane::new(
    forward.x,
    forward.y,
    forward.z,
    -Vec3::dot(forward, far_point),
  )
  let left_normal = Vec3::add(
    Vec3::scale(right, -1.0),
    Vec3::scale(forward, -tan_half * ratio),
  ).normalize()
  let right_normal = Vec3::add(right, Vec3::scale(forward, -tan_half * ratio)).normalize()
  let top_normal = Vec3::add(up, Vec3::scale(forward, -tan_half)).normalize()
  let bottom_normal = Vec3::add(
    Vec3::scale(up, -1.0),
    Vec3::scale(forward, -tan_half),
  ).normalize()
  let planes : FixedArray[HPlane] = FixedArray::from_array([
    near_plane,
    far_plane,
    HPlane::new(
      left_normal.x,
      left_normal.y,
      left_normal.z,
      -Vec3::dot(left_normal, eye),
    ),
    HPlane::new(
      right_normal.x,
      right_normal.y,
      right_normal.z,
      -Vec3::dot(right_normal, eye),
    ),
    HPlane::new(
      top_normal.x,
      top_normal.y,
      top_normal.z,
      -Vec3::dot(top_normal, eye),
    ),
    HPlane::new(
      bottom_normal.x,
      bottom_normal.y,
      bottom_normal.z,
      -Vec3::dot(bottom_normal, eye),
    ),
  ])
  { planes, }
}

///|
pub fn frustum_contains(frustum : Frustum3, point : HPoint) -> Bool {
  if !projective_point_is_valid(point) || point.w == 0.0 {
    return false
  }
  for plane in frustum.planes {
    if !projective_plane_is_valid(plane) {
      return false
    }
  }
  for plane in frustum.planes {
    if point_plane_distance(point, plane) > 0.000001 {
      return false
    }
  }
  true
}

///|
pub fn frustum_intersects_sphere(
  frustum : Frustum3,
  center : Vec3,
  radius : Double,
) -> Bool {
  if !projective_vec_is_finite(center) ||
    !projective_is_finite(radius) ||
    radius < 0.0 {
    return false
  }
  for plane in frustum.planes {
    if !projective_plane_is_valid(plane) {
      return false
    }
  }
  let point = HPoint::from_vec(center)
  for plane in frustum.planes {
    if point_plane_distance(point, plane) > radius {
      return false
    }
  }
  true
}
