///|
/// Interleaved complex/point scratch shared by the high-level Fourier SDK.
let g_fourier_input : FixedArray[Double] = FixedArray::make(2048, 0.0)

///|
let g_fourier_output : FixedArray[Double] = FixedArray::make(2048, 0.0)

///|
#export_name("pf_fourier_input_ptr")
pub fn pf_fourier_input_ptr() -> FixedArray[Double] {
  g_fourier_input
}

///|
#export_name("pf_fourier_output_ptr")
pub fn pf_fourier_output_ptr() -> FixedArray[Double] {
  g_fourier_output
}

///|
fn fourier_is_power_of_two(value : Int32) -> Bool {
  value >= 2 && (value & (value - 1)) == 0
}

///|
fn fourier_subarray(
  values : FixedArray[Double],
  start : Int32,
  count : Int32,
) -> FixedArray[Double] {
  let output = FixedArray::make(count * 2, 0.0)
  for i in 0..<(count * 2) {
    output[i] = values[start + i]
  }
  output
}

///|
/// Transform `count` interleaved complex values in the input scratch and write
/// the same layout to the output scratch. Returns 0 for invalid plans.
#export_name("pf_fourier_fft")
pub fn pf_fourier_fft(count : Int32) -> Int32 {
  if count > 256 || !fourier_is_power_of_two(count) {
    return 0
  }
  let input = FixedArray::make(count, Complex::new(0.0, 0.0))
  for i in 0..<count {
    input[i] = Complex::new(g_fourier_input[i * 2], g_fourier_input[i * 2 + 1])
  }
  let output = FftPlan::new(count).forward(input)
  for i in 0..<count {
    g_fourier_output[i * 2] = output[i].re
    g_fourier_output[i * 2 + 1] = output[i].im
  }
  count
}

///|
/// Reconstruct a closed contour from interleaved input points. Returns the
/// number of output points including the repeated closing point.
#export_name("pf_fourier_contour")
pub fn pf_fourier_contour(
  count : Int32,
  terms : Int32,
  samples : Int32,
) -> Int32 {
  if count < 3 || count > 1024 || samples < 2 || samples > 256 {
    return 0
  }
  let contour = FourierContour::from_points(g_fourier_input, samples).low_pass(
    terms,
  )
  let output = contour.to_points(samples)
  for i in 0..<output.length() {
    g_fourier_output[i] = output[i]
  }
  samples + 1
}

///|
/// Morph two interleaved contours stored back-to-back in the input scratch.
#export_name("pf_fourier_morph")
pub fn pf_fourier_morph(
  count_a : Int32,
  count_b : Int32,
  t : Double,
  terms : Int32,
  samples : Int32,
) -> Int32 {
  if count_a < 3 ||
    count_b < 3 ||
    count_a + count_b > 1024 ||
    samples < 2 ||
    samples > 256 {
    return 0
  }
  let analysis_count = fft_next_power_of_two(
    if count_a > count_b {
      count_a
    } else {
      count_b
    },
  )
  let a = FourierContour::from_points(
    fourier_subarray(g_fourier_input, 0, count_a),
    analysis_count,
  )
  let b = FourierContour::from_points(
    fourier_subarray(g_fourier_input, count_a * 2, count_b),
    analysis_count,
  )
  let output = fourier_morph(a, b, t, terms).to_points(samples)
  for i in 0..<output.length() {
    g_fourier_output[i] = output[i]
  }
  samples + 1
}
