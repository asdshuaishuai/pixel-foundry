///|
test "indexed art palettes have exact 16/32/64 nesting for A/B" {
  for variant in 0..<2 {
    let p16 = indexed_art_palette(0, variant)
    let p32 = indexed_art_palette(1, variant)
    let p64 = indexed_art_palette(2, variant)
    assert_eq(p16.length(), 16)
    assert_eq(p32.length(), 32)
    assert_eq(p64.length(), 64)
    for i in 0..<16 {
      assert_eq(p16.color(i), p32.color(i))
      assert_eq(p16.color(i), p64.color(i))
    }
    for i in 16..<32 {
      assert_eq(p32.color(i), p64.color(i))
    }
  }
}

///|
test "indexed art ramps expose four/eight deterministic palette-local stops" {
  for profile in 0..<3 {
    for material in 0..<8 {
      let ramp4 = indexed_art_ramp_indices(profile, material, 4)
      let ramp8 = indexed_art_ramp_indices(profile, material, 8)
      assert_eq(ramp4.length(), 4)
      assert_eq(ramp8.length(), 8)
      let palette = indexed_art_palette(profile, 0)
      for i in 0..<4 {
        assert_true(ramp4[i] >= 0 && ramp4[i] < palette.length())
        assert_eq(ramp4[i], indexed_art_ramp_indices(profile, material, 4)[i])
      }
      for i in 0..<8 {
        assert_true(ramp8[i] >= 0 && ramp8[i] < palette.length())
        assert_eq(ramp8[i], indexed_art_ramp_indices(profile, material, 8)[i])
      }
    }
  }
}

///|
test "indexed art A/B changes colours but preserves material/light/depth masks" {
  match
    (
      render_indexed_art(2, 0, INDEXED_ART_SEED),
      render_indexed_art(2, 1, INDEXED_ART_SEED),
    ) {
    (Some(a), Some(b)) => {
      assert_eq(a.indices.length(), INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT)
      assert_eq(b.indices.length(), a.indices.length())
      let mut different_indices = 0
      let mut different_rgba = 0
      for i in 0..<a.indices.length() {
        assert_eq(a.material_mask[i], b.material_mask[i])
        assert_eq(a.light[i], b.light[i])
        assert_eq(a.depth[i], b.depth[i])
        assert_eq(a.indices[i], b.indices[i])
        if a.rgba[i] != b.rgba[i] {
          different_rgba += 1
        }
        if a.indices[i] != b.indices[i] {
          different_indices += 1
        }
      }
      assert_eq(different_indices, 0)
      assert_true(different_rgba > 0)
    }
    _ => assert_true(false)
  }
}

///|
test "indexed art ramp/dither variants are deterministic and distinct" {
  let a4 = render_indexed_art(2, 0, INDEXED_ART_SEED)
  let a8 = render_indexed_art(2, 2, INDEXED_ART_SEED)
  let a4d = render_indexed_art(2, 4, INDEXED_ART_SEED)
  let a8d = render_indexed_art(2, 6, INDEXED_ART_SEED)
  let a4d_again = render_indexed_art(2, 4, INDEXED_ART_SEED)
  match (a4, a8, a4d, a8d, a4d_again) {
    (Some(a4), Some(a8), Some(a4d), Some(a8d), Some(a4d_again)) => {
      let mut ramp_differences = 0
      let mut dither_differences = 0
      let mut eight_dither_differences = 0
      for i in 0..<a4.indices.length() {
        if a4.indices[i] != a8.indices[i] {
          ramp_differences += 1
        }
        if a4.indices[i] != a4d.indices[i] {
          dither_differences += 1
        }
        if a8.indices[i] != a8d.indices[i] {
          eight_dither_differences += 1
        }
        assert_eq(a4d.indices[i], a4d_again.indices[i])
        assert_eq(a4d.rgba[i], a4d_again.rgba[i])
      }
      assert_true(ramp_differences > 0)
      assert_true(dither_differences > 0)
      assert_true(eight_dither_differences > 0)
    }
    _ => assert_true(false)
  }
}

///|
test "indexed art static tick and cache hits never regenerate fields" {
  let before = indexed_art_cache_generation()
  let first = render_indexed_art_at(1, 6, 0.0, INDEXED_ART_SEED)
  let after_cold = indexed_art_cache_generation()
  let later = render_indexed_art_at(1, 6, 98765.0, INDEXED_ART_SEED)
  assert_eq(after_cold, before + 1)
  assert_eq(indexed_art_cache_generation(), after_cold)
  match (first, later) {
    (Some(first), Some(later)) =>
      for i in 0..<first.rgba.length() {
        assert_eq(first.indices[i], later.indices[i])
        assert_eq(first.rgba[i], later.rgba[i])
      }
    _ => assert_true(false)
  }
}

///|
test "indexed art RGBA is strictly palette[index] at every capacity" {
  for profile in 0..<3 {
    match render_indexed_art(profile, 6, INDEXED_ART_SEED) {
      Some(frame) => {
        assert_eq(frame.rgba.length(), INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT)
        assert_eq(frame.indices.length(), frame.rgba.length())
        assert_true(
          frame.unique_colors > 0 &&
          frame.unique_colors <= frame.palette.length(),
        )
        for i in 0..<frame.rgba.length() {
          let index = frame.indices[i].to_int()
          assert_true(index >= 0 && index < frame.palette.length())
          assert_eq(frame.rgba[i], frame.palette.color(index))
          assert_eq(alpha_of(frame.rgba[i]), 255)
        }
      }
      None => assert_true(false)
    }
  }
}

///|
test "indexed art FFI publishes shared RGBA/index/palette scratch" {
  assert_eq(pf_art_render(1, 7, 123.0), 1)
  assert_eq(pf_art_size(), 256)
  assert_eq(pf_art_height(), 224)
  assert_eq(pf_art_pixels().length(), 256 * 224)
  assert_eq(pf_art_indices().length(), 256 * 224)
  assert_eq(pf_art_palette().length(), 32)
  let generation = indexed_art_cache_generation()
  assert_eq(pf_art_render(1, 7, 999.0), 1)
  assert_eq(indexed_art_cache_generation(), generation)
  assert_eq(pf_art_render(9, 0, 0.0), 0)
  assert_eq(INDEXED_ART_SEED, 1337)
  assert_eq(INDEXED_ART_CANONICAL_TICK, 0)
}

///| FNV-1a over packed indices/RGBA, computed before pooled buffers are reused.
fn indexed_art_test_hash(values : FixedArray[Byte]) -> Int32 {
  let mut hash = 0x811C9DC5
  for value in values {
    hash = (hash ^ value.to_int()) * 16777619
  }
  hash
}

///|
fn indexed_art_test_rgba_hash(values : FixedArray[Int32]) -> Int32 {
  let mut hash = 0x811C9DC5
  for value in values {
    for shift in 0..<4 {
      hash = (hash ^ ((value >> (shift * 8)) & 255)) * 16777619
    }
  }
  hash
}

///|
fn indexed_art_test_copy(frame : IndexedArtFrame) -> (FixedArray[Byte], FixedArray[Int32]) {
  (frame.indices.copy(), frame.rgba.copy())
}

///|
test "indexed art static hero goldens and all variants ignore time" {
  let golden = FixedArray::from_array([
    (0xd95837a7, 0x008618b0),
    (0x59f92452, 0x383f0f7b),
    (0xd0dd53e0, 0x68271d56),
  ])
  for profile in 0..<3 {
    match render_indexed_art(profile, 6, INDEXED_ART_SEED) {
      Some(frame) => {
        assert_eq(indexed_art_test_hash(frame.indices), golden[profile].0)
        assert_eq(indexed_art_test_rgba_hash(frame.rgba), golden[profile].1)
      }
      None => assert_true(false)
    }
    for variant in 0..<8 {
      let first = render_indexed_art_at(profile, variant, 0.0, INDEXED_ART_SEED)
      let (indices, rgba) = match first {
        Some(frame) => indexed_art_test_copy(frame)
        None => (FixedArray::make(0, 0), FixedArray::make(0, 0))
      }
      let later = render_indexed_art_at(profile, variant, 98765.0, INDEXED_ART_SEED)
      match later {
        Some(frame) =>
          for i in 0..<indices.length() {
            assert_eq(indices[i], frame.indices[i])
            assert_eq(rgba[i], frame.rgba[i])
          }
        None => assert_true(false)
      }
    }
  }
}

///|
test "indexed art animation clock floors at twelve fps" {
  assert_eq(indexed_art_animation_tick(0.0), 0L)
  assert_eq(indexed_art_animation_tick(83.0), 0L)
  assert_eq(indexed_art_animation_tick(84.0), 1L)
  assert_eq(indexed_art_animation_tick(99.0), 1L)
  assert_eq(indexed_art_animation_tick(100.0), 1L)
  assert_eq(indexed_art_animation_tick(1000.0), 12L)
  assert_eq(indexed_art_animation_tick(123456789012.0), 1481481468L)
}

///|
test "indexed art animated seeks are deterministic in arbitrary order" {
  let variant = ART_VARIANT_ANIMATED | ART_VARIANT_RAMP_8 | ART_VARIANT_DITHER
  let zero = render_indexed_art_at(2, variant, 0.0, INDEXED_ART_SEED)
  let zero_copy = indexed_art_test_copy(zero.unwrap())
  for time_ms in [700.0, 84.0, 1250.0, 84.0, 0.0] {
    match render_indexed_art_at(2, variant, time_ms, INDEXED_ART_SEED) {
      Some(frame) => {
        assert_eq(frame.animated, true)
        assert_eq(frame.tick, indexed_art_animation_tick(time_ms))
        if time_ms == 0.0 {
          for i in 0..<zero_copy.0.length() {
            assert_eq(zero_copy.0[i], frame.indices[i])
            assert_eq(zero_copy.1[i], frame.rgba[i])
          }
        }
      }
      None => assert_true(false)
    }
  }
  let start = render_indexed_art_at(2, variant, 0.0, INDEXED_ART_SEED)
  let start_hash = indexed_art_test_hash(start.unwrap().indices)
  let cycle = render_indexed_art_at(2, variant, 24000.0, INDEXED_ART_SEED)
  match cycle {
    Some(frame) => assert_eq(indexed_art_test_hash(frame.indices), start_hash)
    None => assert_true(false)
  }
}

///|
test "indexed art animated cache keys include tick and same tick hits" {
  let variant = ART_VARIANT_ANIMATED | ART_VARIANT_RAMP_8
  let first = render_indexed_art_at(1, variant, 84.0, INDEXED_ART_SEED)
  let generation = indexed_art_cache_generation()
  let first_copy = indexed_art_test_copy(first.unwrap())
  let hit = render_indexed_art_at(1, variant, 99.0, INDEXED_ART_SEED)
  assert_eq(indexed_art_cache_generation(), generation)
  match (first, hit) {
    (Some(first), Some(hit)) => {
      assert_eq(first.tick, 1L)
      assert_eq(hit.tick, 1L)
      for i in 0..<first_copy.0.length() {
        assert_eq(first.indices[i], hit.indices[i])
        assert_eq(first.rgba[i], hit.rgba[i])
      }
    }
    _ => assert_true(false)
  }
  let next = render_indexed_art_at(1, variant, 167.0, INDEXED_ART_SEED)
  assert_eq(indexed_art_cache_generation(), generation + 1)
  match next {
    Some(frame) => {
      assert_eq(frame.tick, 2L)
      assert_true(indexed_art_test_hash(frame.indices) != indexed_art_test_hash(first_copy.0))
    }
    None => assert_true(false)
  }
}

///|
test "indexed art animated palette A/B preserves every index and field" {
  let variant = ART_VARIANT_ANIMATED | ART_VARIANT_RAMP_8 | ART_VARIANT_DITHER
  let a = render_indexed_art_at(2, variant, 500.0, INDEXED_ART_SEED)
  let b = render_indexed_art_at(2, variant | ART_VARIANT_PALETTE_B, 500.0, INDEXED_ART_SEED)
  match (a, b) {
    (Some(a), Some(b)) => {
      let mut rgba_differences = 0
      for i in 0..<a.indices.length() {
        assert_eq(a.indices[i], b.indices[i])
        assert_eq(a.material_mask[i], b.material_mask[i])
        assert_eq(a.light[i], b.light[i])
        assert_eq(a.depth[i], b.depth[i])
        if a.rgba[i] != b.rgba[i] { rgba_differences += 1 }
      }
      assert_true(rgba_differences > 0)
    }
    _ => assert_true(false)
  }
}

///|
test "indexed art animated ramp and dither remain distinct" {
  let a4 = render_indexed_art_at(2, ART_VARIANT_ANIMATED, 500.0, INDEXED_ART_SEED)
  let a4_copy = indexed_art_test_copy(a4.unwrap())
  let a8 = render_indexed_art_at(2, ART_VARIANT_ANIMATED | ART_VARIANT_RAMP_8, 500.0, INDEXED_ART_SEED)
  let a8_copy = indexed_art_test_copy(a8.unwrap())
  let a4d = render_indexed_art_at(2, ART_VARIANT_ANIMATED | ART_VARIANT_DITHER, 500.0, INDEXED_ART_SEED)
  let a8d = render_indexed_art_at(2, ART_VARIANT_ANIMATED | ART_VARIANT_RAMP_8 | ART_VARIANT_DITHER, 500.0, INDEXED_ART_SEED)
  let mut ramp_differences = 0
  let mut dither_differences = 0
  let mut eight_dither_differences = 0
  for i in 0..<a4_copy.0.length() {
    if a4_copy.0[i] != a8_copy.0[i] { ramp_differences += 1 }
    if a4_copy.0[i] != a4d.unwrap().indices[i] { dither_differences += 1 }
    if a8_copy.0[i] != a8d.unwrap().indices[i] { eight_dither_differences += 1 }
  }
  assert_true(ramp_differences > 0)
  assert_true(dither_differences > 0)
  assert_true(eight_dither_differences > 0)
}

///|
test "indexed art animated output is opaque, indexed and palette-bounded" {
  for profile in 0..<3 {
    match render_indexed_art_at(profile, 14, 1250.0, INDEXED_ART_SEED) {
      Some(frame) => {
        assert_eq(frame.rgba.length(), INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT)
        assert_true(frame.unique_colors > 0 && frame.unique_colors <= frame.palette.length())
        for i in 0..<frame.rgba.length() {
          let index = frame.indices[i].to_int()
          assert_true(index >= 0 && index < frame.palette.length())
          assert_eq(frame.rgba[i], frame.palette.color(index))
          assert_eq(alpha_of(frame.rgba[i]), 255)
        }
      }
      None => assert_true(false)
    }
  }
}

///|
test "indexed art animated frames never mutate the shared static base" {
  let static_frame = render_indexed_art(2, 6, INDEXED_ART_SEED)
  let before = indexed_art_test_copy(static_frame.unwrap())
  let animated = render_indexed_art_at(2, 14, 750.0, INDEXED_ART_SEED)
  ignore(animated.unwrap());
  let after = render_indexed_art(2, 6, INDEXED_ART_SEED)
  match after {
    Some(frame) =>
      for i in 0..<before.0.length() {
        assert_eq(before.0[i], frame.indices[i])
        assert_eq(before.1[i], frame.rgba[i])
      }
    None => assert_true(false)
  }
}
