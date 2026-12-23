///|
/// Per-recipe ramps sampled from the reference project's authored palettes.
/// Weather recipes paint a single main ramp; pickups distribute ramp steps
/// across the six indexed materials.
fn vfx_recipe_five(colors : FixedArray[Int32]) -> FixedArray[Int32] {
  let n = colors.length()
  let out = FixedArray::make(5, 0)
  for i in 0..<5 {
    out[i] = colors[((i * (n - 1) + 2) / 4).min(n - 1)]
  }
  out
}

///|
fn vfx_recipe_ramps(colors : FixedArray[Int32], main_ramp : Bool) -> FixedArray[FixedArray[Int32]] {
  let n = colors.length()
  let bases = FixedArray::make(6, 0)
  for i in 0..<6 {
    bases[i] = colors[((i * (n - 1) + 2) / 5).min(n - 1)]
  }
  let ramps = vfx_material_ramps(bases)
  if main_ramp {
    ramps[0] = vfx_recipe_five(colors)
  }
  ramps
}

///|
fn vfx_recipe_hex(hexes : FixedArray[String], main_ramp : Bool) -> FixedArray[FixedArray[Int32]] {
  let colors = FixedArray::make(hexes.length(), 0)
  for i in 0..<hexes.length() { colors[i] = dsl_parse_hex_string(hexes[i]) }
  vfx_recipe_ramps(colors, main_ramp)
}

///|
fn vfx_recipe_hex_accent(hexes : FixedArray[String], accent4 : String, accent5 : String) -> FixedArray[FixedArray[Int32]] {
  let ramps = vfx_recipe_hex(hexes, false)
  ramps[4] = vfx_material_ramp(dsl_parse_hex_string(accent4))
  ramps[5] = vfx_material_ramp(dsl_parse_hex_string(accent5))
  ramps
}

///|
fn vfx_solid_ramp(color : Int32) -> FixedArray[Int32] {
  FixedArray::from_array([color, color, color, color, color])
}

///|
let g_vfx_pickup_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
let g_vfx_weather_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
let g_vfx_confetti_palette : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn vfx_gold_colors() -> FixedArray[Int32] {
  FixedArray::from_array([
    rgb(30, 18, 6), rgb(74, 44, 8), rgb(134, 82, 12), rgb(196, 132, 18),
    rgb(240, 180, 36), rgb(255, 224, 102), rgb(255, 246, 196), rgb(255, 255, 255),
  ])
}

///|
fn build_vfx_pickup_palettes() -> Unit {
  let gold = vfx_gold_colors()
  let neon = FixedArray::from_array([
    rgb(26, 5, 22), rgb(61, 10, 51), rgb(112, 21, 96), rgb(176, 34, 143),
    rgb(245, 60, 209), rgb(255, 134, 230), rgb(255, 210, 246), rgb(255, 255, 255),
  ])
  let crystal = FixedArray::from_array([
    rgb(26, 10, 4), rgb(62, 22, 6), rgb(112, 42, 8), rgb(168, 72, 12),
    rgb(224, 120, 24), rgb(255, 168, 56), rgb(255, 216, 144), rgb(255, 255, 255),
  ])
  let gem = FixedArray::from_array([
    rgb(22, 4, 14), rgb(62, 10, 30), rgb(118, 14, 46), rgb(184, 22, 60),
    rgb(236, 50, 80), rgb(255, 116, 130), rgb(255, 196, 200), rgb(255, 255, 255),
  ])
  let heart = FixedArray::from_array([
    rgb(26, 4, 8), rgb(74, 10, 20), rgb(138, 18, 34), rgb(208, 36, 54),
    rgb(255, 74, 86), rgb(255, 138, 142), rgb(255, 208, 204), rgb(255, 255, 255),
  ])
  let key = FixedArray::from_array([
    rgb(14, 16, 24), rgb(34, 40, 56), rgb(60, 70, 96), rgb(94, 109, 142),
    rgb(140, 156, 188), rgb(188, 202, 226), rgb(230, 238, 255), rgb(255, 255, 255),
  ])
  let loot = FixedArray::from_array([
    rgb(20, 10, 36), rgb(44, 18, 80), rgb(75, 29, 134), rgb(115, 48, 192),
    rgb(160, 80, 240), rgb(200, 144, 255), rgb(236, 212, 255), rgb(255, 255, 255),
  ])
  let star = FixedArray::from_array([
    rgb(42, 22, 4), rgb(94, 50, 8), rgb(160, 92, 12), rgb(224, 148, 20),
    rgb(255, 198, 38), rgb(255, 232, 102), rgb(255, 248, 196), rgb(255, 255, 255),
  ])
  let xp = FixedArray::from_array([
    rgb(12, 24, 6), rgb(30, 58, 10), rgb(54, 98, 14), rgb(92, 150, 20),
    rgb(140, 208, 36), rgb(196, 240, 96), rgb(239, 252, 192), rgb(255, 255, 255),
  ])
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(gold, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(gold, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(neon, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(crystal, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(gem, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(heart, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(key, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(loot, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(neon, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(star, false))
  g_vfx_pickup_palettes.push(vfx_recipe_ramps(xp, false))
}

///|
fn build_vfx_weather_palettes() -> Unit {
  let palettes : Array[FixedArray[Int32]] = [
    FixedArray::from_array([rgb(8, 26, 30), rgb(13, 58, 54), rgb(19, 102, 78), rgb(31, 160, 106), rgb(63, 216, 142), rgb(154, 247, 191), rgb(230, 255, 240)]),
    FixedArray::from_array([rgb(13, 17, 31), rgb(24, 32, 53), rgb(39, 50, 77), rgb(62, 77, 110), rgb(100, 119, 156), rgb(156, 176, 208), rgb(216, 228, 246), rgb(255, 255, 255)]),
    FixedArray::from_array([rgb(74, 24, 50), rgb(142, 52, 96), rgb(210, 106, 148), rgb(242, 162, 192), rgb(255, 210, 226), rgb(255, 244, 248)]),
    FixedArray::from_array([rgb(12, 12, 24), rgb(22, 23, 42), rgb(35, 37, 64), rgb(54, 58, 90), rgb(84, 90, 128), rgb(128, 136, 174), rgb(188, 196, 226), rgb(242, 244, 255)]),
    FixedArray::from_array([rgb(74, 29, 12), rgb(138, 58, 20), rgb(200, 98, 30), rgb(240, 152, 46), rgb(255, 207, 114), rgb(255, 240, 196)]),
    FixedArray::from_array([rgb(42, 58, 16), rgb(90, 122, 26), rgb(154, 208, 42), rgb(214, 255, 90), rgb(244, 255, 184), rgb(255, 255, 255)]),
    FixedArray::from_array([rgb(20, 18, 30), rgb(36, 33, 58), rgb(54, 50, 80), rgb(79, 74, 108), rgb(109, 104, 139), rgb(145, 140, 171), rgb(189, 184, 212), rgb(236, 232, 246)]),
    FixedArray::from_array([rgb(26, 18, 8), rgb(58, 40, 16), rgb(122, 90, 36), rgb(200, 154, 68), rgb(242, 210, 122), rgb(255, 242, 196), rgb(255, 255, 255)]),
    FixedArray::from_array([rgb(14, 19, 34), rgb(26, 36, 64), rgb(40, 58, 94), rgb(58, 84, 130), rgb(86, 116, 168), rgb(132, 166, 214), rgb(192, 220, 248), rgb(242, 248, 255)]),
    FixedArray::from_array([rgb(58, 30, 90), rgb(122, 58, 138), rgb(224, 96, 122), rgb(255, 168, 106), rgb(255, 230, 168), rgb(255, 255, 255)]),
    FixedArray::from_array([rgb(12, 16, 32), rgb(22, 29, 54), rgb(36, 48, 79), rgb(58, 74, 114), rgb(95, 116, 163), rgb(147, 171, 214), rgb(207, 224, 250), rgb(255, 255, 255)]),
    FixedArray::from_array([rgb(9, 8, 15), rgb(18, 17, 32), rgb(27, 26, 48), rgb(38, 37, 65), rgb(54, 58, 92), rgb(79, 93, 140), rgb(119, 144, 198), rgb(194, 214, 255)]),
  ]
  for colors in palettes {
    g_vfx_weather_palettes.push(vfx_recipe_ramps(colors, true))
  }
}

///|
fn build_vfx_confetti_palette() -> Unit {
  let colors = FixedArray::from_array([
    rgb(120, 32, 54), rgb(255, 74, 90), rgb(255, 154, 42), rgb(90, 216, 74),
    rgb(60, 200, 240), rgb(245, 60, 209), rgb(255, 232, 150), rgb(255, 255, 255),
  ])
  g_vfx_confetti_palette.push(vfx_recipe_ramps(colors, false))
}

///|
fn vfx_pickup_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_pickup_palettes.length() == 0 {
    build_vfx_pickup_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_pickup_palettes.length() }
  g_vfx_pickup_palettes[v]
}

///|
fn vfx_weather_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_weather_palettes.length() == 0 {
    build_vfx_weather_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_weather_palettes.length() }
  g_vfx_weather_palettes[v]
}

///|
fn vfx_confetti_recipe_palette() -> FixedArray[FixedArray[Int32]] {
  if g_vfx_confetti_palette.length() == 0 {
    build_vfx_confetti_palette()
  }
  g_vfx_confetti_palette[0]
}
