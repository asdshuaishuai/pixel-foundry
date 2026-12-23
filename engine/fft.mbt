///|
/// Minimal complex value used by the deterministic radix-2 FFT.
pub struct Complex {
  re : Double
  im : Double
}

///|
pub fn Complex::new(re : Double, im : Double) -> Complex {
  { re, im, }
}

///|
pub fn Complex::add(a : Complex, b : Complex) -> Complex {
  Complex::new(a.re + b.re, a.im + b.im)
}

///|
pub fn Complex::sub(a : Complex, b : Complex) -> Complex {
  Complex::new(a.re - b.re, a.im - b.im)
}

///|
pub fn Complex::mul(a : Complex, b : Complex) -> Complex {
  Complex::new(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re)
}

///|
pub fn Complex::scale(a : Complex, value : Double) -> Complex {
  Complex::new(a.re * value, a.im * value)
}

///|
pub fn Complex::magnitude_squared(self : Complex) -> Double {
  self.re * self.re + self.im * self.im
}

///|
pub fn Complex::magnitude(self : Complex) -> Double {
  self.magnitude_squared().sqrt()
}

///|
pub fn fft_next_power_of_two(value : Int32) -> Int32 {
  let mut n = if value < 2 { 2 } else { value }
  n -= 1
  n = n | (n >> 1)
  n = n | (n >> 2)
  n = n | (n >> 4)
  n = n | (n >> 8)
  n = n | (n >> 16)
  n + 1
}

///|
/// Reusable radix-2 plan with bit-reversal and forward twiddle tables.
pub struct FftPlan {
  size : Int32
  bit_reverse : FixedArray[Int32]
  twiddle_re : FixedArray[Double]
  twiddle_im : FixedArray[Double]
}

///|
pub fn FftPlan::new(size : Int32) -> FftPlan {
  let n = fft_next_power_of_two(size)
  let reversed = FixedArray::make(n, 0)
  for i in 0..<n {
    let mut value = i
    let mut rev = 0
    let mut remaining = n
    while remaining > 1 {
      rev = (rev << 1) | (value & 1)
      value = value >> 1
      remaining = remaining >> 1
    }
    reversed[i] = rev
  }
  let twiddle_re = FixedArray::make(n / 2, 0.0)
  let twiddle_im = FixedArray::make(n / 2, 0.0)
  for i in 0..<(n / 2) {
    let angle = -6.283185307179586 * i.to_double() / n.to_double()
    twiddle_re[i] = @math.cos(angle)
    twiddle_im[i] = @math.sin(angle)
  }
  { size: n, bit_reverse: reversed, twiddle_re, twiddle_im, }
}

///|
fn fft_transform(
  plan : FftPlan,
  input : FixedArray[Complex],
  inverse : Bool,
) -> FixedArray[Complex] {
  let n = plan.size
  if input.length() != n {
    return FixedArray::make(0, Complex::new(0.0, 0.0))
  }
  let output = FixedArray::make(n, Complex::new(0.0, 0.0))
  for i in 0..<n {
    output[i] = input[plan.bit_reverse[i]]
  }
  let mut width = 2
  while width <= n {
    let half = width / 2
    let step = n / width
    for start in 0..<n {
      if start % width != 0 {
        continue
      }
      for j in 0..<half {
        let twiddle_index = j * step
        let wr = plan.twiddle_re[twiddle_index]
        let wi = plan.twiddle_im[twiddle_index]
        let w = if inverse {
          Complex::new(wr, -wi)
        } else {
          Complex::new(wr, wi)
        }
        let even = output[start + j]
        let odd = Complex::mul(output[start + j + half], w)
        output[start + j] = Complex::add(even, odd)
        output[start + j + half] = Complex::sub(even, odd)
      }
    }
    width *= 2
  }
  if inverse {
    let inv = 1.0 / n.to_double()
    for i in 0..<n {
      output[i] = Complex::scale(output[i], inv)
    }
  }
  output
}

///|
pub fn FftPlan::forward(
  self : FftPlan,
  input : FixedArray[Complex],
) -> FixedArray[Complex] {
  fft_transform(self, input, false)
}

///|
pub fn FftPlan::inverse(
  self : FftPlan,
  input : FixedArray[Complex],
) -> FixedArray[Complex] {
  fft_transform(self, input, true)
}

///|
/// Naive O(n^2) DFT kept as an independent reference for tests and callers
/// that need to inspect the direct definition.
pub fn dft_forward(input : FixedArray[Complex]) -> FixedArray[Complex] {
  let n = input.length()
  let output = FixedArray::make(n, Complex::new(0.0, 0.0))
  for k in 0..<n {
    let mut re = 0.0
    let mut im = 0.0
    for i in 0..<n {
      let angle = -6.283185307179586 *
        k.to_double() *
        i.to_double() /
        n.to_double()
      let cos_a = @math.cos(angle)
      let sin_a = @math.sin(angle)
      re += input[i].re * cos_a - input[i].im * sin_a
      im += input[i].re * sin_a + input[i].im * cos_a
    }
    output[k] = Complex::new(re, im)
  }
  output
}
