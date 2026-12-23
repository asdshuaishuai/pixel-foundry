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
test "normal lookup table covers all 27 neighbour vectors" {
  for ix in 0..<3 {
    let nx = ix - 1
    for iy in 0..<3 {
      let ny = iy - 1
      for iz in 0..<3 {
        let nz = iz - 1
        let index = (nx + 1) * 9 + (ny + 1) * 3 + (nz + 1)
        assert_eq(
          g_normal_lut[index],
          normal_pack(nx.to_double(), ny.to_double(), nz.to_double()),
        )
      }
    }
  }
}

///|

///|
fn stack_test_small_stack() -> SliceStack {
  let stack = SliceStack::new(3, 3, 2)
  for z in 0..<2 {
    for y in 0..<3 {
      for x in 0..<3 {
        let c = if (x + y + z) % 2 == 0 {
          rgb(180, 90, 40)
        } else {
          rgb(60, 140, 200)
        }
        stack.set(z, x, y, rgba(red_of(c), green_of(c), blue_of(c), 200))
      }
    }
  }
  stack
}

///|
test "surface region helpers match whole-surface outline and blit" {
  let stack = stack_test_small_stack()
  let base = Surface::new(64, 48)
  draw_stack(base, stack, 20.0, 24.0, 0.2, 0.8, 0.9, 2, 0.0, 0.0)
  let outline_a = Surface::new(64, 48)
  let outline_b = Surface::new(64, 48)
  let blit_a = Surface::new(64, 48)
  let blit_b = Surface::new(64, 48)
  for i in 0..<base.pixels.length() {
    outline_a.pixels[i] = base.pixels[i]
    outline_b.pixels[i] = base.pixels[i]
    blit_a.pixels[i] = rgba(20, 24, 30, 255)
    blit_b.pixels[i] = rgba(20, 24, 30, 255)
  }
  outline_surface(outline_a, rgb(10, 12, 20))
  outline_surface_rect(outline_b, rgb(10, 12, 20), 6, 10, 30, 30)
  for i in 0..<outline_a.pixels.length() {
    assert_eq(outline_a.pixels[i], outline_b.pixels[i])
  }
  blit_surface(blit_a, base)
  blit_surface_rect(blit_b, base, 6, 10, 30, 30)
  for i in 0..<blit_a.pixels.length() {
    assert_eq(blit_a.pixels[i], blit_b.pixels[i])
  }
}

///|
test "outlined stack composites stay bounded to the entity region" {
  let stack = stack_test_small_stack()
  let sentinel = rgb(255, 0, 255)
  let widths : Array[Int32] = [160, 320, 640, 960]
  let heights : Array[Int32] = [90, 180, 360, 540]
  for k in 0..<4 {
    let w = widths[k]
    let h = heights[k]
    let canvas = Surface::new(w, h)
    let scratch = Surface::new(w, h)
    scratch.clear(sentinel)
    draw_stack_outlined(
      canvas,
      scratch,
      stack,
      40.0,
      40.0,
      0.0,
      0.8,
      1.0,
      1,
      0.0,
      0.0,
      rgb(20, 20, 30),
    )
    let mut touched = 0
    for i in 0..<scratch.pixels.length() {
      if scratch.pixels[i] != sentinel {
        touched += 1
      }
    }
    let mut ink = 0
    for i in 0..<canvas.pixels.length() {
      if alpha_of(canvas.pixels[i]) != 0 {
        ink += 1
      }
    }
    assert_true(ink > 0 && ink < 2000)
    assert_true(touched < 2500)
  }
}

///|
test "outlined stack and rig wrappers match full-surface scratch path" {
  let stack = stack_test_small_stack()
  let color = rgb(10, 12, 20)
  let out = Surface::new(64, 48)
  let scratch = Surface::new(64, 48)
  scratch.clear(rgb(255, 0, 255))
  draw_stack_tilt_outlined(
    out, scratch, stack, 24.0, 26.0, 0.3, 0.7, 0.9, 2, 1.5, 0.4, 0.6, 0.3, color,
  )
  let expect_surface = Surface::new(64, 48)
  let ref_scratch = Surface::new(64, 48)
  ref_scratch.clear(TRANSPARENT)
  ref_scratch.reset_clip()
  draw_stack_tilt(
    ref_scratch, stack, 24.0, 26.0, 0.3, 0.7, 0.9, 2, 1.5, 0.4, 0.6, 0.3,
  )
  outline_surface(ref_scratch, color)
  blit_surface(expect_surface, ref_scratch)
  for i in 0..<out.pixels.length() {
    assert_eq(out.pixels[i], expect_surface.pixels[i])
  }
  let rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(stack, 0, 3.0, 0.0, 2.0, 0.0, 0.0, 0.4),
    ]),
  )
  let rig_out = Surface::new(64, 48)
  let rig_scratch = Surface::new(64, 48)
  rig_scratch.clear(rgb(255, 0, 255))
  draw_rig_outlined(
    rig_out, rig_scratch, rig, 24.0, 26.0, 0.3, 0.7, 0.8, 2, color,
  )
  let rig_expected = Surface::new(64, 48)
  let rig_ref_scratch = Surface::new(64, 48)
  rig_ref_scratch.clear(TRANSPARENT)
  rig_ref_scratch.reset_clip()
  draw_rig(rig_ref_scratch, rig, 24.0, 26.0, 0.3, 0.7, 0.8, 2)
  outline_surface(rig_ref_scratch, color)
  blit_surface(rig_expected, rig_ref_scratch)
  for i in 0..<rig_out.pixels.length() {
    assert_eq(rig_out.pixels[i], rig_expected.pixels[i])
  }
}
