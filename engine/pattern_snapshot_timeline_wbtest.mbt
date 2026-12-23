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
