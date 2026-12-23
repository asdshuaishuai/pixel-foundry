///|
let g_warp_sample : FixedArray[Double] = FixedArray::make(9, 0.0)

///|
#export_name("pf_warp_sample_ptr")
pub fn pf_warp_sample_ptr() -> FixedArray[Double] {
  g_warp_sample
}

///|
/// Evaluate a warp preset and store:
/// [x, y, j00, j01, j10, j11, nx, ny, nz].
#export_name("pf_warp_sample")
pub fn pf_warp_sample(
  preset : Int32,
  x : Double,
  y : Double,
  seed : Int32,
  strength : Double,
) -> Unit {
  let ops = warp_preset(preset)
  let (px, py) = warp_eval(ops, x, y)
  let (nx, ny, nz) = warp_normal(ops, x, y, seed, strength)
  g_warp_sample[0] = px.value
  g_warp_sample[1] = py.value
  g_warp_sample[2] = px.dx
  g_warp_sample[3] = px.dy
  g_warp_sample[4] = py.dx
  g_warp_sample[5] = py.dy
  g_warp_sample[6] = nx
  g_warp_sample[7] = ny
  g_warp_sample[8] = nz
}

///|
#export_name("pf_canvas_warp_rect")
pub fn pf_canvas_warp_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  preset : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  draw_warped_rect(
    g_canvas,
    x,
    y,
    w,
    h,
    warp_preset(preset),
    scale,
    seed,
    color_a,
    color_b,
  )
}
