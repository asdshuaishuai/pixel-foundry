///|
let g_sdf : Surface = Surface::new(320, 132)

///|
fn demo_heart_contour() -> Polyline2 {
  let points : Array[Point2] = []
  for i in 0..<32 {
    let theta = 6.283185307179586 * i.to_double() / 32.0
    let x = 16.0 * @math.sin(theta) * @math.sin(theta) * @math.sin(theta)
    let y = 13.0 * @math.cos(theta) -
      5.0 * @math.cos(2.0 * theta) -
      2.0 * @math.cos(3.0 * theta) -
      @math.cos(4.0 * theta)
    points.push(Point2::new(x, -y))
  }
  Polyline2::new(points, true)
}

///|
fn demo_star_contour() -> Polyline2 {
  let points : Array[Point2] = []
  for i in 0..<10 {
    let angle = -1.5707963267948966 + i.to_double() * 0.6283185307179586
    let radius = if i % 2 == 0 { 12.0 } else { 5.0 }
    points.push(
      Point2::new(@math.cos(angle) * radius, @math.sin(angle) * radius),
    )
  }
  Polyline2::new(points, true)
}

///|
fn demo_circle_contour() -> Polyline2 {
  let points : Array[Point2] = []
  for i in 0..<24 {
    let angle = 6.283185307179586 * i.to_double() / 24.0
    points.push(Point2::new(@math.cos(angle) * 10.0, @math.sin(angle) * 10.0))
  }
  Polyline2::new(points, true)
}

///|
fn draw_sdf_debug(
  surface : Surface,
  field : SdfField,
  x : Int32,
  y : Int32,
) -> Unit {
  for py in 0..<field.height {
    for px in 0..<field.width {
      let distance = sample_sdf(field, px.to_double(), py.to_double())
      let color = if distance < -1.0 {
        c_navy
      } else if distance < 0.0 {
        c_cyan
      } else if distance < 1.0 {
        c_ice
      } else if distance < 3.0 {
        c_teal
      } else {
        rgb(12, 18, 32)
      }
      surface.set_pixel(x + px, y + py, color)
    }
  }
}

///|
fn build_sdf_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(20, 30, 52))
  ignore(draw_text(s, 8, 6, "BAKE / SIGN", c_steel, 1))
  ignore(draw_text(s, 112, 6, "OUTLINE / GLOW", c_steel, 1))
  ignore(draw_text(s, 224, 6, "ATLAS", c_steel, 1))

  let heart = bake_sdf(demo_heart_contour(), 40, 40, 4)
  let star = bake_sdf(demo_star_contour(), 36, 36, 4)
  let circle = bake_sdf(demo_circle_contour(), 32, 32, 4)
  draw_sdf_debug(s, heart, 8, 24)
  draw_sdf_debug(s, star, 52, 24)
  draw_sdf_debug(s, circle, 88, 28)

  draw_sdf(s, heart, 116, 22, 1, c_red, 1.0, 5.0)
  draw_sdf(s, star, 160, 22, 1, c_yellow, 1.0, 4.0)
  draw_sdf(s, circle, 200, 28, 1, c_cyan, 1.0, 3.0)

  let atlas = build_sdf_atlas([heart, star, circle], 4, 96)
  let colors = [c_red, c_yellow, c_cyan]
  for i in 0..<atlas.entries.length() {
    let entry = atlas.entries[i]
    let field = if i == 0 { heart } else if i == 1 { star } else { circle }
    draw_sdf(s, field, 224 + entry.x, 24 + entry.y, 1, colors[i], 1.0, 2.0)
  }
  s
}

///|
let g_sdf_bg : Surface = build_sdf_bg()

///|
fn render_sdf(t : Double) -> Unit {
  copy_surface(g_sdf_bg, g_sdf)
  let pulse = 3.0 + @math.sin(t * 2.0) * 1.5
  let heart = bake_sdf(demo_heart_contour(), 40, 40, 4)
  draw_sdf(g_sdf, heart, 116, 22, 1, c_red, 1.0, pulse)
}
