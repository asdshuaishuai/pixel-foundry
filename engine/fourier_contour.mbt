///|
/// A closed contour represented by centred complex Fourier coefficients.
/// The DC term stays near zero; `center_x/center_y` carries translation.
pub struct FourierContour {
  count : Int32
  coefficients : FixedArray[Complex]
  center_x : Double
  center_y : Double
}

///|
fn fourier_empty() -> FourierContour {
  {
    count: 0,
    coefficients: FixedArray::make(0, Complex::new(0.0, 0.0)),
    center_x: 0.0,
    center_y: 0.0,
  }
}

///|
fn fourier_signed_frequency(index : Int32, count : Int32) -> Int32 {
  if index <= count / 2 {
    index
  } else {
    index - count
  }
}

///|
/// Resample a closed polyline at uniform arc-length intervals. The closing
/// point is omitted so the result remains a proper periodic sample sequence.
pub fn fourier_resample_closed(
  points : FixedArray[Double],
  sample_count : Int32,
) -> FixedArray[Double] {
  let input_count = points.length() / 2
  if input_count < 2 || sample_count < 2 {
    return FixedArray::make(0, 0.0)
  }
  let vertices : Array[Point2] = []
  for i in 0..<input_count {
    vertices.push(Point2::new(points[i * 2], points[i * 2 + 1]))
  }
  let poly = Polyline2::new(vertices, true)
  let lengths = polyline_cumulative_lengths(poly)
  let total = lengths[lengths.length() - 1]
  let output = FixedArray::make(sample_count * 2, 0.0)
  if total <= 0.000000000001 {
    for i in 0..<sample_count {
      output[i * 2] = points[0]
      output[i * 2 + 1] = points[1]
    }
    return output
  }
  let segments = polyline_segment_count(poly)
  let mut segment = 0
  for i in 0..<sample_count {
    let target = total * i.to_double() / sample_count.to_double()
    while segment + 1 < segments && target > lengths[segment + 1] {
      segment += 1
    }
    let point = if segment >= segments {
      poly.points[poly.points.length() - 1]
    } else {
      polyline_point_at_segment(poly, lengths, segment, target)
    }
    output[i * 2] = point.x
    output[i * 2 + 1] = point.y
  }
  output
}

///|
/// Analyse interleaved x/y points using a fixed radix-2 plan. The sample count
/// is rounded up to a power of two and clamped to 8..256.
pub fn FourierContour::from_points(
  points : FixedArray[Double],
  sample_count : Int32,
) -> FourierContour {
  let input_count = points.length() / 2
  if input_count < 3 {
    return fourier_empty()
  }
  let requested = if sample_count < 8 { input_count } else { sample_count }
  let n = fft_next_power_of_two(requested)
  let count = if n < 8 { 8 } else if n > 256 { 256 } else { n }
  let sampled = fourier_resample_closed(points, count)
  let mut center_x = 0.0
  let mut center_y = 0.0
  for i in 0..<count {
    center_x += sampled[i * 2]
    center_y += sampled[i * 2 + 1]
  }
  center_x /= count.to_double()
  center_y /= count.to_double()
  let input = FixedArray::make(count, Complex::new(0.0, 0.0))
  for i in 0..<count {
    input[i] = Complex::new(
      sampled[i * 2] - center_x,
      sampled[i * 2 + 1] - center_y,
    )
  }
  let plan = FftPlan::new(count)
  { count, coefficients: plan.forward(input), center_x, center_y, }
}

///|
pub fn FourierContour::count(self : FourierContour) -> Int32 {
  self.count
}

///|
/// Keep the symmetric low-frequency band -terms..terms. Higher bins are zeroed
/// without changing the plan size or the periodic closure.
pub fn FourierContour::low_pass(
  self : FourierContour,
  terms : Int32,
) -> FourierContour {
  if self.count == 0 {
    return self
  }
  let max_terms = if terms < 0 {
    0
  } else if terms > self.count / 2 {
    self.count / 2
  } else {
    terms
  }
  let coefficients = FixedArray::make(self.count, Complex::new(0.0, 0.0))
  for i in 0..<self.count {
    let frequency = fourier_signed_frequency(i, self.count)
    let abs_frequency = if frequency < 0 { -frequency } else { frequency }
    if abs_frequency <= max_terms {
      coefficients[i] = self.coefficients[i]
    }
  }
  { ..self, coefficients, }
}

///|
/// Evaluate the reconstructed complex contour at periodic phase t.
pub fn FourierContour::evaluate(self : FourierContour, t : Double) -> Point2 {
  if self.count == 0 {
    return Point2::new(self.center_x, self.center_y)
  }
  let mut re = 0.0
  let mut im = 0.0
  for i in 0..<self.count {
    let frequency = fourier_signed_frequency(i, self.count)
    let angle = 6.283185307179586 * frequency.to_double() * t
    let cos_a = @math.cos(angle)
    let sin_a = @math.sin(angle)
    let coefficient = self.coefficients[i]
    re += coefficient.re * cos_a - coefficient.im * sin_a
    im += coefficient.re * sin_a + coefficient.im * cos_a
  }
  let inv = 1.0 / self.count.to_double()
  Point2::new(self.center_x + re * inv, self.center_y + im * inv)
}

///|
/// Uniform samples including the repeated closing point. When the requested
/// sample count equals the FFT size this uses one inverse transform.
pub fn FourierContour::to_points(
  self : FourierContour,
  samples : Int32,
) -> FixedArray[Double] {
  if self.count == 0 || samples < 2 {
    return FixedArray::make(0, 0.0)
  }
  let output = FixedArray::make((samples + 1) * 2, 0.0)
  if samples == self.count {
    let restored = FftPlan::new(self.count).inverse(self.coefficients)
    for i in 0..<samples {
      output[i * 2] = self.center_x + restored[i].re
      output[i * 2 + 1] = self.center_y + restored[i].im
    }
  } else {
    for i in 0..<samples {
      let point = self.evaluate(i.to_double() / samples.to_double())
      output[i * 2] = point.x
      output[i * 2 + 1] = point.y
    }
  }
  output[samples * 2] = output[0]
  output[samples * 2 + 1] = output[1]
  output
}

///|
pub fn FourierContour::to_int_points(
  self : FourierContour,
  samples : Int32,
) -> FixedArray[Int32] {
  let values = self.to_points(samples)
  let output = FixedArray::make(values.length(), 0)
  for i in 0..<values.length() {
    output[i] = round_int(values[i])
  }
  output
}

///|
/// Linearly morph two periodic contours. Both are aligned to the same power-of-two
/// sample count before coefficient interpolation, preserving closure at every t.
pub fn fourier_morph(
  a : FourierContour,
  b : FourierContour,
  t : Double,
  terms : Int32,
) -> FourierContour {
  if a.count == 0 || b.count == 0 {
    return if a.count == 0 { b } else { a }
  }
  let target = if a.count > b.count { a.count } else { b.count }
  let left = if a.count == target {
    a
  } else {
    FourierContour::from_points(a.to_points(target), target)
  }
  let right = if b.count == target {
    b
  } else {
    FourierContour::from_points(b.to_points(target), target)
  }
  let k = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
  let coefficients = FixedArray::make(target, Complex::new(0.0, 0.0))
  for i in 0..<target {
    coefficients[i] = Complex::new(
      left.coefficients[i].re +
      (right.coefficients[i].re - left.coefficients[i].re) * k,
      left.coefficients[i].im +
      (right.coefficients[i].im - left.coefficients[i].im) * k,
    )
  }
  FourierContour::low_pass(
    {
      count: target,
      coefficients,
      center_x: left.center_x + (right.center_x - left.center_x) * k,
      center_y: left.center_y + (right.center_y - left.center_y) * k,
    },
    terms,
  )
}

///|
/// FFT-backed closed contour renderer. The legacy DFT function remains the
/// reference path and keeps its existing pixel goldens.
pub fn draw_fourier_contour_fft(
  surface : Surface,
  points : FixedArray[Int32],
  terms : Int32,
  color : Int32,
  thickness : Int32,
  samples : Int32,
) -> Unit {
  let values = FixedArray::make(points.length(), 0.0)
  for i in 0..<points.length() {
    values[i] = points[i].to_double()
  }
  let contour = FourierContour::from_points(values, samples).low_pass(terms)
  draw_polyline(surface, contour.to_int_points(samples), color, thickness, true)
}

///|
/// Draw the epicycle chain at phase t and return the reconstructed point.
pub fn draw_fourier_epicycles(
  surface : Surface,
  contour : FourierContour,
  t : Double,
  color : Int32,
  thickness : Int32,
) -> Point2 {
  if contour.count == 0 {
    return Point2::new(0.0, 0.0)
  }
  let max_terms = contour.count / 2
  let first_frequency = -((contour.count - 1) / 2)
  let mut x = contour.center_x
  let mut y = contour.center_y
  for frequency in first_frequency..<(max_terms + 1) {
    let index = if frequency < 0 {
      contour.count + frequency
    } else {
      frequency
    }
    let coefficient = Complex::scale(
      contour.coefficients[index],
      1.0 / contour.count.to_double(),
    )
    let radius = coefficient.magnitude()
    if radius < 0.000000001 {
      continue
    }
    let angle = @math.atan2(coefficient.im, coefficient.re) +
      6.283185307179586 * frequency.to_double() * t
    let next_x = x + @math.cos(angle) * radius
    let next_y = y + @math.sin(angle) * radius
    draw_line_thick(
      surface,
      round_int(x),
      round_int(y),
      round_int(next_x),
      round_int(next_y),
      color,
      thickness,
    )
    if radius >= 1.0 {
      draw_circle(
        surface,
        round_int(x),
        round_int(y),
        round_int(radius),
        color,
        false,
      )
    }
    x = next_x
    y = next_y
  }
  draw_circle(surface, round_int(x), round_int(y), 2, color, true)
  Point2::new(x, y)
}
