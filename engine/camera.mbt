///|
/// Orthographic orbit camera for pixel-3D stages: yaw rotates the whole world
/// around the vertical axis, `elevation` is the vertical squash of the ground
/// plane (0.7 ~ 45-degree downward view), `zoom` is screen pixels per world
/// unit on the ground plane, and world z is a pixel height above that plane
/// (not scaled by zoom, matching slice-stack lift). Camera rotation is exactly
/// the sprite-stack turntable yaw, so every slice-stack entity stays
/// consistently oriented with its world transform.
pub struct OrbitCamera {
  mut yaw : Double
  mut elevation : Double
  mut zoom : Double
  mut origin_x : Double
  mut origin_y : Double
  mut target_x : Double
  mut target_y : Double
}

///|
pub fn OrbitCamera::new(
  origin_x : Double,
  origin_y : Double,
  yaw : Double,
  elevation : Double,
  zoom : Double,
) -> OrbitCamera {
  {
    yaw,
    elevation: if elevation < 0.1 {
      0.1
    } else {
      elevation
    },
    zoom,
    origin_x,
    origin_y,
    target_x: 0.0,
    target_y: 0.0,
  }
}

///|
pub fn OrbitCamera::set_orbit(
  self : OrbitCamera,
  yaw : Double,
  elevation : Double,
) -> Unit {
  self.yaw = yaw
  self.elevation = if elevation < 0.1 { 0.1 } else { elevation }
}

///|
pub fn OrbitCamera::set_origin(
  self : OrbitCamera,
  x : Double,
  y : Double,
) -> Unit {
  self.origin_x = x
  self.origin_y = y
}

///|
pub fn OrbitCamera::set_target(
  self : OrbitCamera,
  x : Double,
  y : Double,
) -> Unit {
  self.target_x = x
  self.target_y = y
}

///|
pub fn OrbitCamera::set_zoom(self : OrbitCamera, zoom : Double) -> Unit {
  self.zoom = zoom
}

///|
pub struct ProjectedPoint {
  x : Double
  y : Double
  depth : Double
}

///|
fn orbit_project(
  self : OrbitCamera,
  cos_yaw : Double,
  sin_yaw : Double,
  wx : Double,
  wy : Double,
  wz : Double,
) -> ProjectedPoint {
  let dx = wx - self.target_x
  let dy = wy - self.target_y
  let rx = dx * cos_yaw - dy * sin_yaw
  let ry = dx * sin_yaw + dy * cos_yaw
  {
    x: self.origin_x + rx * self.zoom,
    y: self.origin_y + ry * self.elevation * self.zoom - wz,
    depth: ry,
  }
}

///|
/// World point -> screen point + painter depth. World x is screen-right,
/// world y is screen-down/into the ground plane, world z lifts up in pixel
/// height units. `depth` is the world y component facing the viewer (after
/// yaw): larger values are closer and paint later. Zoom scales the ground
/// x/y projection only; z and slice lifts stay in pixels.
pub fn OrbitCamera::project(
  self : OrbitCamera,
  wx : Double,
  wy : Double,
  wz : Double,
) -> ProjectedPoint {
  orbit_project(self, @math.cos(self.yaw), @math.sin(self.yaw), wx, wy, wz)
}
