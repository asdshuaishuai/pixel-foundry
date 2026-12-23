///| Focused semantic and lifecycle regressions for VFX rendering, scratch
///| reuse, gallery/card state and the raw field-display/generation ABI.

///|
fn vfx_contract_covered_block(field : CreatureField, x : Int32, y : Int32, scale : Int32) -> Bool {
  for dy in 0..<scale {
    for dx in 0..<scale {
      let offset = (y * scale + dy) * field.width + x * scale + dx
      if field.coverage[offset].to_int() == 0 { return false }
    }
  }
  true
}

///|
fn vfx_contract_count_translucent_material(field : CreatureField, material : Int32, max_y : Int32) -> Int32 {
  let mut count = 0
  for offset in 0..<field.index.length() {
    if offset / field.width >= max_y { continue }
    let index = field.index[offset].to_int()
    let coverage = field.coverage[offset].to_int()
    if index != 255 && index / CREATURE_RAMP_STOPS == material && coverage > 0 && coverage < 255 {
      count += 1
    }
  }
  count
}

///|
fn vfx_contract_frame_hash(frame : VfxFrame) -> Array[Int32] {
  [
    creature_test_hash_i8(frame.field.index),
    creature_test_hash(frame.field.rgba),
    creature_test_hash(frame.field.display),
    creature_test_hash_i8(frame.field.light),
    creature_test_hash_i8(frame.field.coverage),
  ]
}

///|
fn vfx_contract_hashes_equal(left : Array[Int32], right : Array[Int32]) -> Bool {
  if left.length() != right.length() { return false }
  for i in 0..<left.length() {
    if left[i] != right[i] { return false }
  }
  true
}

///|
fn vfx_contract_gallery_hash(
  clarity : Int32,
  ids : FixedArray[Int32],
  selected : Int32,
  time_ms : Double,
  seed : Int32,
) -> Int32 {
  let height = pf_vfx_set_clarity(clarity)
  let expected_height = if clarity == 1 { 840 } else { 540 }
  if height != expected_height { abort("unexpected VFX gallery clarity height") }
  let view = pf_vfx_gallery_ids()
  for i in 0..<ids.length() { view[i] = ids[i] }
  if pf_vfx_render_gallery(ids.length(), selected, time_ms, seed) != 1 { abort("VFX gallery render failed") }
  creature_test_hash(g_vfx_gallery.pixels)
}

///|
fn vfx_contract_lab_hash(effect : VfxEffect, time_ms : Double, seed : Int32) -> Int32 {
  if pf_vfx_render_lab(effect.id, time_ms, seed) != 1 { abort("VFX lab render failed") }
  creature_test_hash(g_vfx_stage.pixels)
}

///|
test "vfx level up pillar stays covered below the title" {
  let effects = vfx_library()
  let effect = effects[209]
  assert_eq(effect.name, "Level up")
  for scale in [1, 2] {
    for ms in [400, 600, 800, 1000] {
      let frame = render_vfx_at(effect, ms.to_double(), 17, scale).unwrap()
      assert_eq(frame.field.width, VFX_WIDTH * scale)
      assert_eq(frame.field.height, VFX_HEIGHT * scale)
      for y in 64..=109 {
        assert_true(vfx_contract_covered_block(frame.field, 80, y, scale))
      }
    }
  }
}

///|
fn vfx_contract_quest_glyph(code : Int32) -> FixedArray[Int32] {
  match code {
    81 => FixedArray::from_array([2, 5, 5, 7, 3])
    85 => FixedArray::from_array([5, 5, 5, 5, 7])
    69 => FixedArray::from_array([7, 4, 6, 4, 7])
    83 => FixedArray::from_array([3, 4, 2, 1, 6])
    84 => FixedArray::from_array([7, 2, 2, 2, 2])
    67 => FixedArray::from_array([3, 4, 4, 4, 3])
    79 => FixedArray::from_array([2, 5, 5, 5, 2])
    77 => FixedArray::from_array([5, 7, 7, 5, 5])
    80 => FixedArray::from_array([6, 5, 6, 4, 4])
    76 => FixedArray::from_array([4, 4, 4, 4, 7])
    _ => abort("unexpected Quest Complete glyph")
  }
}

///|
test "vfx quest complete renders every title glyph at 800 1000 and 1200 ms" {
  let effects = vfx_library()
  let effect = effects[210]
  assert_eq(effect.name, "Quest complete")
  let text = "QUEST COMPLETE"
  let chars = text.to_array()
  let ts = 2
  let tw = vfx_ui_textw(text, ts)
  let tx = -tw / 2 - 4
  let edge = vfx_ui_material(7) * CREATURE_RAMP_STOPS + 4
  let fill = vfx_ui_material(5) * CREATURE_RAMP_STOPS + 4
  let lower = vfx_ui_material(4) * CREATURE_RAMP_STOPS + 4
  let under = vfx_ui_material(3) * CREATURE_RAMP_STOPS + 4
  let sparkle = vfx_ui_material(6) * CREATURE_RAMP_STOPS + 4
  for scale in [1, 2] {
    for ms in [800, 1000, 1200] {
      let frame = render_vfx_at(effect, ms.to_double(), 17, scale).unwrap()
      assert_eq(frame.field.width, VFX_WIDTH * scale)
      assert_eq(frame.field.height, VFX_HEIGHT * scale)
      for i in 0..<chars.length() {
        let code = chars[i].to_int()
        if code == 32 { continue }
        let x = 80 + tx + i * 4 * ts
        let glyph_rows = vfx_contract_quest_glyph(code)
        assert_eq(glyph_rows.length(), 5)
        let mut core_pixels = 0
        for row in 0..<5 {
          let glyph = glyph_rows[row]
          let expected = if row == 0 { edge } else if row == 1 { fill } else if row < 4 { lower } else { under }
          for column in 0..<3 {
            if (glyph & (1 << (2 - column))) == 0 { continue }
            core_pixels += 1
            for dy in 0..<scale {
              for dx in 0..<scale {
                let px = (x + column * ts) * scale + dx
                let py = (55 + row * ts) * scale + dy
                let offset = py * frame.field.width + px
                let actual = frame.field.index[offset].to_int()
                let sparkle_overlay = actual == sparkle && frame.field.light[offset].to_int() > 35
                if actual != expected && !sparkle_overlay {
                  abort("Quest Complete glyph mismatch: scale=\{scale} time=\{ms}ms glyph=\{i} row=\{row} column=\{column}: \{actual} != \{expected}")
                }
              }
            }
          }
        }
        assert_true(core_pixels > 0)
      }
    }
  }
}

///|
test "vfx thunderclap aftermath survives past the initial burst" {
  let effect = vfx_library()[67]
  assert_eq(effect.name, "Thunderclap")
  for scale in [1, 2] {
    for ms in [760, 950, 1200, 1500] {
      let frame = render_vfx_at(effect, ms.to_double(), 17, scale).unwrap()
      assert_true(frame.field.fx_pixels > 0)
      if ms >= 1200 {
        assert_true(vfx_contract_count_translucent_material(frame.field, 0, frame.field.height * 3 / 4) > 0)
      }
    }
  }
}

///|
test "vfx zap hit burn persists until the end boundary" {
  let effect = vfx_library()[68]
  let origin_x = vfx_lightning_round(76.0 * VFX_WIDTH.to_double() / 144.0)
  let origin_y = vfx_lightning_round(56.0 * VFX_HEIGHT.to_double() / 112.0)
  for scale in [1, 2] {
    for ms in [810, 890] {
      let frame = render_vfx_at(effect, ms.to_double(), 17, scale).unwrap()
      assert_true(frame.field.fx_pixels > 0)
      let mut origin_material = 0
      for dy in 0..<scale {
        for dx in 0..<scale {
          let offset = (origin_y * scale + dy) * frame.field.width + origin_x * scale + dx
          let coverage = frame.field.coverage[offset].to_int()
          assert_true(coverage > 0)
          if ms == 890 { assert_true(coverage <= 32) }
          let index = frame.field.index[offset].to_int()
          if index != 255 && index / CREATURE_RAMP_STOPS == 0 { origin_material += 1 }
        }
      }
      assert_true(origin_material > 0)
    }
    let end = render_vfx_at(effect, 900.0, 17, scale).unwrap()
    assert_eq(end.field.fx_pixels, 0)
  }
}

///|
fn vfx_contract_respawn_backdrop(palette : FixedArray[FixedArray[Int32]]) -> CreatureField {
  let field = CreatureField::try_new(VFX_WIDTH, VFX_HEIGHT).unwrap()
  creature_effect_clear(field)
  vfx_source_reset()
  vfx_set_target(VFX_WIDTH, VFX_HEIGHT)
  let floor_y = vfx_spawn_y(0.0, 136.0, 128, 150)
  vfx_scene_backdrop(field, palette, 17, 5, floor_y)
  vfx_source_reset()
  vfx_set_target(VFX_WIDTH, VFX_HEIGHT)
  field
}

///|
fn vfx_contract_respawn_single_composite(
  field : CreatureField,
  backdrop : CreatureField,
  x : Int32,
  strand_index : Int32,
  strand_color : Int32,
  coverage : Double,
) -> Bool {
  let alpha = (coverage * 255.0).to_int()
  for y in 0..<field.height {
    let offset = y * field.width + x
    // Indexed ink and raw display/coverage must come from the same offset. The
    // expected display is exactly one dither blend over the opaque backdrop.
    if field.index[offset].to_int() == strand_index && field.rgba[offset] == strand_color {
      let previous = backdrop.display[offset]
      let previous_coverage = backdrop.coverage[offset].to_int()
      let old_weight = previous_coverage * (255 - alpha) / 255
      let total = alpha + old_weight
      if total <= 0 { continue }
      let expected = rgba(
        (red_of(strand_color) * alpha + red_of(previous) * old_weight) / total,
        (green_of(strand_color) * alpha + green_of(previous) * old_weight) / total,
        (blue_of(strand_color) * alpha + blue_of(previous) * old_weight) / total,
        255,
      )
      if field.display[offset] == expected && field.coverage[offset].to_int() == total {
        return true
      }
    }
  }
  false
}

///|
test "vfx respawn target allocator matches reviewed columns and single composite raw pixels" {
  let effect = vfx_library()[122]
  assert_eq(effect.name, "Respawn beam")
  let palette = vfx_effect_palette(effect)
  let strand_index = 4 * CREATURE_RAMP_STOPS + 2
  let strand_color = palette[4][2]
  let backdrop = vfx_contract_respawn_backdrop(palette)
  let coverage = 0.55 - 0.25
  // Independent reviewed target-space expectations from the allocator audit.
  let expected_1100 = FixedArray::from_array([82, 74, 84, 73, 81, 85])
  let expected_1200 = FixedArray::from_array([82, 74, 84, 73, 80, 81])
  let frame = render_vfx_at(effect, 1100.0, 17, 1).unwrap()
  assert_eq(frame.field.width, VFX_WIDTH)
  assert_eq(frame.field.height, VFX_HEIGHT)
  for x in expected_1100 {
    assert_true(vfx_contract_respawn_single_composite(frame.field, backdrop, x, strand_index, strand_color, coverage))
  }
  let later = render_vfx_at(effect, 1200.0, 17, 1).unwrap()
  for x in expected_1200 {
    assert_true(vfx_contract_respawn_single_composite(later.field, backdrop, x, strand_index, strand_color, coverage))
  }
}

///|
test "vfx respawn width positive tail preserves legacy fallback hashes" {
  let effect = vfx_library()[122]
  // Canonical ticks 48/49/50 are past lift. Their pre-change hashes pin the
  // legacy source-lattice fallback without counting backdrop star pixels.
  let tail_ms = FixedArray::from_array([1600.0, 1633.3333333333333, 1666.6666666666667])
  let expected : Array[Array[Int32]] = [
    [1011252798, -932700935, -983809391, -1216812983, 758372109],
    [-114404196, -1814355726, 183536358, 1330755249, 758372109],
    [491845887, 1638251327, 1614764820, 755622661, 758372109],
  ]
  for i in 0..<tail_ms.length() {
    let frame = render_vfx_at(effect, tail_ms[i], 17, 1).unwrap()
    assert_eq(frame.field.width, VFX_WIDTH)
    assert_eq(frame.field.height, VFX_HEIGHT)
    assert_true(vfx_contract_hashes_equal(vfx_contract_frame_hash(frame), expected[i]))
  }
}

///|
test "vfx same size A B A reuse is deterministic" {
  let effects = vfx_library()
  let a = effects[0]
  let b = effects[13]
  let time_a = vfx_events(a)[1].time_ms.to_double()
  let time_b = vfx_events(b)[1].time_ms.to_double()
  let first = render_vfx_at(a, time_a, 17, 1).unwrap()
  let first_hash = vfx_contract_frame_hash(first)
  let middle = render_vfx_at(b, time_b, 99, 1).unwrap()
  assert_eq(middle.field.width, first.field.width)
  assert_eq(middle.field.height, first.field.height)
  ignore(vfx_contract_frame_hash(middle))
  let again = render_vfx_at(a, time_a, 17, 1).unwrap()
  assert_true(vfx_contract_hashes_equal(vfx_contract_frame_hash(again), first_hash))
}

///|
test "vfx 1x 2x interleaving does not contaminate either field size" {
  let effects = vfx_library()
  let a = effects[0]
  let b = effects[13]
  let time = vfx_events(a)[1].time_ms.to_double()
  let low = render_vfx_at(a, time, 17, 1).unwrap()
  let low_hash = vfx_contract_frame_hash(low)
  let high = render_vfx_at(a, time, 17, 2).unwrap()
  assert_eq(high.field.width, 320)
  let high_hash = vfx_contract_frame_hash(high)
  ignore(render_vfx_at(b, time, 99, 2).unwrap())
  assert_true(vfx_contract_hashes_equal(vfx_contract_frame_hash(render_vfx_at(a, time, 17, 1).unwrap()), low_hash))
  ignore(render_vfx_at(b, time, 99, 1).unwrap())
  assert_true(vfx_contract_hashes_equal(vfx_contract_frame_hash(render_vfx_at(a, time, 17, 2).unwrap()), high_hash))
}

///|
test "vfx gallery clarity selected ids and time switches replay exactly" {
  let ids_a = FixedArray::from_array([0, 13, 26])
  let ids_b = FixedArray::from_array([39, 52, 65])
  let first = vfx_contract_gallery_hash(0, ids_a, 13, 1000.0, 17)
  let changed = vfx_contract_gallery_hash(1, ids_b, 52, 1200.0, 99)
  assert_true(changed != first)
  assert_eq(vfx_contract_gallery_hash(0, ids_a, 13, 1000.0, 17), first)
  assert_true(vfx_contract_gallery_hash(0, ids_a, 26, 1000.0, 17) != first)
  assert_true(vfx_contract_gallery_hash(0, ids_b, 13, 1000.0, 17) != first)
  assert_eq(vfx_contract_gallery_hash(0, ids_a, 13, 1010.0, 17), first)
  ignore(pf_vfx_set_clarity(0))
}

///|
test "vfx lab card key retains exact time within one canonical tick" {
  let effect = vfx_library()[122]
  let raw_a = render_vfx_at(effect, 1000.0, 17, 1).unwrap()
  let raw_hash = vfx_contract_frame_hash(raw_a)
  let raw_b = render_vfx_at(effect, 1010.0, 17, 1).unwrap()
  assert_true(vfx_contract_hashes_equal(vfx_contract_frame_hash(raw_b), raw_hash))
  let card_a = vfx_contract_lab_hash(effect, 1000.0, 17)
  let card_b = vfx_contract_lab_hash(effect, 1010.0, 17)
  assert_true(card_a != card_b)
  assert_eq(vfx_contract_lab_hash(effect, 1000.0, 17), card_a)
}

///|
test "vfx failed renders preserve generation and field display stays live" {
  let before = pf_vfx_generation()
  assert_eq(pf_vfx_frame_at(-1, 0.0, 17, 1), 0)
  assert_eq(pf_vfx_frame_at(0, 0.0, 17, 3), 0)
  assert_eq(pf_vfx_generation(), before)
  let effects = vfx_library()
  let first = render_vfx_at(effects[0], 400.0, 17, 1).unwrap()
  vfx_store_frame(first)
  assert_eq(pf_vfx_generation(), before + 1)
  let view = pf_vfx_field_display()
  assert_eq(view.length(), first.field.display.length())
  assert_eq(creature_test_hash(view), creature_test_hash(first.field.display))
  let next = render_vfx_at(effects[13], 700.0, 99, 1).unwrap()
  vfx_store_frame(next)
  assert_eq(pf_vfx_generation(), before + 2)
  assert_eq(creature_test_hash(view), creature_test_hash(next.field.display))
  assert_eq(pf_vfx_frame_at(244, 0.0, 17, 1), 0)
  assert_eq(pf_vfx_generation(), before + 2)
}
