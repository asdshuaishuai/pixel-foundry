///|
fn fft_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
test "FFT: power-of-two planning" {
  assert_eq(fft_next_power_of_two(0), 2)
  assert_eq(fft_next_power_of_two(3), 4)
  assert_eq(fft_next_power_of_two(8), 8)
  assert_eq(fft_next_power_of_two(9), 16)
  assert_eq(fft_next_power_of_two(1000), 1024)
}

///|
test "FFT: radix-2 matches naive DFT" {
  let input = FixedArray::from_array([
    Complex::new(1.0, 2.0),
    Complex::new(-3.0, 0.5),
    Complex::new(4.0, -1.0),
    Complex::new(0.25, 0.75),
    Complex::new(-2.0, 3.0),
    Complex::new(1.5, -0.5),
    Complex::new(0.0, 1.0),
    Complex::new(2.0, 2.0),
  ])
  let fast = FftPlan::new(8).forward(input)
  let direct = dft_forward(input)
  for i in 0..<8 {
    assert_true(fft_abs(fast[i].re - direct[i].re) < 0.000000001)
    assert_true(fft_abs(fast[i].im - direct[i].im) < 0.000000001)
  }
}

///|
test "FFT: inverse round trip and impulse spectrum" {
  let input = FixedArray::make(16, Complex::new(0.0, 0.0))
  for i in 0..<16 {
    input[i] = Complex::new(
      @math.sin(i.to_double() * 0.7),
      @math.cos(i.to_double() * 0.3),
    )
  }
  let plan = FftPlan::new(16)
  let restored = plan.inverse(plan.forward(input))
  for i in 0..<16 {
    assert_true(fft_abs(restored[i].re - input[i].re) < 0.000000001)
    assert_true(fft_abs(restored[i].im - input[i].im) < 0.000000001)
  }
  let impulse = FixedArray::make(8, Complex::new(0.0, 0.0))
  impulse[0] = Complex::new(1.0, 0.0)
  let spectrum = FftPlan::new(8).forward(impulse)
  for i in 0..<8 {
    assert_true(fft_abs(spectrum[i].re - 1.0) < 0.000000001)
    assert_true(fft_abs(spectrum[i].im) < 0.000000001)
  }
}
