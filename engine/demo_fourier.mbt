///|
let g_fourier_demo : Surface = Surface::new(320, 132)

///|
fn fourier_double_points(values : FixedArray[Int32]) -> FixedArray[Double] {
  let output = FixedArray::make(values.length(), 0.0)
  for i in 0..<values.length() {
    output[i] = values[i].to_double()
  }
  output
}

///|
fn fourier_offset_points(
  points : FixedArray[Double],
  dx : Double,
  dy : Double,
) -> FixedArray[Double] {
  let output = FixedArray::make(points.length(), 0.0)
  for i in 0..<(points.length() / 2) {
    output[i * 2] = points[i * 2] + dx
    output[i * 2 + 1] = points[i * 2 + 1] + dy
  }
  output
}

///|
fn fourier_star() -> FixedArray[Int32] {
  let output = FixedArray::make(24, 0)
  for i in 0..<12 {
    let angle = -1.5707963267948966 + i.to_double() * 6.283185307179586 / 12.0
    let radius = if i % 2 == 0 { 30.0 } else { 14.0 }
    output[i * 2] = round_int(@math.cos(angle) * radius)
    output[i * 2 + 1] = round_int(@math.sin(angle) * radius)
  }
  output
}

///|
fn fourier_square_points() -> FixedArray[Int32] {
  FixedArray::from_array([-22, -22, 22, -22, 22, 22, -22, 22])
}

///|
let g_fourier_star_d : FixedArray[Double] = fourier_double_points(
  fourier_star(),
)

///|
let g_fourier_square_d : FixedArray[Double] = fourier_double_points(
  fourier_square_points(),
)

///|
let g_fourier_star_contour : FourierContour = FourierContour::from_points(
  g_fourier_star_d, 64,
)

///|
let g_fourier_square_contour : FourierContour = FourierContour::from_points(
  g_fourier_square_d, 64,
)

///|
let g_fourier_epi_contour : FourierContour = FourierContour::from_points(
  fourier_offset_points(g_fourier_star_d, 250.0, 70.0),
  64,
)

///|
fn build_fourier_demo_bg() -> Surface {
  let surface = Surface::new(320, 132)
  surface.clear(rgb(7, 11, 22))
  draw_grid(surface, 0, 0, 320, 132, 16, rgb(18, 27, 45))
  ignore(draw_text(surface, 8, 6, "FFT MORPH", c_steel, 1))
  ignore(draw_text(surface, 208, 6, "EPICYCLES", c_steel, 1))
  surface
}

///|
let g_fourier_demo_bg : Surface = build_fourier_demo_bg()

///|
fn render_fourier_demo(t : Double) -> Unit {
  copy_surface(g_fourier_demo_bg, g_fourier_demo)
  let blend = 0.5 + @math.sin(t * 0.45) * 0.5
  let morphed = fourier_morph(
    g_fourier_star_contour, g_fourier_square_contour, blend, 7,
  )
  let ghost_a = fourier_offset_points(
    g_fourier_star_contour.low_pass(7).to_points(96),
    80.0,
    72.0,
  )
  let ghost_b = fourier_offset_points(
    g_fourier_square_contour.low_pass(7).to_points(96),
    80.0,
    72.0,
  )
  let ghost_a_int = FixedArray::make(ghost_a.length(), 0)
  let ghost_b_int = FixedArray::make(ghost_b.length(), 0)
  for i in 0..<ghost_a.length() {
    ghost_a_int[i] = round_int(ghost_a[i])
    ghost_b_int[i] = round_int(ghost_b[i])
  }
  draw_polyline(g_fourier_demo, ghost_a_int, rgb(45, 65, 92), 1, true)
  draw_polyline(g_fourier_demo, ghost_b_int, rgb(35, 55, 78), 1, true)
  let points = fourier_offset_points(morphed.to_points(96), 80.0, 72.0)
  let output = FixedArray::make(points.length(), 0)
  for i in 0..<points.length() {
    output[i] = round_int(points[i])
  }
  draw_polyline(g_fourier_demo, output, c_cyan, 2, true)
  let phase_raw = t * 0.12
  let phase = phase_raw - @math.floor(phase_raw)
  let epicycles = g_fourier_epi_contour.low_pass(6)
  ignore(draw_fourier_epicycles(g_fourier_demo, epicycles, phase, c_orange, 1))
  let trace = epicycles.to_int_points(96)
  draw_polyline(g_fourier_demo, trace, rgb(90, 65, 45), 1, true)
}
