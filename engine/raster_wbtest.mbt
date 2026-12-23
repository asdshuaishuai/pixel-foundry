///|
test "line continuity and clipping" {
  let s = Surface::new(16, 16)
  draw_line(s, 0, 0, 7, 3, rgb(255, 0, 0))
  let mut count = 0
  for i in 0..<s.pixels.length() {
    if s.pixels[i] == rgb(255, 0, 0) {
      count += 1
    }
  }
  assert_eq(count, 8)
  assert_eq(s.get_pixel(0, 0), rgb(255, 0, 0))
  assert_eq(s.get_pixel(7, 3), rgb(255, 0, 0))
  let s2 = Surface::new(8, 8)
  draw_line(s2, -4, 0, 3, 0, rgb(0, 255, 0))
  assert_eq(s2.get_pixel(0, 0), rgb(0, 255, 0))
  assert_eq(s2.get_pixel(3, 0), rgb(0, 255, 0))
  draw_line_thick(s2, 0, 0, 0, 7, rgb(0, 255, 0), 3)
  assert_eq(s2.get_pixel(1, 3), rgb(0, 255, 0))
}

///|
test "visible rectangle intersection uses Int64 endpoints" {
  let s = Surface::new(16, 16)
  s.set_clip(2, 3, 4, 5)
  match
    visible_rect_bounds(s, -2147483648L, -2147483648L, 2147483647L, 2147483647L) {
    Some(rect) => {
      assert_eq(rect.x0, 2)
      assert_eq(rect.y0, 3)
      assert_eq(rect.x1, 6)
      assert_eq(rect.y1, 8)
    }
    None => assert_true(false)
  }
  match visible_rect(s, 2147483647, 0, 1, 1) {
    Some(_) => assert_true(false)
    None => ()
  }
  match visible_rect(s, -2, -3, 5, 7) {
    Some(rect) => {
      assert_eq(rect.x0, 2)
      assert_eq(rect.y0, 3)
      assert_eq(rect.x1, 3)
      assert_eq(rect.y1, 4)
    }
    None => assert_true(false)
  }
}

///|
test "long lines are geometrically clipped" {
  let s = Surface::new(16, 16)
  draw_line(s, -1000000000, -1000000000, 1000000000, 1000000000, rgb(255, 0, 0))
  let mut diagonal = 0
  for i in 0..<16 {
    if s.get_pixel(i, i) == rgb(255, 0, 0) {
      diagonal += 1
    }
  }
  assert_eq(diagonal, 16)
}

///|
test "huge line thickness stays bounded" {
  let thick = Surface::new(16, 16)
  draw_line_thick(
    thick,
    -1000000000,
    -1000000000,
    1000000000,
    1000000000,
    rgb(0, 255, 0),
    2147483647,
  )
  for i in 0..<thick.pixels.length() {
    assert_eq(thick.pixels[i], rgb(0, 255, 0))
  }
}

///|
test "huge filled ellipses visit only visible rows" {
  let s = Surface::new(16, 16)
  draw_ellipse(s, 0, 0, 1000000000, 1000000000, rgb(255, 0, 0), true)
  for i in 0..<s.pixels.length() {
    assert_eq(s.pixels[i], rgb(255, 0, 0))
  }
}

///|
test "rect, circle, ellipse and polygon primitives" {
  let s = Surface::new(32, 32)
  stroke_rect(s, 2, 3, 6, 4, rgb(255, 0, 0), 1)
  assert_eq(s.get_pixel(2, 3), rgb(255, 0, 0))
  assert_eq(s.get_pixel(7, 6), rgb(255, 0, 0))
  assert_eq(s.get_pixel(4, 4), TRANSPARENT)
  draw_circle(s, 20, 8, 4, rgb(0, 0, 255), true)
  assert_eq(s.get_pixel(20, 8), rgb(0, 0, 255))
  assert_eq(s.get_pixel(25, 8), TRANSPARENT)
  draw_ellipse(s, 8, 22, 5, 3, rgb(0, 255, 0), true)
  assert_eq(s.get_pixel(8, 22), rgb(0, 255, 0))
  assert_eq(s.get_pixel(13, 22), rgb(0, 255, 0))
  assert_eq(s.get_pixel(8, 26), TRANSPARENT)
  let p = Surface::new(24, 24)
  draw_polygon(p, [4, 4, 16, 4, 4, 16], rgb(0, 255, 0), true)
  assert_eq(p.get_pixel(6, 6), rgb(0, 255, 0))
  assert_eq(p.get_pixel(15, 15), TRANSPARENT)
  assert_eq(p.get_pixel(4, 4), rgb(0, 255, 0))
}

///|
test "flood fill and Bayer dithering" {
  let s = Surface::new(12, 12)
  stroke_rect(s, 1, 1, 10, 10, rgb(0, 0, 0), 1)
  flood_fill(s, 5, 5, rgb(255, 0, 0))
  assert_eq(s.get_pixel(5, 5), rgb(255, 0, 0))
  assert_eq(s.get_pixel(2, 2), rgb(255, 0, 0))
  assert_eq(s.get_pixel(9, 9), rgb(255, 0, 0))
  assert_eq(s.get_pixel(0, 0), TRANSPARENT)
  assert_eq(s.get_pixel(1, 1), rgb(0, 0, 0))
  let d = Surface::new(8, 8)
  dither_rect(d, 0, 0, 4, 4, rgb(255, 255, 255), 0.25)
  assert_eq(d.get_pixel(0, 0), rgb(255, 255, 255))
  let mut count = 0
  for i in 0..<d.pixels.length() {
    if d.pixels[i] == rgb(255, 255, 255) {
      count += 1
    }
  }
  assert_eq(count, 4)
}

///|

///|
test "flood fill no-op blends return immediately" {
  let s = Surface::new(8, 8)
  s.fill_rect(0, 0, 8, 8, rgb(255, 0, 0))
  flood_fill(s, 0, 0, rgba(0, 0, 0, 0))
  for i in 0..<s.pixels.length() {
    assert_eq(s.pixels[i], rgb(255, 0, 0))
  }
  flood_fill(s, 3, 3, rgba(255, 0, 0, 1))
  for i in 0..<s.pixels.length() {
    assert_eq(s.pixels[i], rgb(255, 0, 0))
  }
  flood_fill(s, 7, 7, rgba(255, 0, 0, 128))
  for i in 0..<s.pixels.length() {
    assert_eq(s.pixels[i], rgb(255, 0, 0))
  }
}

///|
test "translucent primitives blend each pixel once" {
  let a = rgba(255, 0, 0, 128)
  let s = Surface::new(32, 32)
  stroke_rect(s, 4, 4, 12, 8, a, 2)
  assert_eq(s.get_pixel(4, 4), a)
  assert_eq(s.get_pixel(15, 4), a)
  assert_eq(s.get_pixel(4, 11), a)
  assert_eq(s.get_pixel(15, 11), a)
  assert_eq(s.get_pixel(10, 4), a)
  assert_eq(s.get_pixel(4, 8), a)
  assert_eq(s.get_pixel(9, 7), TRANSPARENT)
  for i in 0..<s.pixels.length() {
    let c = s.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
    }
  }
  let circle = Surface::new(40, 40)
  draw_circle(circle, 20, 20, 7, a, false)
  assert_eq(circle.get_pixel(27, 20), a)
  assert_eq(circle.get_pixel(20, 27), a)
  assert_eq(circle.get_pixel(20, 13), a)
  for i in 0..<circle.pixels.length() {
    let c = circle.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
    }
  }
  let ellipse = Surface::new(40, 40)
  draw_ellipse(ellipse, 20, 20, 8, 5, a, false)
  assert_eq(ellipse.get_pixel(28, 20), a)
  assert_eq(ellipse.get_pixel(20, 25), a)
  assert_eq(ellipse.get_pixel(20, 15), a)
  for i in 0..<ellipse.pixels.length() {
    let c = ellipse.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
    }
  }
  let poly = Surface::new(32, 32)
  draw_polygon(poly, [4, 4, 16, 4, 4, 16], a, true)
  assert_eq(poly.get_pixel(4, 4), a)
  assert_eq(poly.get_pixel(10, 4), a)
  assert_eq(poly.get_pixel(6, 6), a)
  for i in 0..<poly.pixels.length() {
    let c = poly.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
    }
  }
  let outline = Surface::new(32, 32)
  draw_polygon(outline, [4, 4, 16, 4, 4, 16], a, false)
  assert_eq(outline.get_pixel(4, 4), a)
  for i in 0..<outline.pixels.length() {
    let c = outline.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
    }
  }
  let seg = Surface::new(32, 32)
  draw_polygon(seg, [4, 4, 16, 4], a, false)
  let mut seg_count = 0
  for i in 0..<seg.pixels.length() {
    let c = seg.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
      seg_count += 1
    }
  }
  assert_eq(seg_count, 13)
  let thick = Surface::new(24, 24)
  draw_line_thick(thick, 4, 8, 18, 8, a, 3)
  assert_eq(thick.get_pixel(10, 7), a)
  assert_eq(thick.get_pixel(10, 8), a)
  assert_eq(thick.get_pixel(10, 9), a)
  for i in 0..<thick.pixels.length() {
    let c = thick.pixels[i]
    if alpha_of(c) != 0 {
      assert_eq(alpha_of(c), 128)
    }
  }
}
