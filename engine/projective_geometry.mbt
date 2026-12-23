///|
/// Join two homogeneous points into their Plücker line.
pub fn join_points(a : HPoint, b : HPoint) -> HLine? {
  if !projective_point_is_valid(a) || !projective_point_is_valid(b) {
    return None
  }
  let unit_a = projective_unit_point(a)
  let unit_b = projective_unit_point(b)
  let pa = Vec3::new(unit_a.x, unit_a.y, unit_a.z)
  let pb = Vec3::new(unit_b.x, unit_b.y, unit_b.z)
  let unit_direction = Vec3::sub(
    Vec3::scale(pa, unit_b.w),
    Vec3::scale(pb, unit_a.w),
  )
  let reference = projective_point_length(unit_a) *
    projective_point_length(unit_b)
  if projective_relative_is_zero(unit_direction.length(), reference) {
    return None
  }
  let raw_pa = Vec3::new(a.x, a.y, a.z)
  let raw_pb = Vec3::new(b.x, b.y, b.z)
  let direction = Vec3::sub(Vec3::scale(raw_pa, b.w), Vec3::scale(raw_pb, a.w))
  if projective_vec_is_finite(direction) {
    let moment = Vec3::cross(raw_pa, direction)
    if projective_vec_is_finite(moment) {
      return Some(HLine::new(direction, moment))
    }
  }
  Some(HLine::new(unit_direction, Vec3::cross(pa, unit_direction)))
}

///|
/// Meet two non-parallel planes into their Plücker intersection line.
pub fn meet_planes(a : HPlane, b : HPlane) -> HLine? {
  if !projective_plane_is_valid(a) || !projective_plane_is_valid(b) {
    return None
  }
  let na = a.normal()
  let nb = b.normal()
  let unit_a = projective_unit_plane(a)
  let unit_b = projective_unit_plane(b)
  let unit_na = unit_a.normal()
  let unit_nb = unit_b.normal()
  let unit_direction = Vec3::cross(unit_na, unit_nb)
  if projective_relative_is_zero(
      unit_direction.length(),
      unit_na.length() * unit_nb.length(),
    ) {
    return None
  }
  let direction = Vec3::cross(na, nb)
  let length_squared = direction.length_squared()
  if projective_vec_is_finite(direction) &&
    projective_is_finite(length_squared) &&
    length_squared > 0.0 {
    let point = Vec3::scale(
      Vec3::add(
        Vec3::scale(Vec3::cross(nb, direction), -a.w),
        Vec3::scale(Vec3::cross(direction, na), -b.w),
      ),
      1.0 / length_squared,
    )
    let moment = Vec3::cross(point, direction)
    if projective_vec_is_finite(point) && projective_vec_is_finite(moment) {
      return Some(HLine::new(direction, moment))
    }
  }
  let unit_length_squared = unit_direction.length_squared()
  if unit_length_squared <= 0.0 {
    return None
  }
  let point = Vec3::scale(
    Vec3::add(
      Vec3::scale(Vec3::cross(unit_nb, unit_direction), -unit_a.w),
      Vec3::scale(Vec3::cross(unit_direction, unit_na), -unit_b.w),
    ),
    1.0 / unit_length_squared,
  )
  if !projective_vec_is_finite(point) {
    return None
  }
  Some(HLine::new(unit_direction, Vec3::cross(point, unit_direction)))
}

///|
/// Meet a line and a plane into their homogeneous intersection point.
pub fn meet_line_plane(line : HLine, plane : HPlane) -> HPoint? {
  if !projective_line_is_valid(line) ||
    projective_vec_is_zero(line.direction) ||
    !projective_plane_is_valid(plane) {
    return None
  }
  let unit_line = projective_unit_line(line)
  let unit_plane = projective_unit_plane(plane)
  let unit_denominator = Vec3::dot(unit_line.direction, unit_plane.normal())
  if projective_relative_is_zero(
      unit_denominator,
      unit_line.direction.length() * unit_plane.normal().length(),
    ) {
    return None
  }
  let denominator = Vec3::dot(line.direction, plane.normal())
  let point = line.closest_point()
  let t = -(Vec3::dot(plane.normal(), point) + plane.w) / denominator
  let hit = Vec3::add(point, Vec3::scale(line.direction, t))
  if projective_is_finite(denominator) &&
    projective_is_finite(t) &&
    projective_vec_is_finite(hit) {
    return Some(HPoint::from_vec(hit))
  }
  let unit_point = unit_line.closest_point()
  let safe_denominator = Vec3::dot(unit_line.direction, unit_plane.normal())
  if safe_denominator == 0.0 {
    return None
  }
  let unit_t = -(Vec3::dot(unit_plane.normal(), unit_point) + unit_plane.w) /
    safe_denominator
  let unit_hit = Vec3::add(unit_point, Vec3::scale(unit_line.direction, unit_t))
  if !projective_vec_is_finite(unit_hit) {
    return None
  }
  Some(HPoint::from_vec(unit_hit))
}

///|
pub fn plane_from_points(a : HPoint, b : HPoint, c : HPoint) -> HPlane? {
  if !projective_point_is_valid(a) ||
    !projective_point_is_valid(b) ||
    !projective_point_is_valid(c) ||
    a.w == 0.0 ||
    b.w == 0.0 ||
    c.w == 0.0 {
    return None
  }
  let unit_a = projective_unit_point(a)
  let unit_b = projective_unit_point(b)
  let unit_c = projective_unit_point(c)
  let unit_pa = projective_affine(unit_a)
  let unit_pb = projective_affine(unit_b)
  let unit_pc = projective_affine(unit_c)
  if !projective_vec_is_finite(unit_pa) ||
    !projective_vec_is_finite(unit_pb) ||
    !projective_vec_is_finite(unit_pc) ||
    projective_cross_is_degenerate(unit_pa, unit_pb, unit_pc) {
    return None
  }
  let pa = projective_affine(a)
  let pb = projective_affine(b)
  let pc = projective_affine(c)
  if projective_vec_is_finite(pa) &&
    projective_vec_is_finite(pb) &&
    projective_vec_is_finite(pc) {
    let normal = Vec3::cross(Vec3::sub(pb, pa), Vec3::sub(pc, pa))
    if projective_vec_is_finite(normal) && !projective_vec_is_zero(normal) {
      let offset = -Vec3::dot(normal, pa)
      if projective_is_finite(offset) {
        return Some(HPlane::new(normal.x, normal.y, normal.z, offset))
      }
    }
  }
  let normal = Vec3::cross(
    Vec3::sub(unit_pb, unit_pa),
    Vec3::sub(unit_pc, unit_pa),
  )
  if !projective_vec_is_finite(normal) || projective_vec_is_zero(normal) {
    return None
  }
  let offset = -Vec3::dot(normal, unit_pa)
  if !projective_is_finite(offset) {
    return None
  }
  Some(HPlane::new(normal.x, normal.y, normal.z, offset))
}

///|
pub fn point_plane_distance(point : HPoint, plane : HPlane) -> Double {
  if !projective_point_is_valid(point) ||
    point.w == 0.0 ||
    !projective_plane_is_valid(plane) {
    return projective_invalid_distance()
  }
  let normal_length = plane.normal().length()
  let px = point.x / point.w
  let py = point.y / point.w
  let pz = point.z / point.w
  if projective_is_finite(normal_length) &&
    normal_length > 0.0 &&
    projective_is_finite(px) &&
    projective_is_finite(py) &&
    projective_is_finite(pz) {
    let distance = (plane.x * px + plane.y * py + plane.z * pz + plane.w) /
      normal_length
    if projective_is_finite(distance) {
      return distance
    }
  }
  let unit_point = projective_unit_point(point)
  let unit_plane = projective_unit_plane(plane)
  let unit_normal_length = unit_plane.normal().length()
  let denominator = unit_normal_length * projective_abs(unit_point.w)
  if denominator <= 0.0 || !projective_is_finite(denominator) {
    return projective_invalid_distance()
  }
  let numerator = Vec3::dot(
      unit_plane.normal(),
      Vec3::new(unit_point.x, unit_point.y, unit_point.z),
    ) +
    unit_plane.w * unit_point.w
  let distance = numerator / denominator
  if projective_is_finite(distance) {
    distance
  } else {
    projective_invalid_distance()
  }
}
