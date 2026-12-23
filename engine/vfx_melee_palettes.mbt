///|
/// Authored melee slash ramps: claw/heavy-cleave fire, dagger violet,
/// double-slash rose, hammer blue-steel, scythe void/teal, spear teal,
/// spin/spin slash sky blue, thrust/uppercut gold-orange and whip leather.
let g_vfx_melee_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_melee_palettes() -> Unit {
  let fire = FixedArray::from_array(["#2a0808", "#5c0f12", "#a51d1d", "#e2401f", "#ff8a2a", "#ffd166", "#fff3c4", "#ffffff"])
  let lists : Array[FixedArray[String]] = [
    fire,
    FixedArray::from_array(["#1b1630", "#3a2f63", "#6150a3", "#9480d8", "#c7b8f5", "#efe9ff", "#ffffff"]),
    FixedArray::from_array(["#2a0a22", "#5e1238", "#a01f4e", "#e0386a", "#ff86a6", "#ffd2dd", "#ffffff"]),
    FixedArray::from_array(["#141834", "#242c5c", "#38479a", "#5a72d0", "#8fa8f0", "#c4d4ff", "#eef3ff", "#ffffff"]),
    fire,
    FixedArray::from_array(["#07040c", "#140a22", "#24113a", "#3b1d58", "#5a3a82", "#7fd6c0", "#d8fff2", "#ffffff"]),
    FixedArray::from_array(["#0f2a2a", "#18504a", "#22806e", "#3fb894", "#8fe6c0", "#dcfff0", "#ffffff"]),
    FixedArray::from_array(["#16224a", "#1f4a86", "#2a7fc0", "#48b8ec", "#9fe2ff", "#e2f7ff", "#ffffff"]),
    FixedArray::from_array(["#212f6b", "#2c58aa", "#3a8bd8", "#62c8f4", "#b8c9e8", "#e8f1ff", "#ffffff"]),
    FixedArray::from_array(["#2a1608", "#6b3c10", "#b8701a", "#f0b42e", "#ffe27a", "#fff6cf", "#ffffff"]),
    FixedArray::from_array(["#3a1408", "#7a2a10", "#c4501a", "#f08a2a", "#ffc94a", "#fff2a8", "#ffffff"]),
    FixedArray::from_array(["#2a1a10", "#5c3a1e", "#9c6a34", "#d8a45a", "#ffd890", "#fff4d6", "#ffffff"]),
  ]
  for colors in lists { g_vfx_melee_palettes.push(vfx_recipe_hex(colors, false)) }
}

///|
fn vfx_melee_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_melee_palettes.length() == 0 {
    build_vfx_melee_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_melee_palettes.length() }
  g_vfx_melee_palettes[v]
}
