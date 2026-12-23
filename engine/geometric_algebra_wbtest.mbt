///|
fn ga_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn ga_assert_close(actual : Double, expected : Double) -> Unit raise {
  assert_true(ga_abs(actual - expected) < 0.000001)
}

///|
fn ga_assert_vec_close(actual : Vec3, expected : Vec3) -> Unit raise {
  ga_assert_close(actual.x, expected.x)
  ga_assert_close(actual.y, expected.y)
  ga_assert_close(actual.z, expected.z)
}

///|
test "ProjectiveGeometry: plane from points and slice plane" {
  let a = HPoint::from_vec(Vec3::new(0.0, 0.0, 2.0))
  let b = HPoint::from_vec(Vec3::new(1.0, 0.0, 2.0))
  let c = HPoint::from_vec(Vec3::new(0.0, 1.0, 2.0))
  let plane = plane_from_points(a, b, c).unwrap_or(slice_plane(0.0))
  assert_true(ga_abs(point_plane_distance(a, plane)) < 0.000001)
  assert_true(
    ga_abs(
      point_plane_distance(HPoint::from_vec(Vec3::new(4.0, 5.0, 2.0)), plane),
    ) <
    0.000001,
  )
  assert_true(
    ga_abs(
      point_plane_distance(HPoint::from_vec(Vec3::new(4.0, 5.0, 5.0)), plane) -
      3.0,
    ) <
    0.000001,
  )
}

///|
test "ProjectiveGeometry: point join and line-plane meet round trip" {
  let a = HPoint::from_vec(Vec3::new(0.0, 1.0, 0.0))
  let b = HPoint::from_vec(Vec3::new(2.0, 1.0, 0.0))
  let line = join_points(a, b).unwrap_or(
    HLine::new(Vec3::new(1.0, 0.0, 0.0), Vec3::zero()),
  )
  let closest = line.closest_point()
  assert_true(ga_abs(closest.x) < 0.000001)
  assert_true(ga_abs(closest.y - 1.0) < 0.000001)
  let hit = meet_line_plane(line, HPlane::new(1.0, 0.0, 0.0, -1.0)).unwrap_or(
    HPoint::new(0.0, 0.0, 0.0, 0.0),
  )
  assert_true(ga_abs(hit.x - 1.0) < 0.000001)
  assert_true(ga_abs(hit.y - 1.0) < 0.000001)
  assert_true(ga_abs(hit.z) < 0.000001)
}

///|
test "ProjectiveGeometry: plane meet produces Plücker line" {
  let x_plane = HPlane::new(1.0, 0.0, 0.0, -1.0)
  let y_plane = HPlane::new(0.0, 1.0, 0.0, -2.0)
  let line = meet_planes(x_plane, y_plane).unwrap_or(
    HLine::new(Vec3::zero(), Vec3::zero()),
  )
  let point = line.closest_point()
  assert_true(ga_abs(point.x - 1.0) < 0.000001)
  assert_true(ga_abs(point.y - 2.0) < 0.000001)
  assert_true(ga_abs(point.z) < 0.000001)
  assert_true(meet_planes(x_plane, HPlane::new(2.0, 0.0, 0.0, -2.0)) is None)
}

///|
test "ProjectiveGeometry: light frustum contains and sphere intersection" {
  let eye = Vec3::new(0.0, 0.0, 0.0)
  let target = Vec3::new(0.0, 0.0, -1.0)
  let frustum = frustum_from_camera(
    eye,
    target,
    Vec3::new(0.0, 1.0, 0.0),
    60.0,
    1.0,
    0.1,
    20.0,
  )
  assert_true(
    frustum_contains(frustum, HPoint::from_vec(Vec3::new(0.0, 0.0, -5.0))),
  )
  assert_true(
    !frustum_contains(frustum, HPoint::from_vec(Vec3::new(0.0, 0.0, 1.0))),
  )
  assert_true(
    !frustum_contains(frustum, HPoint::from_vec(Vec3::new(20.0, 0.0, -5.0))),
  )
  assert_true(
    frustum_intersects_sphere(frustum, Vec3::new(0.0, 0.0, -5.0), 0.5),
  )
  assert_true(
    !frustum_intersects_sphere(frustum, Vec3::new(20.0, 0.0, -5.0), 0.5),
  )
}

///|
test "ProjectiveGeometry: invalid and nonfinite points are rejected" {
  let plane = HPlane::new(1.0, 0.0, 0.0, -1.0)
  let point = HPoint::from_vec(Vec3::new(1.0, 0.0, 0.0))
  let zero = HPoint::new(0.0, 0.0, 0.0, 0.0)
  let nan = 0.0 / 0.0
  let infinity = 1.0 / 0.0
  assert_eq(point_plane_distance(zero, plane), 1.0e30)
  assert_eq(
    point_plane_distance(HPoint::new(nan, 0.0, 0.0, 1.0), plane),
    1.0e30,
  )
  assert_eq(
    point_plane_distance(HPoint::new(0.0, 0.0, 0.0, 0.0), plane),
    1.0e30,
  )
  assert_eq(
    point_plane_distance(point, HPlane::new(0.0, 0.0, 0.0, 1.0)),
    1.0e30,
  )
  assert_true(join_points(zero, point) is None)
  assert_true(
    plane_from_points(zero, point, HPoint::from_vec(Vec3::new(0.0, 1.0, 0.0)))
    is None,
  )
  assert_true(meet_planes(HPlane::new(0.0, 0.0, 0.0, 0.0), plane) is None)
  assert_true(
    meet_line_plane(HLine::new(Vec3::zero(), Vec3::zero()), plane) is None,
  )

  let frustum = frustum_from_camera(
    Vec3::zero(),
    Vec3::new(0.0, 0.0, -1.0),
    Vec3::new(0.0, 1.0, 0.0),
    60.0,
    1.0,
    0.1,
    20.0,
  )
  assert_true(!frustum_contains(frustum, zero))
  assert_true(!frustum_contains(frustum, HPoint::new(nan, 0.0, 0.0, 1.0)))
  assert_true(!frustum_contains(frustum, HPoint::new(infinity, 0.0, 0.0, 1.0)))
  assert_true(
    !frustum_intersects_sphere(frustum, Vec3::new(nan, 0.0, 0.0), 1.0),
  )
  assert_true(!frustum_intersects_sphere(frustum, Vec3::zero(), nan))
  assert_true(!frustum_intersects_sphere(frustum, Vec3::zero(), -1.0))

  let invalid_frustum : Frustum3 = {
    planes: FixedArray::from_array([HPlane::new(0.0, 0.0, 0.0, 0.0)]),
  }
  assert_true(!frustum_contains(invalid_frustum, point))
  assert_true(!frustum_intersects_sphere(invalid_frustum, Vec3::zero(), 1.0e30))
}

///|
test "ProjectiveGeometry: relative degeneracy checks are scale invariant" {
  let origin = HPoint::from_vec(Vec3::zero())
  assert_true(
    join_points(origin, HPoint::new(0.0000000000001, 0.0, 0.0, 1.0)) is None,
  )
  let nearby = HPoint::new(0.000000001, 0.0, 0.0, 1.0)
  let base_line = join_points(origin, nearby).unwrap_or(
    HLine::new(Vec3::zero(), Vec3::zero()),
  )
  let tiny_nearby = HPoint::new(
    nearby.x * 1.0e-120,
    nearby.y * 1.0e-120,
    nearby.z * 1.0e-120,
    nearby.w * 1.0e-120,
  )
  let tiny_line = join_points(origin, tiny_nearby).unwrap_or(
    HLine::new(Vec3::zero(), Vec3::zero()),
  )
  ga_assert_vec_close(base_line.closest_point(), tiny_line.closest_point())

  let x_plane = HPlane::new(1.0, 0.0, 0.0, -1.0)
  let y_plane = HPlane::new(0.0, 1.0, 0.0, -2.0)
  let base = meet_planes(x_plane, y_plane).unwrap_or(
    HLine::new(Vec3::zero(), Vec3::zero()),
  )
  let tiny = meet_planes(
    HPlane::new(1.0e-120, 0.0, 0.0, -1.0e-120),
    HPlane::new(0.0, 1.0e120, 0.0, -2.0e120),
  ).unwrap_or(HLine::new(Vec3::zero(), Vec3::zero()))
  ga_assert_vec_close(base.closest_point(), tiny.closest_point())
  assert_true(
    meet_planes(x_plane, HPlane::new(1.0, 0.0000000000001, 0.0, -2.0)) is None,
  )
}

///|
test "ProjectiveGeometry: plane construction survives homogeneous scaling" {
  let a = HPoint::from_vec(Vec3::new(0.0, 0.0, 2.0))
  let b = HPoint::from_vec(Vec3::new(1.0, 0.0, 2.0))
  let c = HPoint::from_vec(Vec3::new(0.0, 1.0, 2.0))
  let base = plane_from_points(a, b, c).unwrap_or(slice_plane(0.0))
  let base_normal = base.normal().normalize()
  let base_offset = base.w / base.normal().length()
  for
    scale in FixedArray::from_array([
      1.0e-300, 1.0e-120, 1.0e-9, 1.0, 1.0e9, 1.0e120, 1.0e300,
    ]) {
    let scaled = plane_from_points(
      HPoint::new(a.x * scale, a.y * scale, a.z * scale, a.w * scale),
      HPoint::new(b.x * scale, b.y * scale, b.z * scale, b.w * scale),
      HPoint::new(c.x * scale, c.y * scale, c.z * scale, c.w * scale),
    ).unwrap_or(slice_plane(0.0))
    ga_assert_vec_close(scaled.normal().normalize(), base_normal)
    ga_assert_close(scaled.w / scaled.normal().length(), base_offset)
  }
}

///|
test "ProjectiveGeometry: point-plane distance is scale invariant" {
  let point = HPoint::new(2.0, -1.0, 3.0, 1.0)
  let plane = HPlane::new(1.0, 2.0, 3.0, -10.0)
  let expected = point_plane_distance(point, plane)
  for
    point_scale in FixedArray::from_array([
      1.0e-300, 1.0e-120, 1.0e-9, 1.0, 1.0e9, 1.0e120, 1.0e300,
    ]) {
    for
      plane_scale in FixedArray::from_array([
        1.0e-300, 1.0e-120, 1.0e-9, 1.0, 1.0e9, 1.0e120, 1.0e300,
      ]) {
      let scaled_point = HPoint::new(
        point.x * point_scale,
        point.y * point_scale,
        point.z * point_scale,
        point.w * point_scale,
      )
      let scaled_plane = HPlane::new(
        plane.x * plane_scale,
        plane.y * plane_scale,
        plane.z * plane_scale,
        plane.w * plane_scale,
      )
      ga_assert_close(
        point_plane_distance(scaled_point, scaled_plane),
        expected,
      )
    }
  }
}

///|
test "ProjectiveGeometry: line-plane meet is scale invariant" {
  let line = join_points(
    HPoint::from_vec(Vec3::new(0.0, 1.0, 0.0)),
    HPoint::from_vec(Vec3::new(2.0, 1.0, 0.0)),
  ).unwrap_or(HLine::new(Vec3::zero(), Vec3::zero()))
  let plane = HPlane::new(1.0, 0.0, 0.0, -1.0)
  let expected = meet_line_plane(line, plane).unwrap_or(zero_point())
  for
    line_scale in FixedArray::from_array([
      1.0e-300, 1.0e-120, 1.0, 1.0e120, 1.0e300,
    ]) {
    for
      plane_scale in FixedArray::from_array([
        1.0e-300, 1.0e-120, 1.0, 1.0e120, 1.0e300,
      ]) {
      let scaled_line = HLine::new(
        Vec3::scale(line.direction, line_scale),
        Vec3::scale(line.moment, line_scale),
      )
      let scaled_plane = HPlane::new(
        plane.x * plane_scale,
        plane.y * plane_scale,
        plane.z * plane_scale,
        plane.w * plane_scale,
      )
      let hit = meet_line_plane(scaled_line, scaled_plane).unwrap_or(
        zero_point(),
      )
      ga_assert_close(hit.x / hit.w, expected.x / expected.w)
      ga_assert_close(hit.y / hit.w, expected.y / expected.w)
      ga_assert_close(hit.z / hit.w, expected.z / expected.w)
    }
  }
}

///|
fn zero_point() -> HPoint {
  HPoint::new(0.0, 0.0, 0.0, 1.0)
}
