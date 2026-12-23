///|
/// Small deterministic 3D vector type for grammar turtles and geometry tools.
pub struct Vec3 {
  x : Double
  y : Double
  z : Double
}

///|
pub fn Vec3::new(x : Double, y : Double, z : Double) -> Vec3 {
  { x, y, z, }
}

///|
pub fn Vec3::zero() -> Vec3 {
  Vec3::new(0.0, 0.0, 0.0)
}

///|
pub fn Vec3::add(a : Vec3, b : Vec3) -> Vec3 {
  Vec3::new(a.x + b.x, a.y + b.y, a.z + b.z)
}

///|
pub fn Vec3::sub(a : Vec3, b : Vec3) -> Vec3 {
  Vec3::new(a.x - b.x, a.y - b.y, a.z - b.z)
}

///|
pub fn Vec3::scale(a : Vec3, value : Double) -> Vec3 {
  Vec3::new(a.x * value, a.y * value, a.z * value)
}

///|
pub fn Vec3::dot(a : Vec3, b : Vec3) -> Double {
  a.x * b.x + a.y * b.y + a.z * b.z
}

///|
pub fn Vec3::cross(a : Vec3, b : Vec3) -> Vec3 {
  Vec3::new(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}

///|
pub fn Vec3::length_squared(self : Vec3) -> Double {
  self.x * self.x + self.y * self.y + self.z * self.z
}

///|
pub fn Vec3::length(self : Vec3) -> Double {
  self.length_squared().sqrt()
}

///|
pub fn Vec3::normalize(self : Vec3) -> Vec3 {
  let length = self.length()
  if length <= 0.000001 {
    Vec3::new(0.0, 0.0, 1.0)
  } else {
    Vec3::scale(self, 1.0 / length)
  }
}

///|
pub fn Vec3::lerp(a : Vec3, b : Vec3, t : Double) -> Vec3 {
  let k = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
  Vec3::new(a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k, a.z + (b.z - a.z) * k)
}

///|
/// Rodrigues rotation around a unit or non-unit axis.
pub fn Vec3::rotate_axis(self : Vec3, axis : Vec3, angle : Double) -> Vec3 {
  let unit = axis.normalize()
  let cos_a = @math.cos(angle)
  let sin_a = @math.sin(angle)
  let dot = Vec3::dot(unit, self)
  let cross = Vec3::cross(unit, self)
  Vec3::add(
    Vec3::add(Vec3::scale(self, cos_a), Vec3::scale(cross, sin_a)),
    Vec3::scale(unit, dot * (1.0 - cos_a)),
  )
}

///|
pub fn Vec3::to_array(self : Vec3) -> (Double, Double, Double) {
  (self.x, self.y, self.z)
}
