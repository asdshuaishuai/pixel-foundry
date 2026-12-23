///|
/// The compiled registry preserves the full public catalog and stable ids.
test "vfx registry contains the complete categorized catalog" {
  let effects = vfx_library()
  assert_eq(effects.length(), 244)
  let kinds = FixedArray::make(21, false)
  for i in 0..<effects.length() {
    let effect = effects[i]
    assert_eq(effect.id, i)
    assert_true(effect.kind >= 0 && effect.kind < 21)
    assert_true(effect.variant >= 0)
    assert_true(effect.duration_ms > 0)
    assert_true(effect.fps > 0)
    assert_true(effect.source_width > 0 && effect.source_height > 0)
    kinds[effect.kind] = true
  }
  for present in kinds {
    assert_true(present)
  }
}

///|
/// Every recipe has three ordered canonical events.
test "vfx event timelines are ordered and bounded" {
  for effect in vfx_library() {
    let events = vfx_events(effect)
    assert_eq(events.length(), 3)
    assert_eq(events[0].time_ms, 0)
    assert_eq(events[2].time_ms, effect.duration_ms)
    assert_true(events[1].time_ms >= 0 && events[1].time_ms <= effect.duration_ms)
  }
}

///|
/// Critter cards are complete scenes, not transparent stickers: sky and floor
/// cover at least 95% of the frame while the creature retains readable ink.
test "vfx critter frames include scenic backdrops" {
  let effects = vfx_library()
  for id in 232..<244 {
    let effect = effects[id]
    let frame = render_vfx(effect, effect.duration_ms.to_double() * 0.5, 17).unwrap()
    let mut empty = 0
    for index in frame.field.index {
      if index.to_int() == 255 {
        empty += 1
      }
    }
    assert_true(empty * 20 < frame.field.index.length())
    assert_true(frame.field.fx_pixels > 1000)
  }
}

///|
/// Representative recipes render, replay and respect loop/end semantics.
test "vfx frames are deterministic palette local and bounded" {
  let effects = vfx_library()
  let ids = [0, 13, 26, 39, 52, 65, 78, 91, 104, 117, 130, 143, 156, 169, 182, 195, 208, 221, 233, 243]
  for id in ids {
    let effect = effects[id]
    let time = effect.duration_ms.to_double() * 0.5
    let first = render_vfx(effect, time, 17).unwrap()
    assert_eq(first.field.width, VFX_WIDTH)
    assert_eq(first.field.height, VFX_HEIGHT)
    assert_true(first.field.fx_pixels > 0)
    assert_true(first.field.unique_colors > 0)
    let indices = creature_test_hash_i8(first.field.index)
    let rgba = creature_test_hash(first.field.rgba)
    let display = creature_test_hash(first.field.display)
    let light = creature_test_hash_i8(first.field.light)
    ignore(render_vfx(effects[(id + 7) % effects.length()], 0.0, 99))
    let again = render_vfx(effect, time, 17).unwrap()
    assert_eq(creature_test_hash_i8(again.field.index), indices)
    assert_eq(creature_test_hash(again.field.rgba), rgba)
    assert_eq(creature_test_hash(again.field.display), display)
    assert_eq(creature_test_hash_i8(again.field.light), light)
    if effect.looping {
      let start = render_vfx(effect, 0.0, 17).unwrap()
      let start_indices = creature_test_hash_i8(start.field.index)
      let start_rgba = creature_test_hash(start.field.rgba)
      let start_display = creature_test_hash(start.field.display)
      let start_light = creature_test_hash_i8(start.field.light)
      let wrap = render_vfx(effect, effect.duration_ms.to_double(), 17).unwrap()
      assert_eq(creature_test_hash_i8(wrap.field.index), start_indices)
      assert_eq(creature_test_hash(wrap.field.rgba), start_rgba)
      assert_eq(creature_test_hash(wrap.field.display), start_display)
      assert_eq(creature_test_hash_i8(wrap.field.light), start_light)
    } else {
      let end = render_vfx(effect, effect.duration_ms.to_double(), 17).unwrap()
      assert_eq(end.field.fx_pixels, 0)
      assert_eq(end.field.light_sum, 0)
    }
  }
}

///|
/// The gallery composite keeps the indexed QA buffers untouched while adding
/// the independent emission plane into the visible colour image.
test "vfx display composite adds light without changing indexed pixels" {
  let effect = vfx_library()[232]
  let frame = render_vfx(effect, 1200.0, 17).unwrap()
  let background = rgb(20, 18, 36)
  let mut lit = 0
  for offset in 0..<frame.field.light.length() {
    if frame.field.light[offset].to_int() == 0 { continue }
    let source = frame.field.display[offset]
    let base = blend(rgba(red_of(source), green_of(source), blue_of(source), frame.field.coverage[offset].to_int()), background)
    if vfx_composite_pixel(frame.field, offset, background, 30, 0) != base { lit += 1 }
  }
  assert_true(lit > 0)
  assert_true(frame.field.display.length() == frame.field.rgba.length())
}

///|
/// Ordered dithering belongs to the indexed QA buffer only. The display buffer
/// keeps continuous coverage even when the raw pixel is rejected by Bayer.
test "vfx display coverage smooths rejected dither pixels" {
  let field = creature_acquire_field(4, 4).unwrap()
  creature_effect_clear(field)
  let palette = vfx_palette(0)
  vfx_paint_dither(field, palette, 1, 1, 1, 2, 0.1, 0, 0)
  assert_eq(field.index[1 * 4 + 1].to_int(), 255)
  assert_true(field.coverage[1 * 4 + 1].to_int() > 0)
  assert_eq(field.display[1 * 4 + 1], palette[1][2])
}

///|
/// Semi-transparent display layers composite over existing opaque colour
/// instead of replacing it; coverage stays opaque and the indexed QA pixel
/// keeps its rejected-Bayer value.
test "vfx display dither layer preserves opaque undercolour" {
  let field = creature_acquire_field(4, 4).unwrap()
  creature_effect_clear(field)
  let palette = vfx_palette(0)
  vfx_paint(field, palette, 1, 1, 1, 2, 0)
  let under = field.display[1 * 4 + 1]
  vfx_paint_dither(field, palette, 1, 1, 2, 4, 0.1, 0, 0)
  assert_eq(field.index[1 * 4 + 1].to_int(), 1 * CREATURE_RAMP_STOPS + 2)
  assert_eq(field.coverage[1 * 4 + 1].to_int(), 255)
  assert_true(field.display[1 * 4 + 1] != under)
  assert_true(field.display[1 * 4 + 1] != palette[2][4])
}

///|
/// HD gallery mode renders supported categories into a genuine 320×240 field
/// and restores the canonical 160×120 target after every frame. Unsupported
/// categories fall back to the canonical field and are upscaled by blitting.
test "vfx HD gallery render target and canonical fallback" {
  let effects = vfx_library()
  let mut hd_seen = 0
  for effect in effects {
    if !vfx_effect_hd(effect) { continue }
    hd_seen += 1
    let time = vfx_events(effect)[1].time_ms.to_double()
    let frame = render_vfx_at(effect, time, 17, 2).unwrap()
    assert_eq(frame.field.width, 320)
    assert_eq(frame.field.height, 240)
    assert_true(frame.field.fx_pixels > 0 || effect.kind == 16)
    assert_eq(frame.field.display.length(), 320 * 240)
    assert_eq(vfx_target_w(), VFX_WIDTH)
    assert_eq(vfx_target_h(), VFX_HEIGHT)
  }
  assert_true(hd_seen > 50)
  let critter = effects[232]
  assert_true(!vfx_effect_hd(critter))
  let fallback = render_vfx_at(critter, 1200.0, 17, 2).unwrap()
  assert_eq(fallback.field.width, VFX_WIDTH)
  assert_eq(fallback.field.height, VFX_HEIGHT)
}

///|
/// The inlined HD weather cell hash must remain bit-identical to the original
/// rand4 -> vfx_hash -> indexed_art_noise chain it replaces.
test "vfx weather field cell hash matches helper chain" {
  for seed_v in [17, 3, 99, -5] {
    for ix in [-7, 0, 3, 31] {
      for iy in [-3, 0, 5, 17] {
        for n in [4, 8, 16, 32] {
          assert_eq(
            vfx_weather_cell(ix, iy, seed_v * 6571, n),
            vfx_weather_rand4(ix, iy, seed_v, n),
          )
        }
      }
    }
  }
}

///|
/// HD 2× rendering must scale point/line primitives into target-density blocks.
/// Shader/source/plane recipes paint at least 2× the canonical FX work, while
/// canvas-scaled UI/transition recipes are checked for real target dimensions.
/// Representative point/line-heavy recipes must fill the 2×2 block behind each
/// covered 1× pixel instead of collapsing to a single target pixel.
test "vfx HD target scales point line coverage into 2x2 blocks" {
  let effects = vfx_library()
  let mut hd_seen = 0
  for effect in effects {
    if !vfx_effect_hd(effect) { continue }
    hd_seen += 1
    let time = vfx_events(effect)[1].time_ms.to_double()
    let low = render_vfx_at(effect, time, 17, 1).unwrap()
    let c1 = low.field.fx_pixels
    assert_true(c1 > 0)
    let high = render_vfx_at(effect, time, 17, 2).unwrap()
    let c2 = high.field.fx_pixels
    assert_eq(high.field.width, VFX_WIDTH * 2)
    assert_eq(high.field.height, VFX_HEIGHT * 2)
    assert_eq(vfx_target_w(), VFX_WIDTH)
    assert_eq(vfx_target_h(), VFX_HEIGHT)
    let canvas_scaled = effect.kind == 6 || effect.kind == 17 || effect.kind == 18 || effect.kind == 19
    if !canvas_scaled {
      assert_true(c2 >= c1 * 2)
      assert_true(c2 <= c1 * 12)
    }
  }
  assert_eq(hd_seen, 230)
  let ids = [56, 142, 150, 154, 188]
  for id in ids {
    let effect = effects[id]
    let time = vfx_events(effect)[1].time_ms.to_double()
    let low = render_vfx_at(effect, time, 17, 1).unwrap()
    let covered = FixedArray::make(VFX_WIDTH * VFX_HEIGHT, false)
    for i in 0..<covered.length() {
      covered[i] = low.field.coverage[i].to_int() > 0 && low.field.index[i].to_int() != 255
    }
    let high = render_vfx_at(effect, time, 17, 2).unwrap()
    assert_eq(high.field.width, VFX_WIDTH * 2)
    assert_eq(high.field.height, VFX_HEIGHT * 2)
    for y in 0..<VFX_HEIGHT {
      for x in 0..<VFX_WIDTH {
        if !covered[y * VFX_WIDTH + x] { continue }
        for dy in 0..<2 {
          for dx in 0..<2 {
            let offset = (y * 2 + dy) * (VFX_WIDTH * 2) + x * 2 + dx
            assert_true(high.field.coverage[offset].to_int() > 0)
          }
        }
      }
    }
  }
}

///|
/// Authored colour fidelity: impact frame is pure black/white, transition
/// palettes address the authored ramp directly with a dedicated ink slot, and
/// all twelve critters expose their hand-authored ramps and secondary colours.
test "vfx authored palettes keep exact colors and ink slots" {
  let impact = vfx_impact_recipe_palette(7)
  for s in 0..<5 {
    for m in 0..<3 { assert_eq(impact[m][s], dsl_parse_hex_string("#000000")) }
    for m in 3..<6 { assert_eq(impact[m][s], dsl_parse_hex_string("#ffffff")) }
  }
  let blinds = vfx_transition_recipe_palette(0)
  assert_eq(blinds[0][0], dsl_parse_hex_string("#0b0a10"))
  assert_eq(blinds[0][1], dsl_parse_hex_string("#33241a"))
  assert_eq(blinds[1][2], dsl_parse_hex_string("#ffffff"))
  assert_eq(blinds[1][4], dsl_parse_hex_string("#0b0a10"))
  let glitch = vfx_transition_recipe_palette(4)
  assert_eq(glitch[0][2], dsl_parse_hex_string("#ff2d6f"))
  for v in 0..<10 {
    let palette = vfx_transition_recipe_palette(v)
    assert_eq(palette.length(), 6)
    for row in palette { assert_eq(row.length(), 5) }
    assert_eq(palette[1][4], dsl_parse_hex_string("#0b0a10"))
  }
  let c0 = vfx_critter_palette(0)
  assert_eq(c0[1][4], dsl_parse_hex_string("#866089"))
  assert_eq(c0[5][1], dsl_parse_hex_string("#ff3b30"))
  let c1 = vfx_critter_palette(1)
  assert_eq(c1[3][0], dsl_parse_hex_string("#f0b030"))
  assert_eq(c1[5][4], dsl_parse_hex_string("#eaf6ff"))
  let c2 = vfx_critter_palette(2)
  assert_eq(c2[5][1], dsl_parse_hex_string("#c8641a"))
  assert_eq(c2[4][4], dsl_parse_hex_string("#ffffff"))
  let c3 = vfx_critter_palette(3)
  assert_eq(c3[3][0], dsl_parse_hex_string("#c42a3a"))
  assert_eq(c3[5][0], dsl_parse_hex_string("#0c2a14"))
  let c4 = vfx_critter_palette(4)
  assert_eq(c4[4][4], dsl_parse_hex_string("#f4fff8"))
  assert_eq(c4[5][1], dsl_parse_hex_string("#d8582a"))
  let c5 = vfx_critter_palette(5)
  assert_eq(c5[4][1], dsl_parse_hex_string("#c9281f"))
  assert_eq(c5[3][3], dsl_parse_hex_string("#efe2bf"))
  let c6 = vfx_critter_palette(6)
  assert_eq(c6[5][0], dsl_parse_hex_string("#e8607a"))
  assert_eq(c6[1][0], dsl_parse_hex_string("#3a2a08"))
  let c7 = vfx_critter_palette(7)
  assert_eq(c7[5][4], dsl_parse_hex_string("#ffffff"))
  assert_eq(c7[1][1], dsl_parse_hex_string("#232c52"))
  let c8 = vfx_critter_palette(8)
  assert_eq(c8[2][2], dsl_parse_hex_string("#7a3cb8"))
  assert_eq(c8[5][4], dsl_parse_hex_string("#b8fbff"))
  let c9 = vfx_critter_palette(9)
  assert_eq(c9[3][1], dsl_parse_hex_string("#47c752"))
  assert_eq(c9[4][4], dsl_parse_hex_string("#f0ffd2"))
  let c10 = vfx_critter_palette(10)
  assert_eq(c10[5][2], dsl_parse_hex_string("#e8304a"))
  assert_eq(c10[4][2], dsl_parse_hex_string("#f0d878"))
  let c11 = vfx_critter_palette(11)
  assert_eq(c11[4][2], dsl_parse_hex_string("#a8fff0"))
  assert_eq(c11[2][2], dsl_parse_hex_string("#1fa8a8"))
}
