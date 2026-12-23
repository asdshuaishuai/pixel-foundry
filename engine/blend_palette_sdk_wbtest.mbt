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
  blit_surface_mode(s2, layer, -2, -2, BLEND_MULTIPLY)
  assert_eq(s2.get_pixel(0, 0), rgb(100, 75, 0))
  blit_surface_mode(s2, layer, 100, 100, BLEND_ADD)
  assert_eq(s2.get_pixel(7, 7), base)
  s.fill_rect_mode(0, 0, 6, 6, TRANSPARENT, BLEND_ADD)
  assert_eq(s.get_pixel(0, 0), base)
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
test "SDK surface sizes: invalid allocations do not consume handles" {
  let first_free = sdk_surface_new(1, 1)
  assert_true(first_free > 0)
  sdk_surface_destroy(first_free)

  assert_eq(sdk_surface_new(0, 1), 0)
  assert_eq(sdk_surface_new(1, 0), 0)
  assert_eq(sdk_surface_new(-1, 1), 0)
  assert_eq(sdk_surface_new(4097, 4097), 0)
  assert_eq(sdk_surface_new(65536, 65536), 0)
  assert_eq(sdk_surface_new(2147483647, 2147483647), 0)

  let valid = sdk_surface_new(2, 3)
  assert_eq(valid, first_free)
  assert_eq(sdk_surface_width(valid), 2)
  assert_eq(sdk_surface_height(valid), 3)
  sdk_surface_destroy(valid)
}

///|
test "SDK sprite sizes: invalid allocations do not consume handles" {
  let first_free = sdk_sprite_new(1, 1)
  assert_true(first_free > 0)
  sdk_sprite_destroy(first_free)

  assert_eq(sdk_sprite_new(0, 1), 0)
  assert_eq(sdk_sprite_new(-1, 1), 0)
  assert_eq(sdk_sprite_new(4097, 4097), 0)
  assert_eq(sdk_sprite_new(65536, 65536), 0)
  assert_eq(sdk_sprite_new(2147483647, 2), 0)
  assert_eq(sdk_sprite_from_surface(0), 0)

  let valid = sdk_sprite_new(2, 3)
  assert_eq(valid, first_free)
  assert_eq(sdk_sprite_width(valid), 2)
  assert_eq(sdk_sprite_height(valid), 3)
  sdk_sprite_destroy(valid)

  let sheet = sdk_sprite_new(2, 2)
  let frame_slot = sdk_sprite_new(1, 1)
  sdk_sprite_destroy(frame_slot)
  assert_eq(sdk_sprite_sheet_frame(sheet, 0, 0, 1), 0)
  assert_eq(sdk_sprite_sheet_frame(sheet, 0, 3, 1), 0)
  assert_eq(sdk_sprite_sheet_frame(sheet, 9, 1, 1), 0)
  let frame = sdk_sprite_sheet_frame(sheet, 0, 1, 1)
  assert_eq(frame, frame_slot)
  sdk_sprite_destroy(frame)
  sdk_sprite_destroy(sheet)
}

///|
test "SDK stack sizes: invalid volumes do not consume handles" {
  let first_free = sdk_stack_new(1, 1, 1)
  assert_true(first_free > 0)
  sdk_stack_destroy(first_free)

  assert_eq(sdk_stack_new(0, 1, 1), 0)
  assert_eq(sdk_stack_new(1, -1, 1), 0)
  assert_eq(sdk_stack_new(1, 1, 0), 0)
  assert_eq(sdk_stack_new(4096, 4096, 2), 0)
  assert_eq(sdk_stack_new(65536, 65536, 2), 0)
  assert_eq(sdk_stack_new(2147483647, 2147483647, 2147483647), 0)

  let valid = sdk_stack_new(2, 3, 4)
  assert_eq(valid, first_free)
  assert_eq(sdk_stack_width(valid), 2)
  assert_eq(sdk_stack_height(valid), 3)
  assert_eq(sdk_stack_count(valid), 4)
  sdk_stack_destroy(valid)
}

///|
test "SDK animation and clip validation preserves their handle pools" {
  let durations = sdk_anim_durations()
  let old_duration = durations[0]
  let first_anim = sdk_anim_new_equal(1, 10.0, LOOP_LOOP)
  assert_true(first_anim > 0)
  sdk_anim_destroy(first_anim)
  durations[0] = 0.0
  assert_eq(sdk_anim_new(0, LOOP_LOOP), 0)
  assert_eq(sdk_anim_new(65, LOOP_LOOP), 0)
  assert_eq(sdk_anim_new(1, LOOP_LOOP), 0)
  assert_eq(sdk_anim_new_equal(0, 10.0, LOOP_LOOP), 0)
  assert_eq(sdk_anim_new_equal(1, 0.0, LOOP_LOOP), 0)
  durations[0] = 0.1
  let valid_anim = sdk_anim_new(1, LOOP_LOOP)
  assert_eq(valid_anim, first_anim)
  sdk_anim_destroy(valid_anim)

  let stack = sdk_stack_new(1, 1, 1)
  let clip_stacks = sdk_clip_scratch()
  let old_stack = clip_stacks[0]
  clip_stacks[0] = stack
  durations[0] = 0.1
  let first_clip = sdk_clip_new(1, LOOP_LOOP)
  assert_true(first_clip > 0)
  sdk_clip_destroy(first_clip)
  assert_eq(sdk_clip_new(0, LOOP_LOOP), 0)
  assert_eq(sdk_clip_new(65, LOOP_LOOP), 0)
  clip_stacks[0] = 0
  assert_eq(sdk_clip_new(1, LOOP_LOOP), 0)
  clip_stacks[0] = stack
  durations[0] = 0.0
  assert_eq(sdk_clip_new(1, LOOP_LOOP), 0)
  durations[0] = 0.1
  let valid_clip = sdk_clip_new(1, LOOP_LOOP)
  assert_eq(valid_clip, first_clip)
  sdk_clip_destroy(valid_clip)
  sdk_stack_destroy(stack)
  clip_stacks[0] = old_stack
  durations[0] = old_duration
}

///|
