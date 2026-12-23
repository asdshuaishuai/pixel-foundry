///|
/// The effect registry is small, named and event-ordered.
test "creature effect registry has ordered named events" {
  let effects = creature_effect_library()
  assert_eq(effects.length(), 6)
  for i in 0..<effects.length() {
    assert_eq(effects[i].kind, i)
  }
  for effect in effects {
    assert_true(effect.duration_ms > 0)
    assert_eq(effect.fps, CREATURE_EFFECT_FPS)
    let mut previous = -1
    for event in effect.events {
      assert_true(event.time_ms >= previous)
      assert_true(event.time_ms <= effect.duration_ms)
      previous = event.time_ms
    }
  }
}

///|
/// Every recipe draws at its midpoint and is empty at its declared end.
test "creature effects draw and respect their duration" {
  for effect in creature_effect_library() {
    let middle = render_creature_effect(effect, effect.duration_ms.to_double() * 0.5, 17).unwrap()
    assert_true(middle.field.fx_pixels > 0)
    assert_true(middle.field.light_sum > 0)
    assert_eq(middle.tick, effect.duration_ms * CREATURE_EFFECT_FPS / 2000)
    let end = render_creature_effect(effect, effect.duration_ms.to_double(), 17).unwrap()
    assert_eq(end.field.fx_pixels, 0)
    assert_eq(end.field.light_sum, 0)
  }
}

///|
/// Named event frames keep their intended visual meaning after 30 fps
/// quantisation: anticipation stays quiet, attacks land, leaders are visible.
test "creature effect events align with their recipes" {
  let effects = creature_effect_library()
  let spark_release = render_creature_effect(effects[0], 0.0, 17).unwrap()
  let release_light = spark_release.field.light_sum
  let spark_impact = render_creature_effect(effects[0], 34.0, 17).unwrap()
  assert_true(spark_impact.field.light_sum > release_light)
  let slash_release = render_creature_effect(effects[1], 0.0, 17).unwrap()
  assert_eq(slash_release.field.fx_pixels, 0)
  let slash_edge = render_creature_effect(effects[1], 67.0, 17).unwrap()
  assert_true(slash_edge.field.fx_pixels > 0)
  let frost_release = render_creature_effect(effects[3], 434.0, 17).unwrap()
  assert_true(frost_release.field.light_sum > 0)
  let frost_hold = render_creature_effect(effects[3], 1967.0, 17).unwrap()
  assert_true(frost_hold.field.fx_pixels > 0)
  let leader = render_creature_effect(effects[4], 1800.0, 17).unwrap()
  assert_true(leader.field.fx_pixels > 0)
  assert_true(leader.field.light_sum > 0)
}

///|
/// Pure effect frames replay exactly after unrelated renders and keep palette
/// indices tied to the reserved effect ramps.
test "creature effects are deterministic and palette exact" {
  let effects = creature_effect_library()
  let palette = creature_palette(creature_effect_palette())
  for i in 0..<effects.length() {
    let effect = effects[i]
    let time = effect.duration_ms.to_double() * 0.37
    let first = render_creature_effect(effect, time, 23).unwrap()
    let indices = creature_test_hash_i8(first.field.index)
    let rgba = creature_test_hash(first.field.rgba)
    let light = creature_test_hash_i8(first.field.light)
    ignore(render_creature_effect(effects[(i + 1) % effects.length()], 0.0, 99))
    let again = render_creature_effect(effect, time, 23).unwrap()
    assert_eq(creature_test_hash_i8(again.field.index), indices)
    assert_eq(creature_test_hash(again.field.rgba), rgba)
    assert_eq(creature_test_hash_i8(again.field.light), light)
    for offset in 0..<first.field.index.length() {
      let index = first.field.index[offset].to_int()
      let color = first.field.rgba[offset]
      if first.field.kind[offset].to_int() == CREATURE_EMPTY {
        assert_eq(index, 255)
        assert_eq(color, 0)
      } else {
        assert_true(index >= 0 && index < palette.length())
        assert_eq(color, palette[index])
      }
    }
  }
}
