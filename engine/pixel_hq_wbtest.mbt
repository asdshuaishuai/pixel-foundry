///|
test "PixelHQ: YUV similarity thresholds and alpha guards" {
  assert_true(hq_similar(rgb(30, 40, 50), rgb(30, 40, 50)))
  assert_true(hq_similar(rgb(100, 100, 100), rgb(108, 102, 104)))
  assert_true(hq_similar(TRANSPARENT, TRANSPARENT))
  assert_false(hq_similar(rgb(200, 40, 40), rgb(40, 80, 200)))
  assert_false(hq_similar(TRANSPARENT, rgb(30, 40, 50)))
  assert_false(hq_similar(rgba(255, 0, 0, 255), rgba(255, 0, 0, 1)))
  assert_true(hq_similar(rgba(255, 0, 0, 255), rgba(255, 0, 0, 248)))
}

///|
test "PixelHQ: flat surface scales exactly for 2x/3x/4x" {
  let src = Surface::new(4, 3)
  let color = rgb(31, 63, 127)
  src.fill_rect(0, 0, 4, 3, color)
  let mut factor = 2
  while factor <= 4 {
    match hq_scale(src, factor) {
      Some(out) => {
        assert_eq(out.width, 4 * factor)
        assert_eq(out.height, 3 * factor)
        for i in 0..<out.pixels.length() {
          assert_eq(out.pixels[i], color)
        }
      }
      None => assert_true(false)
    }
    factor += 1
  }
}

///|
test "PixelHQ: invalid factors and oversized results return None" {
  let src = Surface::new(4, 4)
  assert_true(hq_scale(src, 1) is None)
  assert_true(hq_scale(src, 5) is None)
  let wide = Surface::new(1025, 1)
  assert_true(hq_scale(wide, 4) is None)
  let tiny = Surface::new(1, 1)
  tiny.fill_rect(0, 0, 1, 1, c_cyan)
  match hq_scale(tiny, 4) {
    Some(out) => {
      assert_eq(out.width, 4)
      assert_eq(out.height, 4)
      for i in 0..<16 {
        assert_eq(out.pixels[i], c_cyan)
      }
    }
    None => assert_true(false)
  }
}

///|
test "PixelHQ: isolated pixels and one-pixel lines stay crisp" {
  let bg = rgb(26, 28, 44)
  let fg = c_yellow
  let src = Surface::new(3, 3)
  src.fill_rect(0, 0, 3, 3, bg)
  src.set_pixel(1, 1, fg)
  match hq_scale(src, 4) {
    Some(out) =>
      for y in 0..<12 {
        for x in 0..<12 {
          let expected = if x >= 4 && x < 8 && y >= 4 && y < 8 {
            fg
          } else {
            bg
          }
          assert_eq(out.get_pixel(x, y), expected)
        }
      }
    None => assert_true(false)
  }
  let line = Surface::new(5, 3)
  line.fill_rect(0, 0, 5, 3, bg)
  line.fill_rect(0, 1, 5, 1, fg)
  match hq_scale(line, 2) {
    Some(out) =>
      for y in 0..<6 {
        for x in 0..<10 {
          let expected = if y >= 2 && y < 4 { fg } else { bg }
          assert_eq(out.get_pixel(x, y), expected)
        }
      }
    None => assert_true(false)
  }
}

///|
test "PixelHQ: diagonal edge cuts corner subpixels deterministically" {
  let bg = rgb(26, 28, 44)
  let fg = c_yellow
  let src = Surface::new(5, 5)
  src.fill_rect(0, 0, 5, 5, bg)
  for y in 0..<5 {
    for x in 0..<5 {
      if x + y <= 3 {
        src.set_pixel(x, y, fg)
      }
    }
  }
  // Cell (2,2) is background with N/W both fg: its NW corner becomes fg.
  match hq_scale(src, 2) {
    Some(out) => {
      assert_eq(out.get_pixel(4, 4), fg)
      assert_eq(out.get_pixel(5, 4), bg)
      assert_eq(out.get_pixel(4, 5), bg)
      assert_eq(out.get_pixel(5, 5), bg)
    }
    None => assert_true(false)
  }
  match hq_scale(src, 3) {
    Some(out) => {
      assert_eq(out.get_pixel(6, 6), fg)
      assert_eq(out.get_pixel(7, 6), fg)
      assert_eq(out.get_pixel(6, 7), fg)
      assert_eq(out.get_pixel(8, 6), bg)
      assert_eq(out.get_pixel(8, 8), bg)
    }
    None => assert_true(false)
  }
  match hq_scale(src, 4) {
    Some(out) => {
      let mut cut = 0
      for sy in 0..<4 {
        for sx in 0..<4 {
          let color = out.get_pixel(8 + sx, 8 + sy)
          assert_true(color == fg || color == bg)
          if color == fg {
            cut += 1
          }
        }
      }
      assert_eq(cut, 6)
      assert_eq(out.get_pixel(8, 8), fg)
      assert_eq(out.get_pixel(11, 11), bg)
    }
    None => assert_true(false)
  }
  match (hq_scale(src, 4), hq_scale(src, 4)) {
    (Some(first), Some(second)) =>
      for i in 0..<first.pixels.length() {
        assert_eq(first.pixels[i], second.pixels[i])
      }
    _ => assert_true(false)
  }
}

///|
test "PixelHQ: similar diagonal neighbours blend and alpha stays clean" {
  let a = rgb(100, 120, 140)
  let b = rgb(110, 124, 138)
  let c = rgb(20, 20, 30)
  let src = Surface::new(3, 3)
  src.fill_rect(0, 0, 3, 3, c)
  src.set_pixel(0, 0, a)
  src.set_pixel(1, 0, a)
  src.set_pixel(0, 1, b)
  src.set_pixel(1, 1, c)
  match hq_scale(src, 2) {
    Some(out) => {
      let corner = out.get_pixel(2, 2)
      assert_true(corner != c)
      assert_true(corner != a || corner != b)
    }
    None => assert_true(false)
  }
  let art = Surface::new(3, 3)
  art.fill_rect(0, 0, 3, 3, TRANSPARENT)
  art.set_pixel(1, 1, rgb(240, 240, 240))
  match hq_scale(art, 4) {
    Some(out) =>
      for i in 0..<out.pixels.length() {
        let alpha = alpha_of(out.pixels[i])
        assert_true(alpha == 0 || alpha == 255)
      }
    None => assert_true(false)
  }
}

///|
fn hq_reference_cell(src : Surface, x : Int32, y : Int32) -> (Int32, HqCuts) {
  let c = hq_at(src, x, y)
  let n = hq_at(src, x, y - 1)
  let s = hq_at(src, x, y + 1)
  let w = hq_at(src, x - 1, y)
  let e = hq_at(src, x + 1, y)
  let cuts : HqCuts = {
    nw: false,
    ne: false,
    sw: false,
    se: false,
    col_nw: c,
    col_ne: c,
    col_sw: c,
    col_se: c,
  }
  if !hq_similar(n, s) && !hq_similar(w, e) {
    let n_diff_c = !hq_similar(n, c)
    let w_diff_c = !hq_similar(w, c)
    let s_diff_c = !hq_similar(s, c)
    if n_diff_c && hq_similar(n, w) {
      cuts.nw = true
      cuts.col_nw = mix(n, w, 0.5)
    }
    if n_diff_c && hq_similar(n, e) {
      cuts.ne = true
      cuts.col_ne = mix(n, e, 0.5)
    }
    if w_diff_c && hq_similar(w, s) {
      cuts.sw = true
      cuts.col_sw = mix(w, s, 0.5)
    }
    if s_diff_c && hq_similar(s, e) {
      cuts.se = true
      cuts.col_se = mix(s, e, 0.5)
    }
  }
  (c, cuts)
}

///|
fn hq_reference_scale(src : Surface, factor : Int32) -> Surface {
  let out = Surface::new(src.width * factor, src.height * factor)
  for y in 0..<src.height {
    for x in 0..<src.width {
      let (center, cuts) = hq_reference_cell(src, x, y)
      for sy in 0..<factor {
        for sx in 0..<factor {
          out.pixels[(y * factor + sy) * out.width + x * factor + sx] = hq_subpixel(
            cuts,
            center,
            sx * 2 + 1,
            sy * 2 + 1,
            factor,
          )
        }
      }
    }
  }
  out
}

///|
test "PixelHQ: row cache matches naive per-cell reference" {
  let src = Surface::new(9, 7)
  let palette = FixedArray::from_array([
    rgb(26, 28, 44),
    rgb(255, 205, 117),
    rgb(65, 166, 246),
    rgb(41, 167, 246),
    rgb(160, 170, 190),
    TRANSPARENT,
  ])
  for y in 0..<src.height {
    for x in 0..<src.width {
      let index = (x * 13 + y * 7 + x * y) % palette.length()
      src.pixels[y * src.width + x] = palette[index]
    }
  }
  for factor in 2..<=4 {
    match hq_scale(src, factor) {
      Some(actual) => {
        let expected = hq_reference_scale(src, factor)
        for i in 0..<actual.pixels.length() {
          assert_eq(actual.pixels[i], expected.pixels[i])
        }
      }
      None => assert_true(false)
    }
  }
}
