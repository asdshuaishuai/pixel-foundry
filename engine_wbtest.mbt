///|
test "colour packing, blending and mixing" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let white = rgb(255, 255, 255)
  assert_eq(red_of(red), 255)
  assert_eq(alpha_of(red), 255)
  assert_eq(blend(green, red), green)
  assert_eq(blend(TRANSPARENT, red), red)
  let half = blend(rgba(255, 255, 255, 128), rgb(0, 0, 0))
  assert_true(red_of(half) >= 126 && red_of(half) <= 129)
  let m = mix(rgb(0, 0, 0), white, 0.5)
  assert_eq(red_of(m), 128)
  assert_eq(alpha_of(with_alpha(red, 40)), 40)
}

///|
test "surface clipping, alpha and fill_rect" {
  let s = Surface::new(8, 8)
  s.set_pixel(2, 2, rgb(255, 0, 0))
  assert_eq(s.get_pixel(2, 2), rgb(255, 0, 0))
  s.clear(rgb(255, 255, 255))
  s.set_clip(2, 2, 4, 4)
  s.fill_rect(0, 0, 8, 8, rgb(255, 0, 0))
  assert_eq(s.get_pixel(1, 1), rgb(255, 255, 255))
  assert_eq(s.get_pixel(2, 2), rgb(255, 0, 0))
  assert_eq(s.get_pixel(5, 5), rgb(255, 0, 0))
  assert_eq(s.get_pixel(6, 6), rgb(255, 255, 255))
  s.reset_clip()
  s.fill_rect(6, 6, 2, 2, rgba(0, 255, 0, 128))
  let b = s.get_pixel(6, 6)
  assert_true(red_of(b) < 255 && green_of(b) > 0)
  s.fill_rect(5, 5, -2, -2, rgb(0, 0, 255))
  assert_eq(s.get_pixel(4, 4), rgb(0, 0, 255))
}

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
test "sprites: blur, flip, scale and clipping" {
  let sp = Sprite2D::new(2, 2)
  sp.set(0, 0, rgb(255, 0, 0))
  sp.set(1, 0, rgb(0, 255, 0))
  sp.set(0, 1, rgb(0, 0, 255))
  sp.set(1, 1, rgb(0, 0, 255))
  let s = Surface::new(8, 8)
  draw_sprite(s, sp, 1, 1, 2, false, false)
  assert_eq(s.get_pixel(1, 1), rgb(255, 0, 0))
  assert_eq(s.get_pixel(2, 2), rgb(255, 0, 0))
  assert_eq(s.get_pixel(3, 1), rgb(0, 255, 0))
  draw_sprite(s, sp, 0, 0, 1, true, false)
  assert_eq(s.get_pixel(0, 0), rgb(0, 255, 0))
  let clipped = Surface::new(4, 4)
  clipped.set_clip(1, 1, 2, 2)
  draw_sprite(clipped, sp, 1, 1, 2, false, false)
  assert_eq(clipped.get_pixel(0, 0), TRANSPARENT)
  assert_eq(clipped.get_pixel(1, 1), rgb(255, 0, 0))
  assert_eq(clipped.get_pixel(2, 2), rgb(255, 0, 0))
  assert_eq(clipped.get_pixel(3, 3), TRANSPARENT)
}

///|
test "animation: loop, once, pingpong, speed and manual stepping" {
  let durs : FixedArray[Double] = FixedArray::make(3, 0.1)
  let anim = Animation::new(durs, LOOP_LOOP)
  anim.advance(0.1)
  assert_eq(anim.index, 1)
  anim.advance(0.25)
  assert_eq(anim.index, 0)
  anim.advance(0.05)
  assert_eq(anim.index, 1)
  anim.pause()
  anim.advance(1.0)
  assert_eq(anim.index, 1)
  anim.play()
  anim.set_speed(2.0)
  anim.advance(0.05)
  assert_eq(anim.index, 2)
  anim.set_speed(1.0)
  anim.step(1)
  assert_eq(anim.index, 0)
  anim.step(-1)
  assert_eq(anim.index, 2)
  let once = Animation::new(durs, LOOP_ONCE)
  once.advance(0.35)
  assert_false(once.playing)
  assert_true(once.done)
  assert_eq(once.index, 2)
  let pp = Animation::new(durs, LOOP_PINGPONG)
  pp.advance(0.1)
  assert_eq(pp.index, 1)
  pp.advance(0.1)
  assert_eq(pp.index, 2)
  pp.advance(0.1)
  assert_eq(pp.index, 1)
  pp.advance(0.2)
  assert_eq(pp.index, 1)
  assert_eq(pp.direction, 1)
  assert_eq(frame_at(0.15, durs, LOOP_LOOP), 1)
  assert_eq(frame_at(0.5, durs, LOOP_LOOP), 1)
  assert_eq(frame_at(10.0, durs, LOOP_ONCE), 2)
}

///|
test "slice stack: z-order, lift and rotation" {
  let st = SliceStack::new(2, 2, 2)
  for y in 0..<2 {
    for x in 0..<2 {
      st.set(0, x, y, rgb(255, 0, 0))
      st.set(1, x, y, rgb(0, 255, 0))
    }
  }
  let s = Surface::new(20, 20)
  draw_stack(s, st, 9.5, 9.5, 0.0, 1.0, 1.0, 1, 0.0, 0.0)
  assert_eq(s.get_pixel(9, 8), rgb(0, 255, 0))
  assert_eq(s.get_pixel(9, 9), rgb(0, 255, 0))
  assert_eq(s.get_pixel(9, 10), rgb(255, 0, 0))
  assert_eq(s.get_pixel(11, 9), TRANSPARENT)
  let flat = Surface::new(20, 20)
  draw_stack(flat, st, 9.5, 9.5, 0.0, 1.0, 0.0, 1, 0.0, 0.0)
  assert_eq(flat.get_pixel(9, 9), rgb(0, 255, 0))
  let wide = SliceStack::new(4, 2, 1)
  for y in 0..<2 {
    for x in 0..<4 {
      wide.set(0, x, y, rgb(0, 0, 255))
    }
  }
  let rot = Surface::new(20, 20)
  draw_stack(rot, wide, 9.5, 9.5, @math.PI / 2.0, 1.0, 1.0, 1, 0.0, 0.0)
  assert_eq(rot.get_pixel(9, 8), rgb(0, 0, 255))
  assert_eq(rot.get_pixel(9, 11), rgb(0, 0, 255))
  assert_eq(rot.get_pixel(7, 9), TRANSPARENT)
}

///|
test "demo models and palette are populated" {
  assert_true(c_ink != 0 && c_orange != 0)
  let t = build_tree()
  let g = build_gem()
  let mut tn = 0
  let mut gn = 0
  for i in 0..<t.data.length() {
    if alpha_of(t.data[i]) != 0 {
      tn += 1
    }
  }
  for i in 0..<g.data.length() {
    if alpha_of(g.data[i]) != 0 {
      gn += 1
    }
  }
  assert_true(tn > 500)
  assert_true(gn > 500)
}

///|
test "four-view visual-hull carving" {
  let top = Sprite2D::new(3, 3)
  let side = Sprite2D::new(3, 2)
  let front = Sprite2D::new(3, 2)
  let back = Sprite2D::new(3, 2)
  for y in 0..<3 {
    for x in 0..<3 {
      top.set(x, y, rgb(255, 0, 0))
    }
  }
  for y in 0..<2 {
    for x in 0..<3 {
      side.set(x, y, rgb(0, 255, 0))
      front.set(x, y, rgb(0, 0, 255))
      back.set(x, y, rgb(0, 0, 255))
    }
  }
  let full = carve_four_views(FourViews::{ top, side, front, back, })
  assert_eq(full.width, 3)
  assert_eq(full.height, 3)
  assert_eq(full.count, 2)
  let mut n = 0
  for i in 0..<full.data.length() {
    if alpha_of(full.data[i]) != 0 {
      n += 1
    }
  }
  assert_eq(n, 18)
  // Restrict the top view to the middle column -> only x=1 voxels survive.
  let narrow_top = Sprite2D::new(3, 3)
  for y in 0..<3 {
    narrow_top.set(1, y, rgb(255, 0, 0))
  }
  let narrow = carve_four_views(FourViews::{
    top: narrow_top,
    side,
    front,
    back,
  })
  let mut m = 0
  for i in 0..<narrow.data.length() {
    if alpha_of(narrow.data[i]) != 0 {
      m += 1
    }
  }
  assert_eq(m, 6)
  // The procedural four-view rocket carves into a tall solid stack.
  let rocket = carve_four_views(build_rocket_views())
  assert_eq(rocket.width, 19)
  assert_eq(rocket.height, 19)
  assert_eq(rocket.count, 28)
  let mut rn = 0
  for i in 0..<rocket.data.length() {
    if alpha_of(rocket.data[i]) != 0 {
      rn += 1
    }
  }
  assert_true(rn > 800)
}

///|
test "slice sheet and stack clip animation" {
  let sheet = Sprite2D::new(4, 2)
  for y in 0..<2 {
    for x in 0..<4 {
      let c = if y == 0 && x < 2 {
        rgb(255, 0, 0)
      } else if y == 0 {
        rgb(0, 255, 0)
      } else if x < 2 {
        rgb(0, 0, 255)
      } else {
        rgb(255, 255, 255)
      }
      sheet.set(x, y, c)
    }
  }
  let frames = slice_sheet(sheet, 2, 1)
  assert_eq(frames.length(), 4)
  assert_eq(frames[0].get(0, 0), rgb(255, 0, 0))
  assert_eq(frames[1].get(1, 0), rgb(0, 255, 0))
  assert_eq(frames[3].get(1, 0), rgb(255, 255, 255))
  assert_eq(slice_sheet(sheet, 3, 1).length(), 0)
  // StackClip sampling over unequal frame durations
  let a = SliceStack::new(2, 2, 1)
  let b = SliceStack::new(2, 2, 1)
  a.set(0, 0, 0, rgb(255, 0, 0))
  b.set(0, 0, 0, rgb(0, 255, 0))
  let durs : FixedArray[Double] = FixedArray::make(2, 0.1)
  durs[0] = 0.10
  durs[1] = 0.20
  let clip = StackClip::new(FixedArray::from_array([a, b]), durs, LOOP_LOOP)
  assert_eq(clip.frame_count(), 2)
  assert_eq(clip.index_at(0.05), 0)
  assert_eq(clip.index_at(0.15), 1)
  assert_eq(clip.frame_at(0.15).get(0, 0, 0), rgb(0, 255, 0))
  assert_eq(clip.index_at(0.35), 0)
  // demo animated slime clip
  let slime = build_bounce_slime_clip()
  assert_eq(slime.frame_count(), 4)
  assert_eq(slime.frames[0].width, 21)
  assert_eq(slime.frames[0].count, 14)
  let mut total = 0.0
  for i in 0..<4 {
    total += slime.durations[i]
    let mut n = 0
    for j in 0..<slime.frames[i].data.length() {
      if alpha_of(slime.frames[i].data[j]) != 0 {
        n += 1
      }
    }
    assert_true(n > 200)
  }
  assert_true(total > 0.4)
}

///|
test "surface outline, blit and outlined stack compositing" {
  let s = Surface::new(10, 10)
  s.fill_rect(3, 3, 2, 2, rgb(255, 0, 0))
  outline_surface(s, rgb(0, 0, 255))
  assert_eq(s.get_pixel(3, 3), rgb(255, 0, 0))
  assert_eq(s.get_pixel(2, 3), rgb(0, 0, 255))
  assert_eq(s.get_pixel(5, 4), rgb(0, 0, 255))
  assert_eq(s.get_pixel(1, 3), TRANSPARENT)
  assert_eq(s.get_pixel(2, 2), TRANSPARENT)
  let dst = Surface::new(6, 6)
  let src = Surface::new(2, 2)
  src.fill_rect(0, 0, 2, 2, rgb(0, 255, 0))
  blit_surface(dst, src)
  assert_eq(dst.get_pixel(1, 1), rgb(0, 255, 0))
  assert_eq(dst.get_pixel(2, 2), TRANSPARENT)
  let stack = SliceStack::new(2, 2, 1)
  for y in 0..<2 {
    for x in 0..<2 {
      stack.set(0, x, y, rgb(255, 0, 0))
    }
  }
  let target = Surface::new(20, 20)
  let scratch = Surface::new(20, 20)
  draw_stack_outlined(
    target,
    scratch,
    stack,
    9.5,
    9.5,
    0.0,
    1.0,
    0.0,
    1,
    0.0,
    0.0,
    rgb(0, 0, 255),
  )
  assert_eq(target.get_pixel(9, 9), rgb(255, 0, 0))
  assert_eq(target.get_pixel(8, 9), rgb(0, 0, 255))
  assert_eq(target.get_pixel(9, 8), rgb(0, 0, 255))
  assert_eq(target.get_pixel(7, 9), TRANSPARENT)
}

///|
test "slice-bloom reveal animation" {
  let st = SliceStack::new(1, 1, 2)
  st.set(0, 0, 0, rgb(255, 0, 0))
  st.set(1, 0, 0, rgb(0, 255, 0))
  let s = Surface::new(10, 10)
  draw_stack_reveal(s, st, 5.0, 5.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 0.0, 1.0)
  assert_eq(s.get_pixel(5, 5), TRANSPARENT)
  draw_stack_reveal(s, st, 5.0, 5.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 0.5, 1.0)
  assert_eq(s.get_pixel(5, 5), rgb(255, 0, 0))
  assert_eq(s.get_pixel(5, 4), TRANSPARENT)
  draw_stack_reveal(s, st, 5.0, 5.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 1.5, 1.0)
  assert_eq(s.get_pixel(5, 5), rgb(255, 0, 0))
  assert_eq(s.get_pixel(5, 4), rgb(0, 255, 0))
}

///|
test "slice stack per-slice pitch and roll tilt" {
  let st = SliceStack::new(1, 1, 3)
  st.set(0, 0, 0, rgb(255, 0, 0))
  st.set(1, 0, 0, rgb(0, 255, 0))
  st.set(2, 0, 0, rgb(0, 0, 255))
  let half_pi = @math.PI / 2.0
  // pitch only: (z - zc) * sin(pitch) offsets each slice along the body axis
  let s = Surface::new(12, 12)
  draw_stack_tilt(s, st, 5.0, 5.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, half_pi, 0.0)
  assert_eq(s.get_pixel(5, 4), rgb(255, 0, 0))
  assert_eq(s.get_pixel(5, 5), rgb(0, 255, 0))
  assert_eq(s.get_pixel(5, 6), rgb(0, 0, 255))
  assert_eq(s.get_pixel(4, 5), TRANSPARENT)
  // roll only: offsets each slice across the body axis
  let r = Surface::new(12, 12)
  draw_stack_tilt(r, st, 5.0, 5.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, 0.0, half_pi)
  assert_eq(r.get_pixel(4, 5), rgb(255, 0, 0))
  assert_eq(r.get_pixel(5, 5), rgb(0, 255, 0))
  assert_eq(r.get_pixel(6, 5), rgb(0, 0, 255))
  assert_eq(r.get_pixel(5, 4), TRANSPARENT)
  // yaw rotates the local pitch offset into screen x
  let y = Surface::new(12, 12)
  draw_stack_tilt(y, st, 5.0, 5.0, half_pi, 1.0, 0.0, 1, 0.0, 0.0, half_pi, 0.0)
  assert_eq(y.get_pixel(6, 5), rgb(255, 0, 0))
  assert_eq(y.get_pixel(5, 5), rgb(0, 255, 0))
  assert_eq(y.get_pixel(4, 5), rgb(0, 0, 255))
  // outlined tilt variant traces one 1px outline around the tilted stack
  let target = Surface::new(16, 16)
  let scratch = Surface::new(16, 16)
  draw_stack_tilt_outlined(
    target,
    scratch,
    st,
    8.0,
    8.0,
    0.0,
    1.0,
    0.0,
    1,
    0.0,
    0.0,
    half_pi,
    0.0,
    rgb(26, 28, 44),
  )
  assert_eq(target.get_pixel(8, 7), rgb(255, 0, 0))
  assert_eq(target.get_pixel(8, 8), rgb(0, 255, 0))
  assert_eq(target.get_pixel(8, 9), rgb(0, 0, 255))
  assert_eq(target.get_pixel(8, 6), rgb(26, 28, 44))
  assert_eq(target.get_pixel(7, 8), rgb(26, 28, 44))
  assert_eq(target.get_pixel(7, 6), TRANSPARENT)
}

///|
test "bitmap font: glyph table, draw_text, width and lower-case folding" {
  assert_eq(font_rows.length(), 68 * 7)
  // every glyph except space has ink; space is empty
  for g in 0..<68 {
    let mut ink = false
    for r in 0..<7 {
      let mask = font_rows[g * 7 + r]
      assert_true(mask >= 0 && mask < 32)
      if mask != 0 {
        ink = true
      }
    }
    if g == 0 {
      assert_false(ink)
    } else {
      assert_true(ink)
    }
  }
  let s = Surface::new(24, 24)
  let col = rgb(255, 255, 0)
  let end_x = draw_text(s, 2, 2, "A", col, 1)
  assert_eq(end_x, 8)
  // 'A' rows: .###. / #...# / #...# / ##### / ...
  assert_eq(s.get_pixel(2, 2), TRANSPARENT)
  assert_eq(s.get_pixel(3, 2), col)
  assert_eq(s.get_pixel(5, 2), col)
  assert_eq(s.get_pixel(2, 5), col)
  assert_eq(s.get_pixel(6, 5), col)
  assert_eq(s.get_pixel(7, 2), TRANSPARENT)
  assert_eq(text_width("A", 1), 5)
  assert_eq(text_width("AB", 1), 11)
  assert_eq(text_width("AB", 2), 22)
  assert_eq(text_width("", 1), 0)
  assert_eq(text_width("AB\nC", 1), 11)
  // lower-case folds to upper-case glyph
  let s1 = Surface::new(16, 16)
  let s2 = Surface::new(16, 16)
  ignore(draw_text(s1, 1, 1, "a", col, 1))
  ignore(draw_text(s2, 1, 1, "A", col, 1))
  for i in 0..<s1.pixels.length() {
    assert_eq(s1.pixels[i], s2.pixels[i])
  }
  // newline moves to the next 9px line and resets pen x
  let s3 = Surface::new(24, 30)
  ignore(draw_text(s3, 2, 2, "A\nA", col, 1))
  assert_eq(s3.get_pixel(3, 2), col)
  assert_eq(s3.get_pixel(3, 11), col)
  // scale is integer nearest-neighbour growth
  let s4 = Surface::new(24, 24)
  ignore(draw_text(s4, 2, 2, "!", col, 2))
  // '!' row 0 has a pixel in column 2 -> doubled block at x=6..7, y=2..3
  assert_eq(s4.get_pixel(6, 2), col)
  assert_eq(s4.get_pixel(7, 3), col)
  assert_eq(s4.get_pixel(5, 2), TRANSPARENT)
  // centered text
  let s5 = Surface::new(30, 12)
  draw_text_centered(s5, 15, 2, "A", col, 1)
  // width 5 -> x = 13, first ink column at 13 + 1 = 14
  assert_eq(s5.get_pixel(14, 2), col)
}

///|
test "slice stack normals, directional lighting and emissive channel" {
  // 2x1x1 strip: left voxel normal (-1,0,0), right voxel normal (+1,0,0)
  let strip = SliceStack::new(2, 1, 1)
  let base = rgb(200, 100, 50)
  strip.set(0, 0, 0, base)
  strip.set(0, 1, 0, base)
  strip.build_normals()
  let s = Surface::new(12, 12)
  let from_right : StackLight = { x: 1.0, y: 0.0, z: 0.0, ambient: 0.5, }
  draw_stack_lit(s, strip, 5.5, 5.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, from_right)
  // right-facing voxel fully lit, left-facing voxel at ambient (x0.5)
  assert_eq(s.get_pixel(6, 5), base)
  assert_eq(s.get_pixel(5, 5), rgb(100, 50, 25))
  // the light direction is world-space: turning the stack 180° swaps the lit side
  let turned = Surface::new(12, 12)
  draw_stack_lit(
    turned,
    strip,
    5.5,
    5.0,
    @math.PI,
    1.0,
    0.0,
    1,
    0.0,
    0.0,
    from_right,
  )
  assert_eq(turned.get_pixel(5, 5), rgb(100, 50, 25))
  assert_eq(turned.get_pixel(6, 5), base)
  // single voxel: fallback normal points up; top light = full colour, under light = ambient
  let cube = SliceStack::new(1, 1, 1)
  cube.set(0, 0, 0, base)
  cube.build_normals()
  let top = Surface::new(8, 8)
  let light_top : StackLight = { x: 0.0, y: 0.0, z: 1.0, ambient: 0.5, }
  draw_stack_lit(top, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_top)
  assert_eq(top.get_pixel(4, 4), base)
  let under = Surface::new(8, 8)
  let light_below : StackLight = { x: 0.0, y: 0.0, z: -1.0, ambient: 0.5, }
  draw_stack_lit(under, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_below)
  assert_eq(under.get_pixel(4, 4), rgb(100, 50, 25))
  // emissive voxel bypasses the shading: full authored colour under the same light
  cube.set_emissive(0, 0, 0, 255)
  assert_eq(cube.get_emissive(0, 0, 0), 255)
  let glow = Surface::new(8, 8)
  draw_stack_lit(glow, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_below)
  assert_eq(glow.get_pixel(4, 4), base)
  // half emissive lands between shaded and authored brightness
  cube.set_emissive(0, 0, 0, 128)
  let half = Surface::new(8, 8)
  draw_stack_lit(half, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_below)
  let hp = half.get_pixel(4, 4)
  assert_true(red_of(hp) > 100 && red_of(hp) < 200)
  // outlined lit variant keeps a 1px outline around the lit stack
  let target = Surface::new(12, 12)
  let scratch = Surface::new(12, 12)
  draw_stack_lit_outlined(
    target,
    scratch,
    cube,
    6.0,
    6.0,
    0.0,
    1.0,
    0.0,
    1,
    0.0,
    0.0,
    light_top,
    rgb(26, 28, 44),
  )
  assert_eq(target.get_pixel(6, 6), base)
  assert_eq(target.get_pixel(5, 6), rgb(26, 28, 44))
  assert_eq(target.get_pixel(4, 4), TRANSPARENT)
}

///|
test "hierarchical rig: child offsets, parent yaw, pivots and outline" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let blue = rgb(0, 0, 255)
  let root_stack = SliceStack::new(1, 1, 1)
  root_stack.set(0, 0, 0, red)
  let child_stack = SliceStack::new(1, 1, 1)
  child_stack.set(0, 0, 0, green)
  let grand_stack = SliceStack::new(1, 1, 1)
  grand_stack.set(0, 0, 0, blue)
  let rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(root_stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(child_stack, 0, 3.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(grand_stack, 1, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0),
    ]),
  )
  assert_eq(rig.part_count(), 3)
  let s = Surface::new(20, 20)
  draw_rig(s, rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(s.get_pixel(10, 10), red)
  assert_eq(s.get_pixel(13, 10), green)
  assert_eq(s.get_pixel(15, 10), blue)
  // rotating the root by 90° turns the child offset into world +y
  rig.set_yaw(0, @math.PI / 2.0)
  let turned = Surface::new(20, 20)
  draw_rig(turned, rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(turned.get_pixel(10, 10), red)
  assert_eq(turned.get_pixel(10, 13), green)
  assert_eq(turned.get_pixel(10, 15), blue)
  assert_eq(turned.get_pixel(13, 10), TRANSPARENT)
  // child local yaw rotates the grandchild offset within the parent frame
  let rig2 = Rig::new(
    FixedArray::from_array([
      RigPart::new(root_stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(child_stack, 0, 3.0, 0.0, 0.0, 0.0, 0.0, @math.PI / 2.0),
      RigPart::new(grand_stack, 1, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0),
    ]),
  )
  let nested = Surface::new(20, 20)
  draw_rig(nested, rig2, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(nested.get_pixel(10, 10), red)
  // child rotated around its own centre sits at (13,10); grandchild offset (2,0)
  // is rotated 90° by the child's yaw -> (13,12)
  assert_eq(nested.get_pixel(13, 10), green)
  assert_eq(nested.get_pixel(13, 12), blue)
  assert_eq(nested.get_pixel(15, 10), TRANSPARENT)
  // hinge pivot: a part with pivot_x=2, yaw=90° swings its centre by R(90)·(-2,0) = (0,-2)
  let pivot_rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(grand_stack, -1, 0.0, 0.0, 0.0, 2.0, 0.0, @math.PI / 2.0),
    ]),
  )
  let hinged = Surface::new(20, 20)
  draw_rig(hinged, pivot_rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(hinged.get_pixel(10, 8), blue)
  assert_eq(hinged.get_pixel(10, 10), TRANSPARENT)
  // height offset lifts a part up by offset_z * spacing * scale
  let lifted_rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(root_stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(child_stack, 0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0),
    ]),
  )
  let lifted = Surface::new(20, 20)
  draw_rig(lifted, lifted_rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(lifted.get_pixel(10, 8), green)
  assert_eq(lifted.get_pixel(10, 9), TRANSPARENT)
  // outlined rig variant traces one outline around the whole composite
  let target = Surface::new(16, 16)
  let scratch = Surface::new(16, 16)
  draw_rig_outlined(
    target,
    scratch,
    rig2,
    8.0,
    8.0,
    0.0,
    1.0,
    1.0,
    1,
    rgb(26, 28, 44),
  )
  assert_eq(target.get_pixel(8, 8), red)
  assert_eq(target.get_pixel(11, 8), green)
  assert_eq(target.get_pixel(11, 10), blue)
  assert_eq(target.get_pixel(7, 8), rgb(26, 28, 44))
}

///|
test "layer blend modes: normal, add, multiply, screen and surface ops" {
  let base = rgb(100, 150, 200)
  let orange = rgb(255, 128, 0)
  assert_eq(blend_with_mode(orange, base, BLEND_NORMAL), orange)
  assert_eq(blend_with_mode(orange, base, BLEND_ADD), rgb(255, 255, 200))
  assert_eq(blend_with_mode(orange, base, BLEND_MULTIPLY), rgb(100, 75, 0))
  assert_eq(blend_with_mode(orange, base, BLEND_SCREEN), rgb(255, 203, 200))
  assert_eq(blend_with_mode(rgb(255, 255, 255), base, BLEND_MULTIPLY), base)
  assert_eq(blend_with_mode(rgb(0, 0, 0), base, BLEND_MULTIPLY), rgb(0, 0, 0))
  assert_eq(blend_with_mode(rgb(0, 0, 0), base, BLEND_ADD), base)
  assert_eq(
    blend_with_mode(rgb(255, 255, 255), base, BLEND_ADD),
    rgb(255, 255, 255),
  )
  assert_eq(blend_with_mode(rgb(0, 0, 0), base, BLEND_SCREEN), base)
  assert_eq(
    blend_with_mode(rgb(255, 255, 255), base, BLEND_SCREEN),
    rgb(255, 255, 255),
  )
  // translucent multiply lands between the base and full multiply
  let half = blend_with_mode(
    with_alpha(rgb(0, 0, 0), 128),
    base,
    BLEND_MULTIPLY,
  )
  assert_true(red_of(half) > 0 && red_of(half) < 100)
  // surface fill_rect_mode
  let s = Surface::new(6, 6)
  s.clear(base)
  s.fill_rect_mode(2, 2, 2, 2, orange, BLEND_ADD)
  assert_eq(s.get_pixel(2, 2), rgb(255, 255, 200))
  assert_eq(s.get_pixel(3, 3), rgb(255, 255, 200))
  assert_eq(s.get_pixel(4, 4), base)
  // blit_surface_mode at an offset; transparent source pixels are skipped
  let s2 = Surface::new(8, 8)
  s2.clear(base)
  let layer = Surface::new(4, 4)
  layer.fill_rect(1, 1, 2, 2, orange)
  blit_surface_mode(s2, layer, 3, 3, BLEND_MULTIPLY)
  assert_eq(s2.get_pixel(4, 4), rgb(100, 75, 0))
  assert_eq(s2.get_pixel(5, 5), rgb(100, 75, 0))
  assert_eq(s2.get_pixel(3, 3), base)
  assert_eq(s2.get_pixel(0, 0), base)
}

///|
test "palette remap: simultaneous permutation and sprite application" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let blue = rgb(0, 0, 255)
  let white = rgb(255, 255, 255)
  let from_ = FixedArray::from_array([red, green, blue])
  let to_ = FixedArray::from_array([green, blue, red])
  let map = PaletteMap::new(from_, to_)
  assert_eq(map.map_color(red), green)
  assert_eq(map.map_color(white), white)
  let s = Surface::new(4, 1)
  s.set_opaque(0, 0, red)
  s.set_opaque(1, 0, green)
  s.set_opaque(2, 0, blue)
  s.set_opaque(3, 0, white)
  map.apply_surface(s)
  // one simultaneous pass: red->green, green->blue, blue->red (not cascaded)
  assert_eq(s.get_pixel(0, 0), green)
  assert_eq(s.get_pixel(1, 0), blue)
  assert_eq(s.get_pixel(2, 0), red)
  assert_eq(s.get_pixel(3, 0), white)
  // sprite application maps every pixel in place
  let sp = Sprite2D::new(2, 1)
  sp.set(0, 0, red)
  sp.set(1, 0, blue)
  map.apply_sprite(sp)
  assert_eq(sp.get(0, 0), green)
  assert_eq(sp.get(1, 0), red)
  // translucent colours only remap when matched exactly
  let translucent = with_alpha(red, 128)
  assert_eq(map.map_color(translucent), translucent)
}

///|
test "wasm handle SDK: surface, sprite, animation, stack, clip" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let blue = rgb(0, 0, 255)
  // Surface handles
  let s = sdk_surface_new(8, 8)
  assert_eq(sdk_surface_width(s), 8)
  assert_eq(sdk_surface_height(s), 8)
  sdk_surface_fill_rect(s, 1, 1, 2, 2, red)
  assert_eq(sdk_surface_get_pixel(s, 1, 1), red)
  assert_eq(sdk_surface_get_pixel(s, 0, 0), TRANSPARENT)
  sdk_surface_set_pixel_mode(s, 0, 0, green, BLEND_NORMAL)
  assert_eq(sdk_surface_get_pixel(s, 0, 0), green)
  // Sprite handles + drawing
  let sp = sdk_sprite_from_surface(s)
  assert_eq(sdk_sprite_width(sp), 8)
  sdk_sprite_set_pixel(sp, 0, 0, green)
  assert_eq(sdk_sprite_get_pixel(sp, 0, 0), green)
  let dst = sdk_surface_new(8, 8)
  sdk_sprite_draw(dst, sp, 2, 2, 2, 0, 0)
  assert_eq(sdk_surface_get_pixel(dst, 2, 2), green)
  assert_eq(sdk_surface_get_pixel(dst, 4, 4), red)
  assert_eq(sdk_surface_get_pixel(dst, 5, 5), red)
  // sprite sheet frame handles
  let sheet = sdk_sprite_new(4, 2)
  sdk_sprite_set_pixel(sheet, 0, 0, red)
  sdk_sprite_set_pixel(sheet, 2, 0, green)
  let f0 = sdk_sprite_sheet_frame(sheet, 0, 2, 1)
  let f1 = sdk_sprite_sheet_frame(sheet, 1, 2, 1)
  assert_eq(sdk_sprite_get_pixel(f0, 0, 0), red)
  assert_eq(sdk_sprite_get_pixel(f1, 0, 0), green)
  assert_eq(sdk_sprite_sheet_frame(sheet, 9, 2, 1), 0)
  // Animation handles (durations via the shared scratch buffer)
  let dptr = sdk_anim_durations()
  dptr[0] = 0.1
  dptr[1] = 0.2
  let an = sdk_anim_new(2, LOOP_LOOP)
  assert_eq(sdk_anim_frame_count(an), 2)
  assert_eq(sdk_anim_total_duration(an), 0.30000000000000004)
  sdk_anim_advance(an, 0.15)
  assert_eq(sdk_anim_index(an), 1)
  assert_eq(sdk_anim_playing(an), 1)
  sdk_anim_pause(an)
  assert_eq(sdk_anim_playing(an), 0)
  assert_eq(sdk_anim_index_at(an, 0.05), 0)
  assert_eq(sdk_anim_index_at(an, 0.15), 1)
  let an2 = sdk_anim_new_equal(2, 10.0, LOOP_ONCE)
  sdk_anim_advance(an2, 0.25)
  assert_eq(sdk_anim_done(an2), 1)
  // SliceStack handles
  let st = sdk_stack_new(1, 1, 2)
  sdk_stack_set(st, 0, 0, 0, red)
  sdk_stack_set(st, 1, 0, 0, green)
  assert_eq(sdk_stack_get(st, 1, 0, 0), green)
  sdk_stack_build_normals(st)
  sdk_stack_set_emissive(st, 1, 0, 0, 255)
  assert_eq(sdk_stack_get_emissive(st, 1, 0, 0), 255)
  assert_true(sdk_stack_get_normal(st, 0, 0, 0) != 0)
  let sdst = sdk_surface_new(8, 8)
  sdk_stack_draw(sdst, st, 4.0, 4.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0)
  assert_eq(sdk_surface_get_pixel(sdst, 4, 4), red)
  assert_eq(sdk_surface_get_pixel(sdst, 4, 3), green)
  // StackClip handles via scratch buffers
  let st2 = sdk_stack_new(1, 1, 1)
  sdk_stack_set(st2, 0, 0, 0, blue)
  let cptr = sdk_clip_scratch()
  cptr[0] = st
  cptr[1] = st2
  dptr[0] = 0.1
  dptr[1] = 0.2
  let clip = sdk_clip_new(2, LOOP_LOOP)
  assert_eq(sdk_clip_frame_count(clip), 2)
  assert_eq(sdk_clip_index_at(clip, 0.12), 1)
  let cdst = sdk_surface_new(8, 8)
  sdk_clip_draw(
    cdst, clip, 0.12, 4.0, 4.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 0.0, 0.0,
  )
  assert_eq(sdk_surface_get_pixel(cdst, 4, 4), blue)
  // destroy handles -> invalid handles report zero dimensions
  sdk_surface_destroy(s)
  assert_eq(sdk_surface_width(s), 0)
  sdk_sprite_destroy(sp)
  assert_eq(sdk_sprite_width(sp), 0)
  sdk_anim_destroy(an)
  sdk_anim_destroy(an2)
  assert_eq(sdk_anim_frame_count(an), 0)
  sdk_stack_destroy(st)
  sdk_stack_destroy(st2)
  assert_eq(sdk_stack_width(st), 0)
  sdk_clip_destroy(clip)
  assert_eq(sdk_clip_frame_count(clip), 0)
  sdk_surface_destroy(dst)
  sdk_surface_destroy(sdst)
  sdk_surface_destroy(cdst)
  sdk_sprite_destroy(sheet)
  sdk_sprite_destroy(f0)
  sdk_sprite_destroy(f1)
}

///|
test "pattern brush: tiled fill, offset, clipping, stamp and patterned line" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let blue = rgb(0, 0, 255)
  let tile = Sprite2D::new(2, 2)
  tile.set(0, 0, red)
  tile.set(1, 1, green)
  let brush = PatternBrush::new(tile)
  assert_eq(brush.color_at(0, 0), red)
  assert_eq(brush.color_at(1, 0), TRANSPARENT)
  assert_eq(brush.color_at(3, 3), green)
  assert_eq(brush.color_at(-1, 0), TRANSPARENT)
  // tiled fill over a blue background; transparent tile pixels are skipped
  let s = Surface::new(4, 4)
  s.clear(blue)
  fill_pattern(s, brush, 0, 0, 4, 4, 0, 0, BLEND_NORMAL)
  assert_eq(s.get_pixel(0, 0), red)
  assert_eq(s.get_pixel(1, 0), blue)
  assert_eq(s.get_pixel(0, 1), blue)
  assert_eq(s.get_pixel(1, 1), green)
  assert_eq(s.get_pixel(2, 2), red)
  assert_eq(s.get_pixel(3, 3), green)
  // phase offset shifts the pattern by one pixel
  let shifted = Surface::new(4, 4)
  shifted.clear(blue)
  fill_pattern(shifted, brush, 0, 0, 4, 4, 1, 0, BLEND_NORMAL)
  assert_eq(shifted.get_pixel(0, 0), blue)
  assert_eq(shifted.get_pixel(1, 0), red)
  assert_eq(shifted.get_pixel(2, 0), blue)
  assert_eq(shifted.get_pixel(1, 1), blue)
  assert_eq(shifted.get_pixel(2, 1), green)
  // clip rect restricts the fill
  let clipped = Surface::new(4, 4)
  clipped.clear(blue)
  clipped.set_clip(1, 1, 1, 1)
  fill_pattern(clipped, brush, 0, 0, 4, 4, 0, 0, BLEND_NORMAL)
  assert_eq(clipped.get_pixel(0, 0), blue)
  assert_eq(clipped.get_pixel(1, 1), green)
  assert_eq(clipped.get_pixel(2, 2), blue)
  // single stamp centred at (2,2): tile top-left becomes (1,1)
  let st = Surface::new(6, 6)
  st.clear(blue)
  stamp_pattern(st, brush, 2, 2, BLEND_NORMAL)
  assert_eq(st.get_pixel(1, 1), red)
  assert_eq(st.get_pixel(2, 2), green)
  assert_eq(st.get_pixel(2, 1), blue)
  assert_eq(st.get_pixel(0, 0), blue)
  // patterned line along x: even pixels red, odd pixels stay blue (transparent tile)
  let line = Surface::new(8, 1)
  line.clear(blue)
  stroke_pattern_line(line, brush, 0, 0, 7, 0, 0, 0, BLEND_NORMAL, 1)
  assert_eq(line.get_pixel(0, 0), red)
  assert_eq(line.get_pixel(1, 0), blue)
  assert_eq(line.get_pixel(2, 0), red)
  assert_eq(line.get_pixel(3, 0), blue)
  assert_eq(line.get_pixel(7, 0), blue)
  // thick patterned line samples the tile per output pixel
  let thick = Surface::new(8, 8)
  thick.clear(blue)
  stroke_pattern_line(thick, brush, 2, 2, 5, 2, 0, 0, BLEND_NORMAL, 2)
  // thickness 2 stamps 2x2 blocks around each line point
  assert_eq(thick.get_pixel(2, 2), red)
  assert_eq(thick.get_pixel(3, 2), blue)
  assert_eq(thick.get_pixel(1, 1), green)
  assert_eq(thick.get_pixel(0, 0), blue)
  // from_surface builds the same pattern brush
  let ts = Surface::new(2, 2)
  ts.set_pixel(0, 0, green)
  let brush2 = PatternBrush::from_surface(ts)
  assert_eq(brush2.color_at(2, 2), green)
}

///|
test "surface snapshot: deep copy, restore, RLE encode/decode and corruption" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let blue = rgb(0, 0, 255)
  let s = Surface::new(8, 4)
  s.clear(blue)
  s.fill_rect(1, 1, 2, 2, red)
  s.set_clip(2, 1, 3, 2)
  let snap = snapshot_surface(s)
  assert_eq(snap.width, 8)
  assert_eq(snap.height, 4)
  assert_eq(snap.clip_x, 2)
  assert_eq(snap.clip_w, 3)
  // the snapshot owns a deep copy
  s.clear(green)
  s.reset_clip()
  assert_eq(s.get_pixel(1, 1), green)
  assert_eq(snap.pixels[1 * 8 + 1], red)
  // restore into a fresh surface (pixels + clip)
  let s2 = Surface::new(8, 4)
  assert_true(restore_snapshot(snap, s2))
  assert_eq(s2.get_pixel(0, 0), blue)
  assert_eq(s2.get_pixel(1, 1), red)
  assert_eq(s2.clip_x, 2)
  assert_eq(s2.clip_y, 1)
  assert_eq(s2.clip_w, 3)
  assert_eq(s2.clip_h, 2)
  assert_true(snapshot_equal(snap, snapshot_surface(s2)))
  // dimension mismatch fails and leaves the target untouched
  let small = Surface::new(4, 4)
  small.clear(green)
  assert_false(restore_snapshot(snap, small))
  assert_eq(small.get_pixel(0, 0), green)
  // RLE serialisation of a solid 10x10 surface: 8 header ints + one [100, red] pair
  let solid = Surface::new(10, 10)
  solid.clear(red)
  let solid_snap = snapshot_surface(solid)
  let tokens = encode_snapshot(solid_snap)
  assert_eq(tokens[0], SNAPSHOT_MAGIC)
  assert_eq(tokens[1], SNAPSHOT_VERSION)
  assert_eq(tokens.length(), 10)
  assert_eq(tokens[8], 100)
  assert_eq(tokens[9], red)
  let decoded = match decode_snapshot(tokens) {
    Some(d) => d
    None => {
      assert_true(false)
      solid_snap
    }
  }
  assert_true(snapshot_equal(decoded, solid_snap))
  // multi-colour round trip keeps clip metadata and every pixel
  let round = match decode_snapshot(encode_snapshot(snap)) {
    Some(d) => d
    None => {
      assert_true(false)
      snap
    }
  }
  assert_true(snapshot_equal(round, snap))
  // corruption / truncation / overflow are rejected with None
  let bad_magic = match
    decode_snapshot(
      FixedArray::from_array([
        SNAPSHOT_MAGIC + 1,
        SNAPSHOT_VERSION,
        2,
        2,
        0,
        0,
        2,
        2,
        4,
        red,
      ]),
    ) {
    None => true
    Some(_) => false
  }
  assert_true(bad_magic)
  let truncated = match
    decode_snapshot(
      FixedArray::from_array([
        SNAPSHOT_MAGIC,
        SNAPSHOT_VERSION,
        2,
        2,
        0,
        0,
        2,
        2,
        4,
      ]),
    ) {
    None => true
    Some(_) => false
  }
  assert_true(truncated)
  let overflow = match
    decode_snapshot(
      FixedArray::from_array([
        SNAPSHOT_MAGIC,
        SNAPSHOT_VERSION,
        2,
        2,
        0,
        0,
        2,
        2,
        5,
        red,
      ]),
    ) {
    None => true
    Some(_) => false
  }
  assert_true(overflow)
  let short = match decode_snapshot(FixedArray::from_array([1, 2, 3])) {
    None => true
    Some(_) => false
  }
  assert_true(short)
}

///|
test "timeline: frame events, callbacks, loop/pingpong/once and multi-track" {
  let durs = FixedArray::from_array([0.5, 0.25, 0.25])
  let evs = FixedArray::from_array([
    FrameEvent::new(0, "LOOP", 3),
    FrameEvent::new(1, "A", 7),
    FrameEvent::new(2, "B", 9),
  ])
  let tl = Timeline::new()
  let hero = tl.add_track(AnimTrack::new("hero", durs, LOOP_LOOP, evs))
  assert_eq(hero, 0)
  assert_eq(tl.track_count(), 1)
  let seen : Array[String] = []
  tl.on_event((track, name, value) => {
    seen.push(track + ":" + name + ":" + value.to_string())
  })
  // cross into frame 1
  tl.advance(0.5)
  assert_eq(tl.index(0), 1)
  let batch = tl.take_events()
  assert_eq(batch.length(), 1)
  assert_eq(batch[0].track, "hero")
  assert_eq(batch[0].name, "A")
  assert_eq(batch[0].value, 7)
  assert_eq(batch[0].frame, 1)
  assert_eq(tl.take_events().length(), 0)
  // frame 2 then wrap to frame 0
  tl.advance(0.25)
  tl.advance(0.25)
  let batch2 = tl.take_events()
  assert_eq(batch2.length(), 2)
  assert_eq(batch2[0].name, "B")
  assert_eq(batch2[1].name, "LOOP")
  // skip across a whole cycle: A, B, LOOP in order
  tl.advance(1.0)
  let batch3 = tl.take_events()
  assert_eq(batch3.length(), 3)
  assert_eq(batch3[0].name, "A")
  assert_eq(batch3[1].name, "B")
  assert_eq(batch3[2].name, "LOOP")
  assert_eq(seen.length(), 6)
  assert_eq(seen[0], "hero:A:7")
  assert_eq(seen[5], "hero:LOOP:3")
  // global speed doubles elapsed time: from frame 0, 0.25s * 2 = 0.5s => frame 1
  tl.reset()
  assert_eq(tl.index(0), 0)
  assert_eq(tl.take_events().length(), 0)
  tl.set_speed(2.0)
  tl.advance(0.25)
  assert_eq(tl.index(0), 1)
  assert_eq(tl.take_events().length(), 1)
  // pause blocks advance; play resumes; track speed stacks with global speed
  tl.pause()
  tl.advance(1.0)
  assert_eq(tl.take_events().length(), 0)
  tl.play()
  tl.set_track_speed(0, 0.5)
  tl.advance(0.25) // 0.25 * 2.0 * 0.5 = 0.25 => frame 2
  assert_eq(tl.index(0), 2)
  assert_eq(tl.take_events()[0].name, "B")
  // pingpong bounces and fires events each time a frame is entered
  let pp = Timeline::new()
  ignore(
    pp.add_track(
      AnimTrack::new(
        "pp",
        FixedArray::from_array([0.1, 0.1, 0.1]),
        LOOP_PINGPONG,
        FixedArray::from_array([
          FrameEvent::new(1, "UP1", 1),
          FrameEvent::new(2, "UP2", 2),
        ]),
      ),
    ),
  )
  let idxs : Array[Int32] = []
  let frames : Array[String] = []
  for i in 0..<4 {
    pp.advance(0.1)
    idxs.push(pp.index(0))
    for e in pp.take_events() {
      frames.push(e.name + "@" + e.frame.to_string())
    }
    ignore(i)
  }
  assert_eq(idxs.length(), 4)
  assert_eq(idxs[0], 1)
  assert_eq(idxs[1], 2)
  assert_eq(idxs[2], 1)
  assert_eq(idxs[3], 0)
  assert_eq(frames.length(), 3)
  assert_eq(frames[0], "UP1@1")
  assert_eq(frames[1], "UP2@2")
  assert_eq(frames[2], "UP1@1")
  // once finishes, holds last frame, fires frame-1 event exactly once, replay resets
  let oc = Timeline::new()
  ignore(
    oc.add_track(
      AnimTrack::new(
        "oc",
        FixedArray::from_array([0.2, 0.2]),
        LOOP_ONCE,
        FixedArray::from_array([FrameEvent::new(1, "END", 42)]),
      ),
    ),
  )
  oc.advance(0.1)
  assert_eq(oc.index(0), 0)
  assert_eq(oc.take_events().length(), 0)
  oc.advance(0.1)
  assert_eq(oc.index(0), 1)
  assert_eq(oc.take_events()[0].name, "END")
  oc.advance(0.5)
  assert_eq(oc.index(0), 1)
  assert_eq(oc.frame_time(0), 0.2)
  assert_eq(oc.take_events().length(), 0)
  assert_true(!oc.tracks[0].playing)
  assert_true(oc.tracks[0].done)
  oc.play()
  oc.advance(0.2)
  assert_eq(oc.index(0), 1)
  assert_eq(oc.take_events()[0].value, 42)
  // multiple tracks in one timeline fire in track order under the same clock
  let multi = Timeline::new()
  ignore(
    multi.add_track(
      AnimTrack::new(
        "t0",
        FixedArray::from_array([0.1]),
        LOOP_LOOP,
        FixedArray::from_array([FrameEvent::new(0, "ZERO", 0)]),
      ),
    ),
  )
  ignore(
    multi.add_track(
      AnimTrack::new(
        "t1",
        FixedArray::from_array([0.1]),
        LOOP_LOOP,
        FixedArray::from_array([FrameEvent::new(0, "ONE", 1)]),
      ),
    ),
  )
  multi.advance(0.1)
  let multi_ev = multi.take_events()
  assert_eq(multi_ev.length(), 2)
  assert_eq(multi_ev[0].track, "t0")
  assert_eq(multi_ev[0].name, "ZERO")
  assert_eq(multi_ev[1].track, "t1")
  assert_eq(multi_ev[1].name, "ONE")
}

///|
test "animation blending: alpha-aware sprite crossfade and stack blend" {
  let a = rgba(0, 100, 200, 255)
  let b = rgba(200, 0, 40, 255)
  assert_eq(blend_rgba_linear(a, b, 0.0), a)
  assert_eq(blend_rgba_linear(a, b, 1.0), b)
  assert_eq(blend_rgba_linear(a, b, 0.5), rgba(100, 50, 120, 255))
  assert_eq(blend_rgba_linear(a, b, -3.0), a)
  assert_eq(blend_rgba_linear(a, b, 4.0), b)
  // transparent source doesn't darken the opaque colour (no black bleed)
  let mid = blend_rgba_linear(TRANSPARENT, b, 0.5)
  assert_eq(red_of(mid), 200)
  assert_eq(green_of(mid), 0)
  assert_eq(blue_of(mid), 40)
  assert_eq(alpha_of(mid), 128)
  assert_eq(blend_rgba_linear(TRANSPARENT, TRANSPARENT, 0.5), TRANSPARENT)
  let sa = Sprite2D::new(2, 1)
  let sb = Sprite2D::new(2, 1)
  sa.set(0, 0, a)
  sa.set(1, 0, TRANSPARENT)
  sb.set(0, 0, b)
  sb.set(1, 0, b)
  let m = blend_sprites(sa, sb, 0.5)
  assert_eq(m.width, 2)
  assert_eq(m.height, 1)
  assert_eq(m.get(0, 0), rgba(100, 50, 120, 255))
  assert_eq(m.get(1, 0), mid)
  assert_eq(blend_sprites(sa, sb, 0.0).get(0, 0), a)
  assert_eq(blend_sprites(sa, sb, 1.0).get(1, 0), b)
  // preallocated variant writes the same crossfade without allocating
  let reused = Sprite2D::new(2, 1)
  blend_sprites_into(reused, sa, sb, 0.5)
  assert_eq(reused.get(0, 0), rgba(100, 50, 120, 255))
  assert_eq(reused.get(1, 0), mid)
  // mismatched sprite dimensions fall back to a copy of the first sprite
  let small = Sprite2D::new(1, 1)
  small.set(0, 0, a)
  let fallback = blend_sprites(small, sb, 0.5)
  assert_eq(fallback.width, 1)
  assert_eq(fallback.get(0, 0), a)
  // slice-stack voxel crossfade
  let st_a = SliceStack::new(2, 1, 1)
  let st_b = SliceStack::new(2, 1, 1)
  st_a.set(0, 0, 0, a)
  st_a.set(0, 1, 0, TRANSPARENT)
  st_b.set(0, 0, 0, b)
  st_b.set(0, 1, 0, b)
  let bs = blend_stacks(st_a, st_b, 0.5)
  assert_eq(bs.width, 2)
  assert_eq(bs.count, 1)
  assert_eq(bs.get(0, 0, 0), rgba(100, 50, 120, 255))
  assert_eq(bs.get(0, 1, 0), mid)
  assert_eq(blend_stacks(st_a, st_b, 1.0).get(0, 0, 0), b)
  let other = SliceStack::new(2, 1, 2)
  other.set(0, 0, 0, b)
  let mismatch = blend_stacks(st_a, other, 0.5)
  assert_eq(mismatch.count, 1)
  assert_eq(mismatch.get(0, 0, 0), a)
}
