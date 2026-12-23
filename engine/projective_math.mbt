///|
fn projective_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn projective_is_finite(value : Double) -> Bool {
  value == value && value - value == 0.0
}

///|
fn projective_vec_is_finite(value : Vec3) -> Bool {
  projective_is_finite(value.x) &&
  projective_is_finite(value.y) &&
  projective_is_finite(value.z)
}

///|
fn projective_vec_is_zero(value : Vec3) -> Bool {
  value.x == 0.0 && value.y == 0.0 && value.z == 0.0
}

///|
fn projective_vec_max_abs(value : Vec3) -> Double {
  let mut scale = projective_abs(value.x)
  if projective_abs(value.y) > scale {
    scale = projective_abs(value.y)
  }
  if projective_abs(value.z) > scale {
    scale = projective_abs(value.z)
  }
  scale
}

///|
fn projective_point_max_abs(point : HPoint) -> Double {
  let mut scale = projective_vec_max_abs(Vec3::new(point.x, point.y, point.z))
  if projective_abs(point.w) > scale {
    scale = projective_abs(point.w)
  }
  scale
}

///|
fn projective_point_length(point : HPoint) -> Double {
  let x = point.x * point.x
  let y = point.y * point.y
  let z = point.z * point.z
  let w = point.w * point.w
  (x + y + z + w).sqrt()
}

///|
fn projective_plane_max_abs(plane : HPlane) -> Double {
  let mut scale = projective_vec_max_abs(plane.normal())
  if projective_abs(plane.w) > scale {
    scale = projective_abs(plane.w)
  }
  scale
}

///|
fn projective_unit_point(point : HPoint) -> HPoint {
  let scale = projective_point_max_abs(point)
  if scale == 0.0 {
    HPoint::new(0.0, 0.0, 0.0, 0.0)
  } else {
    HPoint::new(
      point.x / scale,
      point.y / scale,
      point.z / scale,
      point.w / scale,
    )
  }
}

///|
fn projective_unit_plane(plane : HPlane) -> HPlane {
  let scale = projective_plane_max_abs(plane)
  if scale == 0.0 {
    HPlane::new(0.0, 0.0, 0.0, 0.0)
  } else {
    HPlane::new(
      plane.x / scale,
      plane.y / scale,
      plane.z / scale,
      plane.w / scale,
    )
  }
}

///|
fn projective_unit_line(line : HLine) -> HLine {
  let direction_scale = projective_vec_max_abs(line.direction)
  let moment_scale = projective_vec_max_abs(line.moment)
  let scale = if direction_scale > moment_scale {
    direction_scale
  } else {
    moment_scale
  }
  if scale == 0.0 {
    HLine::new(Vec3::zero(), Vec3::zero())
  } else {
    HLine::new(
      Vec3::new(
        line.direction.x / scale,
        line.direction.y / scale,
        line.direction.z / scale,
      ),
      Vec3::new(
        line.moment.x / scale,
        line.moment.y / scale,
        line.moment.z / scale,
      ),
    )
  }
}

///|
fn projective_point_is_valid(point : HPoint) -> Bool {
  projective_is_finite(point.x) &&
  projective_is_finite(point.y) &&
  projective_is_finite(point.z) &&
  projective_is_finite(point.w) &&
  projective_point_max_abs(point) > 0.0
}

///|
fn projective_plane_is_valid(plane : HPlane) -> Bool {
  projective_is_finite(plane.x) &&
  projective_is_finite(plane.y) &&
  projective_is_finite(plane.z) &&
  projective_is_finite(plane.w) &&
  !projective_vec_is_zero(plane.normal())
}

///|
fn projective_line_is_valid(line : HLine) -> Bool {
  projective_vec_is_finite(line.direction) &&
  projective_vec_is_finite(line.moment) &&
  (
    !projective_vec_is_zero(line.direction) ||
    !projective_vec_is_zero(line.moment)
  )
}

///|
fn projective_relative_is_zero(value : Double, reference : Double) -> Bool {
  if !projective_is_finite(value) ||
    !projective_is_finite(reference) ||
    reference <= 0.0 {
    true
  } else {
    projective_abs(value) <= 0.000000000001 * reference
  }
}

///|
fn projective_cross_is_degenerate(a : Vec3, b : Vec3, c : Vec3) -> Bool {
  let ab = Vec3::sub(b, a)
  let ac = Vec3::sub(c, a)
  if !projective_vec_is_finite(ab) || !projective_vec_is_finite(ac) {
    return true
  }
  let mut scale = projective_vec_max_abs(ab)
  if projective_vec_max_abs(ac) > scale {
    scale = projective_vec_max_abs(ac)
  }
  if scale == 0.0 {
    return true
  }
  let unit_ab = Vec3::new(ab.x / scale, ab.y / scale, ab.z / scale)
  let unit_ac = Vec3::new(ac.x / scale, ac.y / scale, ac.z / scale)
  let normal = Vec3::cross(unit_ab, unit_ac)
  projective_relative_is_zero(
    normal.length(),
    unit_ab.length() * unit_ac.length(),
  )
}

///|
fn projective_affine(point : HPoint) -> Vec3 {
  Vec3::new(point.x / point.w, point.y / point.w, point.z / point.w)
}

///|
fn projective_invalid_distance() -> Double {
  1.0e30
}
