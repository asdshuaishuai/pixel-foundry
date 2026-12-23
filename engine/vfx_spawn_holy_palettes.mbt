///|
/// Authored spawn palettes: gold coin drop, blue disintegrate, fire burn,
/// stone egg, poof slate, teal respawn, blue shatter/soul, violet portal and
/// crimson-orange summon rise.
let g_vfx_spawn_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_spawn_palettes() -> Unit {
  let lists : Array[FixedArray[String]] = [
    FixedArray::from_array(["#2a1606", "#5c3208", "#9a5a0c", "#d48c14", "#f5b82a", "#ffe066", "#fff6c4", "#ffffff"]),
    FixedArray::from_array(["#120a26", "#2a1658", "#3d2f9c", "#3f68d4", "#3fa8ec", "#86e0ff", "#d6f8ff", "#ffffff"]),
    FixedArray::from_array(["#2a0e08", "#5a1a0c", "#a8320f", "#e8601a", "#ff9a2e", "#ffd25a", "#fff3c0", "#ffffff"]),
    FixedArray::from_array(["#1e1826", "#4a3e52", "#857684", "#c4b4ac", "#ece0d2", "#fffaf0"]),
    FixedArray::from_array(["#2a2440", "#5e5878", "#9a94b4", "#cdc8e0", "#f2f0fa", "#ffffff"]),
    FixedArray::from_array(["#061e1b", "#0c3e36", "#136a5a", "#1f9c80", "#45d1a8", "#a8f5d8", "#ffffff"]),
    FixedArray::from_array(["#0e1636", "#1a2f66", "#2557a3", "#3488d6", "#5fc0f0", "#a2e6ff", "#dcf8ff", "#ffffff"]),
    FixedArray::from_array(["#101a33", "#1f3563", "#35609e", "#5c96d4", "#94c8f0", "#d2f0ff", "#ffffff"]),
    FixedArray::from_array(["#12081f", "#2a0f4d", "#481b8c", "#7330d0", "#a35cff", "#cf9bff", "#f1dcff", "#ffffff"]),
    FixedArray::from_array(["#1a0608", "#3d0c0c", "#7a1a10", "#c0381a", "#f06a1e", "#ffae3a", "#ffe08a", "#ffffff"]),
  ]
  for colors in lists { g_vfx_spawn_palettes.push(vfx_recipe_hex(colors, false)) }
}

///|
fn vfx_spawn_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_spawn_palettes.length() == 0 {
    build_vfx_spawn_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_spawn_palettes.length() }
  g_vfx_spawn_palettes[v]
}

///|
/// Authored holy ramps: warm GOLD for most miracles, violet-white feathers,
/// ember-orange heal and emerald healing ring.
let g_vfx_holy_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_holy_palettes() -> Unit {
  let gold = FixedArray::from_array(["#3b1d2a", "#7a3a2c", "#c4652e", "#f0a040", "#ffd25e", "#fff0a0", "#fffbe0", "#ffffff"])
  let feather = FixedArray::from_array(["#4a4560", "#7a7494", "#aaa5c2", "#d6d3e6", "#f4f3fa", "#ffffff"])
  let heal = FixedArray::from_array(["#3d2027", "#7d3f35", "#c97a4a", "#f2b46a", "#ffd994", "#fff0cf", "#fffaf2", "#ffffff"])
  let green = FixedArray::from_array(["#0e2a24", "#14472f", "#1d6e3a", "#2f9a45", "#5cc654", "#a0e46c", "#dcffb4", "#ffffff"])
  g_vfx_holy_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_holy_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_holy_palettes.push(vfx_recipe_hex_accent(feather, "#fff0c0", "#ffffff"))
  g_vfx_holy_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_holy_palettes.push(vfx_recipe_hex(heal, false))
  g_vfx_holy_palettes.push(vfx_recipe_hex(green, false))
  g_vfx_holy_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_holy_palettes.push(vfx_recipe_hex(gold, false))
}

///|
fn vfx_holy_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_holy_palettes.length() == 0 {
    build_vfx_holy_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_holy_palettes.length() }
  g_vfx_holy_palettes[v]
}
