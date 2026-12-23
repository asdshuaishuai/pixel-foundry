///|
fn cc_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
test "polyline geometry: L∞ distance and Fréchet basics" {
  let a = Point2::new(0.0, 0.0)
  let b = Point2::new(10.0, 0.0)
  let p = Point2::new(5.0, 3.0)
  assert_eq(Point2::distance_linf(a, b), 10.0)
  assert_true(cc_abs(point_segment_distance_linf(p, a, b) - 3.0) < 0.000001)
  let diagonal = Point2::new(5.0, 5.0)
  assert_true(
    cc_abs(point_segment_distance_linf(diagonal, a, Point2::new(10.0, 10.0))) <
    0.000001,
  )

  let line = Polyline2::new([a, Point2::new(5.0, 0.0), b], false)
  let shortcut = Polyline2::new([a, b], false)
  assert_eq(frechet_distance_linf(line, line), 0.0)
  assert_eq(frechet_distance_linf(line, shortcut), 5.0)
  let raised = Polyline2::new([a, Point2::new(5.0, 4.0), b], false)
  assert_eq(frechet_distance_linf(raised, shortcut), 5.0)
}

///|
test "arc length: cumulative lengths, sampling and resampling" {
  let square = Polyline2::new(
    [
      Point2::new(0.0, 0.0),
      Point2::new(10.0, 0.0),
      Point2::new(10.0, 10.0),
      Point2::new(0.0, 10.0),
    ],
    true,
  )
  assert_eq(polyline_length(square), 40.0)
  let middle = polyline_point_at(square, 15.0)
  assert_true(cc_abs(middle.x - 10.0) < 0.000001)
  assert_true(cc_abs(middle.y - 5.0) < 0.000001)
  let wrapped = polyline_point_at(square, 45.0)
  assert_true(cc_abs(wrapped.x - 5.0) < 0.000001)
  assert_true(cc_abs(wrapped.y - 0.0) < 0.000001)

  let sampled = resample_polyline(square, 5.0)
  assert_eq(sampled.points.length(), 8)
  assert_true(sampled.closed)
  let open = Polyline2::new(
    [Point2::new(0.0, 0.0), Point2::new(10.0, 0.0)],
    false,
  )
  let offset = offset_polyline(open, 2.0)
  assert_true(cc_abs(offset.points[0].y - 2.0) < 0.000001)
  assert_true(cc_abs(offset.points[1].y - 2.0) < 0.000001)
}

///|
test "polyline simplification respects L∞ local-Fréchet tolerance" {
  let zigzag = Polyline2::new(
    [
      Point2::new(0.0, 0.0),
      Point2::new(5.0, 3.0),
      Point2::new(10.0, 0.0),
      Point2::new(15.0, 3.0),
      Point2::new(20.0, 0.0),
    ],
    false,
  )
  assert_true(polyline_chord_error(zigzag) > 2.0)
  let gentle = Polyline2::new(
    [
      Point2::new(0.0, 0.0),
      Point2::new(2.0, 0.2),
      Point2::new(4.0, -0.2),
      Point2::new(6.0, 0.1),
      Point2::new(8.0, 0.0),
      Point2::new(10.0, 0.0),
    ],
    false,
  )
  let simplified = simplify_polyline(gentle, 0.5)
  assert_true(simplified.points.length() < gentle.points.length())
  assert_true(
    frechet_distance_sampled_linf(gentle, simplified, 0.5) <= 0.500001,
  )

  let circle = Polyline2::new(
    [
      Point2::new(10.0, 0.0),
      Point2::new(7.0, 7.0),
      Point2::new(0.0, 10.0),
      Point2::new(-7.0, 7.0),
      Point2::new(-10.0, 0.0),
      Point2::new(-7.0, -7.0),
      Point2::new(0.0, -10.0),
      Point2::new(7.0, -7.0),
    ],
    true,
  )
  let simplified_circle = simplify_polyline(circle, 0.75)
  assert_true(simplified_circle.closed)
  assert_true(
    frechet_distance_sampled_linf(circle, simplified_circle, 0.75) <= 0.750001,
  )

  let open = Polyline2::new(
    [Point2::new(0.0, 0.0), Point2::new(10.0, 0.0)],
    false,
  )
  let surface = Surface::new(32, 32)
  draw_polyline_dashed(surface, open, 3.0, 2.0, 0.0, rgb(255, 255, 255), 1)
  assert_true(surface.get_pixel(1, 0) == rgb(255, 255, 255))
}
