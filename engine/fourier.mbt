///|
/// Reconstruct a closed contour from its discrete Fourier coefficients. Input
/// points are treated as complex samples z = x + i*y; the renderer keeps the
/// symmetric frequencies -K..K, preserving the real-valued contour.
pub fn draw_fourier_contour(
  surface : Surface,
  points : FixedArray[Int32],
  terms : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let count = points.length() / 2
  if count < 4 {
    return
  }
  let harmonics = if terms < 1 { 1 } else if terms > 64 { 64 } else { terms }
  let max_frequency = if harmonics < count / 2 { harmonics } else { count / 2 }
  let coefficient_count = max_frequency * 2 + 1
  let coefficients = FixedArray::make(coefficient_count, (0.0, 0.0))
  let mut center_x = 0.0
  let mut center_y = 0.0
  for i in 0..<count {
    center_x += points[i * 2].to_double()
    center_y += points[i * 2 + 1].to_double()
  }
  center_x /= count.to_double()
  center_y /= count.to_double()
  for coefficient_index in 0..<coefficient_count {
    let k = coefficient_index - max_frequency
    let mut real = 0.0
    let mut imag = 0.0
    for i in 0..<count {
      let angle = 6.283185307179586 *
        k.to_double() *
        i.to_double() /
        count.to_double()
      let cos_a = @math.cos(angle)
      let sin_a = @math.sin(angle)
      let x = points[i * 2].to_double() - center_x
      let y = points[i * 2 + 1].to_double() - center_y
      real += x * cos_a + y * sin_a
      imag += y * cos_a - x * sin_a
    }
    coefficients[coefficient_index] = (
      real / count.to_double(),
      imag / count.to_double(),
    )
  }
  let samples = if count < 128 { 128 } else { count }
  let output = FixedArray::make((samples + 1) * 2, 0)
  for sample in 0..<(samples + 1) {
    let t = sample.to_double() / samples.to_double()
    let mut x = 0.0
    let mut y = 0.0
    for coefficient_index in 0..<coefficient_count {
      let k = coefficient_index - max_frequency
      let (real, imag) = coefficients[coefficient_index]
      let angle = 6.283185307179586 * k.to_double() * t
      let cos_a = @math.cos(angle)
      let sin_a = @math.sin(angle)
      x += real * cos_a - imag * sin_a
      y += real * sin_a + imag * cos_a
    }
    output[sample * 2] = round_int(x + center_x)
    output[sample * 2 + 1] = round_int(y + center_y)
  }
  draw_polyline(surface, output, color, thickness, false)
}
