///|
/// Homogeneous projective point used by the exterior-algebra style join/meet
/// helpers. These tools are intentionally outside the hot rendering path.
pub struct HPoint {
  x : Double
  y : Double
  z : Double
  w : Double
}

///|
/// Plane equation `x*x + y*y + z*z + w = 0`.
pub struct HPlane {
  x : Double
  y : Double
  z : Double
  w : Double
}

///|
/// Plücker line: `moment = point × direction`.
pub struct HLine {
  direction : Vec3
  moment : Vec3
}

///|
pub fn HPoint::new(x : Double, y : Double, z : Double, w : Double) -> HPoint {
  { x, y, z, w, }
}

///|
pub fn HPoint::from_vec(point : Vec3) -> HPoint {
  HPoint::new(point.x, point.y, point.z, 1.0)
}

///|
pub fn HPlane::new(x : Double, y : Double, z : Double, w : Double) -> HPlane {
  { x, y, z, w, }
}

///|
pub fn HPlane::normal(self : HPlane) -> Vec3 {
  Vec3::new(self.x, self.y, self.z)
}

///|
pub fn HLine::new(direction : Vec3, moment : Vec3) -> HLine {
  { direction, moment, }
}

///|
pub fn HLine::closest_point(self : HLine) -> Vec3 {
  if !projective_line_is_valid(self) || projective_vec_is_zero(self.direction) {
    return Vec3::zero()
  }
  let length_squared = self.direction.length_squared()
  if projective_is_finite(length_squared) && length_squared > 0.0 {
    let point = Vec3::scale(
      Vec3::cross(self.direction, self.moment),
      1.0 / length_squared,
    )
    if projective_vec_is_finite(point) {
      return point
    }
  }
  let unit = projective_unit_line(self)
  let unit_length_squared = unit.direction.length_squared()
  if unit_length_squared <= 0.0 || !projective_is_finite(unit_length_squared) {
    return Vec3::zero()
  }
  let point = Vec3::scale(
    Vec3::cross(unit.direction, unit.moment),
    1.0 / unit_length_squared,
  )
  if projective_vec_is_finite(point) {
    point
  } else {
    Vec3::zero()
  }
}
