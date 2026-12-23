///| Independent target-space oracle for effect 122. The six literals are copied
///| from Sprite Fusion respawn-beam.js:45 (offset, speed, width); this test does
///| not derive its mask from the production strand table or source lattice.
let vfx_respawn_test_strands : FixedArray[(Double, Double, Double)] = FixedArray::from_array([
  (0.29572254158556466, 1.4452740277629346, 0.40784137207083404),
  (-0.5948105376213789, 3.8064410225488245, 0.22391482768580317),
  (0.3384123496711253, 3.8554269378073514, 0.38651941902935505),
  (-0.685906270518899, 1.188346557551995, 0.6998289059847593),
  (0.10283474065363407, 1.907305303728208, 0.18581160926260054),
  (0.44465483315289034, 2.78227299451828, 0.955379466759041),
])

///|
let vfx_respawn_test_bayer4 : FixedArray[Int32] = FixedArray::from_array([0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5])

///|
fn vfx_respawn_test_smooth(value : Double) -> Double {
  let t = if value < 0.0 { 0.0 } else if value > 1.0 { 1.0 } else { value }
  t * t * (3.0 - 2.0 * t)
}

///|
fn vfx_respawn_test_width(time : Double) -> Double {
  if time < 0.25 {
    0.0
  } else if time < 0.32 {
    9.0
  } else if time < 1.47 {
    15.0 * (1.0 + 0.4 * @math.exp(-(time - 0.32) * 10.0)) * (0.92 + 0.08 * @math.sin(time * 40.0))
  } else {
    let t = if time < 1.77 { (time - 1.47) / 0.3 } else { 1.0 }
    15.0 * (1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t))
  }
}

///|
fn vfx_respawn_test_writing(time : Double) -> Double {
  vfx_respawn_test_smooth((time - 0.35) / 0.15) * (1.0 - vfx_respawn_test_smooth((time - 1.35) / 0.12))
}

///|
fn vfx_respawn_test_target_y(source_y : Int32) -> Int32 {
  (60.0 + (61.0 + source_y.to_double()) * 0.64 - 0.5).floor().to_int()
}

///|
fn vfx_respawn_test_bayer(x : Int32, y : Int32) -> Double {
  let xx = ((x % 4) + 4) % 4
  let yy = ((y % 4) + 4) % 4
  (vfx_respawn_test_bayer4[yy * 4 + xx].to_double() + 0.5) / 16.0
}

///|
fn vfx_respawn_test_has_ink(column : Int32, y0 : Int32, y1 : Int32, coverage : Double) -> Bool {
  let mut y = y0
  while y <= y1 {
    if coverage >= 1.0 || coverage > vfx_respawn_test_bayer(column, y) { return true }
    y += 1
  }
  false
}

///|
fn vfx_respawn_test_available(
  column : Int32,
  width : Double,
  used : FixedArray[Bool],
  y0 : Int32,
  y1 : Int32,
  coverage : Double,
) -> Bool {
  if column < 0 || column >= 160 || used[column] { return false }
  let source_x = (column.to_double() + 0.5 - 80.0) / 0.64
  if (source_x / width).abs() > 0.86 { return false }
  vfx_respawn_test_has_ink(column, y0, y1, coverage)
}

///|
fn vfx_respawn_test_preferred(time : Double, width : Double, strand : Int32) -> Int32 {
  let (offset, speed, _width) = vfx_respawn_test_strands[strand]
  let center = offset + 0.06 * @math.sin(time * speed + offset * 7.0)
  (80.0 + center * width * 0.64).floor().to_int()
}

///|
fn vfx_respawn_test_columns(tick : Int32) -> FixedArray[Int32]? {
  let time = tick.to_double() / 30.0
  if time < 0.48 || time >= 1.47 { return None }
  let width = vfx_respawn_test_width(time)
  if width <= 0.2 { return None }
  let coverage = 0.55 - 0.25 * vfx_respawn_test_writing(time)
  let y0 = vfx_respawn_test_target_y(-136)
  let y1 = vfx_respawn_test_target_y(-1)
  let used = FixedArray::make(160, false)
  let columns = FixedArray::make(6, -1)
  for i in 0..<6 {
    let preferred = vfx_respawn_test_preferred(time, width, i)
    let mut chosen = -1
    let mut radius = 0
    while chosen < 0 && radius < 160 {
      if radius == 0 {
        if vfx_respawn_test_available(preferred, width, used, y0, y1, coverage) { chosen = preferred }
      } else {
        let left = preferred - radius
        if vfx_respawn_test_available(left, width, used, y0, y1, coverage) {
          chosen = left
        } else {
          let right = preferred + radius
          if vfx_respawn_test_available(right, width, used, y0, y1, coverage) { chosen = right }
        }
      }
      radius += 1
    }
    if chosen < 0 { return None }
    columns[i] = chosen
    used[chosen] = true
  }
  Some(columns)
}

///|
fn vfx_respawn_test_frame_hash(frame : VfxFrame) -> Array[Int32] {
  [
    creature_test_hash_i8(frame.field.index),
    creature_test_hash(frame.field.rgba),
    creature_test_hash_i8(frame.field.light),
    creature_test_hash(frame.field.display),
    creature_test_hash_i8(frame.field.coverage),
  ]
}

///|
fn vfx_respawn_test_hashes_equal(left : Array[Int32], right : Array[Int32]) -> Bool {
  if left.length() != right.length() { return false }
  for i in 0..<left.length() {
    if left[i] != right[i] { return false }
  }
  true
}

///|
/// Pre-change 2x source-lattice hashes captured from pkg/pixel_foundry.wasm
/// SHA-256 75fa48791638a3779d4d9a02f1b9aadd5227debf249f32326a7554c54c9a1d62.
fn vfx_respawn_test_2x_baseline(tick : Int32) -> Array[Int32] {
  match tick {
    15 => [1310263530, 1413537090, -1956734371, -443597178, 833733645]
    16 => [-75384553, 358850761, -286657858, -1549265186, 833733645]
    17 => [-442796026, -635528815, -765725875, 1125002841, 833733645]
    18 => [-174724046, -789446200, -1213478186, -234308936, 833733645]
    19 => [1913063943, 239507969, -714971455, 305976111, 833733645]
    20 => [-1163235329, -696684222, 561786905, 1884303469, 833733645]
    21 => [-1007503199, 1924407056, 208982637, -1238676127, 833733645]
    22 => [1937553426, -520058830, -1334949280, 1124885929, 833733645]
    23 => [-420021292, -638775129, 1304985317, -417554148, 833733645]
    24 => [272673904, -39383007, 1703627456, 1093901493, 833733645]
    25 => [-1106341985, 2004951188, 1727291552, 468312838, 833733645]
    26 => [1008132827, 897111839, 445333519, 24081844, 833733645]
    27 => [-604023177, -1375675971, 1215123032, 1536253689, 833733645]
    28 => [-239309137, -617512222, -1662138175, -77600040, 833733645]
    29 => [8732515, 881283289, -1656026219, -2051765052, 833733645]
    30 => [114563042, 1267920019, 160822053, 328001135, 833733645]
    31 => [1795315734, 1853807295, -358112370, -78129149, 833733645]
    32 => [-1515058937, 1920444678, 1877598810, 1099298409, 833733645]
    33 => [-697250125, -1013192483, 419970876, 633349923, 833733645]
    34 => [498521646, -1554671433, -1694620790, 1333930170, 833733645]
    35 => [1399212669, 1454450059, 581390822, -435016118, 833733645]
    36 => [1659540821, -1134876340, 1416087680, 974084998, 833733645]
    37 => [1175593352, -853685745, 2142933052, -1601853942, 833733645]
    38 => [2140285543, -1179793039, 527547769, 2135100821, 833733645]
    39 => [-225043108, -1092832256, 1758414874, 1683150041, 833733645]
    40 => [-491058509, 689433751, -365246955, 1058334798, 833733645]
    41 => [1715015626, 2057251547, -987323811, -36323734, 833733645]
    42 => [-774212965, 802859810, 1282148333, -49017941, 833733645]
    43 => [1562154457, 331418479, -1088725399, -254120627, 833733645]
    44 => [-1191154323, -50768871, -1088725399, 1861030612, 833733645]
    _ => abort("unexpected respawn 2x baseline tick")
  }
}

///|
fn vfx_respawn_test_assert_exact_strands(
  frame : VfxFrame,
  columns : FixedArray[Int32],
  palette : FixedArray[FixedArray[Int32]],
  backdrop_strand : FixedArray[Bool],
) -> Unit raise {
  let strand_index = 4 * CREATURE_RAMP_STOPS + 2
  let strand_color = palette[4][2]
  let expected_columns = FixedArray::make(frame.field.width, false)
  for i in 0..<6 { expected_columns[columns[i]] = true }
  let expected_strand_columns : Array[Int32] = []
  for column in 0..<frame.field.width {
    if expected_columns[column] { expected_strand_columns.push(column) }
  }
  assert_eq(expected_strand_columns.length(), 6)
  let dense_strand_columns : Array[Int32] = []
  let y0 = vfx_respawn_test_target_y(-136)
  let y1 = vfx_respawn_test_target_y(-1)
  for column in 0..<frame.field.width {
    let mut ink = 0
    let mut background_fill = 0
    for y in y0..=y1 {
      let offset = y * frame.field.width + column
      let index = frame.field.index[offset].to_int()
      // Ignore the deterministic backdrop stars, then compare the complete
      // dense-column set with the independent six-column oracle.
      if !backdrop_strand[offset] && index == strand_index && frame.field.rgba[offset] == strand_color { ink += 1 }
      if y < 71 && index / CREATURE_RAMP_STOPS == 3 { background_fill += 1 }
    }
    // Dense target strands have many accepted pixels across the full beam.
    // Non-oracle columns must contain no strand ink at all, so even a sparse
    // legacy filament cannot hide behind the density threshold.
    let dense = ink >= 8
    if expected_columns[column] {
      assert_true(dense)
      assert_eq(background_fill, 0)
    } else {
      assert_eq(ink, 0)
    }
    if dense { dense_strand_columns.push(column) }
  }
  assert_eq(dense_strand_columns.length(), 6)
  assert_eq(dense_strand_columns.length(), expected_strand_columns.length())
  for i in 0..<expected_strand_columns.length() {
    assert_eq(dense_strand_columns[i], expected_strand_columns[i])
  }
}

///|
test "vfx respawn beam target oracle covers consecutive ticks order and maximum shift" {
  let mut max_shift = 0
  let mut collision_ticks = 0
  for tick in 15..<45 {
    let time = tick.to_double() / 30.0
    let width = vfx_respawn_test_width(time)
    let writing = vfx_respawn_test_writing(time)
    let expected = vfx_respawn_test_columns(tick).unwrap()
    let actual = vfx_respawn_target_plan(time, width, writing, 11, 97).unwrap()
    let mut unique = true
    let mut preferred_unique = true
    for i in 0..<6 {
      assert_eq(actual.columns[i], expected[i])
      for j in 0..<i {
        if actual.columns[i] == actual.columns[j] { unique = false }
        if vfx_respawn_test_preferred(time, width, i) == vfx_respawn_test_preferred(time, width, j) { preferred_unique = false }
      }
      let shift = (actual.columns[i] - vfx_respawn_test_preferred(time, width, i)).abs()
      if shift > max_shift { max_shift = shift }
    }
    assert_true(unique)
    if !preferred_unique { collision_ticks += 1 }
    if tick == 33 {
      assert_eq(actual.columns[0], 82)
      assert_eq(actual.columns[1], 74)
      assert_eq(actual.columns[2], 84)
      assert_eq(actual.columns[3], 73)
      assert_eq(actual.columns[4], 81)
      assert_eq(actual.columns[5], 85)
    }
  }
  assert_eq(max_shift, 2)
  assert_true(collision_ticks > 0)
  for tick in [14, 45, 46, 47, 48, 49, 50, 51, 52, 54] {
    assert_true(vfx_respawn_test_columns(tick) is None)
    assert_true(vfx_respawn_target_plan(tick.to_double() / 30.0, vfx_respawn_test_width(tick.to_double() / 30.0), vfx_respawn_test_writing(tick.to_double() / 30.0), 11, 97) is None)
  }
  assert_true(vfx_respawn_target_plan(1.0, 1.0, 1.0, 11, 97) is None)
}

///|
test "vfx respawn beam 1x target ink survives 2x interleaving with fixed 2x hashes" {
  let effect = vfx_library()[122]
  assert_eq(effect.name, "Respawn beam")
  let palette = vfx_effect_palette(effect)
  let backdrop = render_vfx_at(effect, 0.0, 17, 1).unwrap()
  let strand_index = 4 * CREATURE_RAMP_STOPS + 2
  let strand_color = palette[4][2]
  let backdrop_strand = FixedArray::make(backdrop.field.width * backdrop.field.height, false)
  for y in 0..<backdrop.field.height {
    for x in 0..<backdrop.field.width {
      let offset = y * backdrop.field.width + x
      backdrop_strand[offset] = backdrop.field.index[offset].to_int() == strand_index && backdrop.field.rgba[offset] == strand_color
    }
  }
  for tick in 15..<45 {
    let time_ms = tick.to_double() * 1000.0 / 30.0
    let columns = vfx_respawn_test_columns(tick).unwrap()
    let high_before = render_vfx_at(effect, time_ms, 17, 2).unwrap()
    assert_true(vfx_respawn_test_hashes_equal(vfx_respawn_test_frame_hash(high_before), vfx_respawn_test_2x_baseline(tick)))
    let low = render_vfx_at(effect, time_ms, 17, 1).unwrap()
    vfx_respawn_test_assert_exact_strands(low, columns, palette, backdrop_strand)
    let low_hash = vfx_respawn_test_frame_hash(low)
    let high_after = render_vfx_at(effect, time_ms, 17, 2).unwrap()
    assert_true(vfx_respawn_test_hashes_equal(vfx_respawn_test_frame_hash(high_after), vfx_respawn_test_2x_baseline(tick)))
    let low_again = render_vfx_at(effect, time_ms, 17, 1).unwrap()
    assert_true(vfx_respawn_test_hashes_equal(vfx_respawn_test_frame_hash(low_again), low_hash))
  }
  for tick in [45, 48, 50, 54] {
    let time_ms = tick.to_double() * 1000.0 / 30.0
    let low = render_vfx_at(effect, time_ms, 17, 1).unwrap()
    let low_hash = vfx_respawn_test_frame_hash(low)
    ignore(render_vfx_at(effect, time_ms, 17, 2).unwrap())
    let low_again = render_vfx_at(effect, time_ms, 17, 1).unwrap()
    assert_true(vfx_respawn_test_hashes_equal(vfx_respawn_test_frame_hash(low_again), low_hash))
  }
}
