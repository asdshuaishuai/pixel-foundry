///|
let g_curve_in : FixedArray[Double] = FixedArray::make(512, 0.0)

///|
let g_curve_out : FixedArray[Double] = FixedArray::make(4096, 0.0)

///|
let g_curve_out_count : FixedArray[Int32] = FixedArray::make(1, 0)

///|
#export_name("pf_curve_in_ptr")
pub fn pf_curve_in_ptr() -> FixedArray[Double] {
  g_curve_in
}

///|
#export_name("pf_curve_out_ptr")
pub fn pf_curve_out_ptr() -> FixedArray[Double] {
  g_curve_out
}

///|
#export_name("pf_curve_out_count")
pub fn pf_curve_out_count() -> Int32 {
  g_curve_out_count[0]
}

///|
fn curve_input(count : Int32, closed : Bool) -> Polyline2 {
  let n = if count < 0 { 0 } else if count > 256 { 256 } else { count }
  let values = FixedArray::make(n * 2, 0.0)
  for i in 0..<(n * 2) {
    values[i] = g_curve_in[i]
  }
  Polyline2::from_interleaved(values, closed)
}

///|
fn curve_store(poly : Polyline2) -> Int32 {
  let n = if poly.points.length() > 2048 { 2048 } else { poly.points.length() }
  g_curve_out_count[0] = n
  for i in 0..<n {
    g_curve_out[i * 2] = poly.points[i].x
    g_curve_out[i * 2 + 1] = poly.points[i].y
  }
  n
}

///|
#export_name("pf_curve_length")
pub fn pf_curve_length(count : Int32, closed : Int32) -> Double {
  polyline_length(curve_input(count, closed != 0))
}

///|
#export_name("pf_curve_resample")
pub fn pf_curve_resample(
  count : Int32,
  closed : Int32,
  spacing : Double,
) -> Int32 {
  curve_store(resample_polyline(curve_input(count, closed != 0), spacing))
}

///|
#export_name("pf_curve_simplify")
pub fn pf_curve_simplify(
  count : Int32,
  closed : Int32,
  tolerance : Double,
) -> Int32 {
  curve_store(simplify_polyline(curve_input(count, closed != 0), tolerance))
}

///|
#export_name("pf_curve_offset")
pub fn pf_curve_offset(
  count : Int32,
  closed : Int32,
  distance : Double,
) -> Int32 {
  curve_store(offset_polyline(curve_input(count, closed != 0), distance))
}

///|
#export_name("pf_curve_frechet")
pub fn pf_curve_frechet(count_a : Int32, count_b : Int32) -> Double {
  let na = if count_a < 0 { 0 } else if count_a > 256 { 256 } else { count_a }
  let nb = if count_b < 0 { 0 } else if count_b > 256 { 256 } else { count_b }
  if na + nb > 256 {
    return 1.0e30
  }
  let a_values = FixedArray::make(na * 2, 0.0)
  let b_values = FixedArray::make(nb * 2, 0.0)
  for i in 0..<(na * 2) {
    a_values[i] = g_curve_in[i]
  }
  for i in 0..<(nb * 2) {
    b_values[i] = g_curve_in[na * 2 + i]
  }
  frechet_distance_linf(
    Polyline2::from_interleaved(a_values, false),
    Polyline2::from_interleaved(b_values, false),
  )
}

///|
#export_name("pf_canvas_dashed_polyline")
pub fn pf_canvas_dashed_polyline(
  count : Int32,
  closed : Int32,
  dash : Double,
  gap : Double,
  phase : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_polyline_dashed(
    g_canvas,
    curve_input(count, closed != 0),
    dash,
    gap,
    phase,
    color,
    thickness,
  )
}
