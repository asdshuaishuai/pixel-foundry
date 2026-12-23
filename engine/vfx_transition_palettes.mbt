///|
/// Authored transition palettes: flat index->colour banks (material 0..1),
/// ink at material1 stop4, plus a bright glow fill for lights and backdrop.
let g_vfx_transition_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn vfx_transition_bank(colors : FixedArray[Int32], ink : Int32) -> FixedArray[FixedArray[Int32]] {
  let n = colors.length()
  let fallback = if n == 0 { ink } else { colors[n - 1] }
  let banks = FixedArray::make(6, FixedArray::make(5, fallback))
  for b in 0..<6 { banks[b] = FixedArray::make(5, fallback) }
  for i in 0..<10 {
    let c = if i < n { colors[i] } else { fallback }
    banks[i / 5][i % 5] = c
  }
  banks[1][4] = ink
  let glow = if n > 6 { colors[6] } else { fallback }
  for b in 2..<6 {
    for s in 0..<5 { banks[b][s] = glow }
  }
  banks
}

///|
fn build_vfx_transition_palettes() -> Unit {
  let ink = dsl_parse_hex_string("#0b0a10")
  let lists : Array[FixedArray[String]] = [
    // Blinds: index 0 is the screen ink used for shadowed slat faces.
    FixedArray::from_array(["#0b0a10", "#33241a", "#5a4030", "#8a6848", "#c09a6a", "#e8cc98", "#fff0cc", "#ffffff"]),
    FixedArray::from_array(["#4a1712", "#8a1f17", "#c9281f", "#f2561d", "#ff8a2a", "#ffc23d", "#ffe26b", "#fff3a6", "#ffffff"]),
    FixedArray::from_array(["#060a14", "#0e1a33", "#1a3360", "#2a5a9a", "#4a8fd0", "#8cc4f0", "#d4ecff", "#ffffff"]),
    FixedArray::from_array(["#140a26", "#2b1252", "#481c88", "#6b2cc0", "#9a48ec", "#c684ff", "#ecc8ff", "#ffffff"]),
    // Glitch split magenta replaces the otherwise unused cyber index 2.
    FixedArray::from_array(["#041418", "#08303a", "#ff2d6f", "#108088", "#18b4b0", "#4ce8d8", "#b4fff0", "#ffffff"]),
    FixedArray::from_array(["#1c140c", "#3b2a18", "#6e5233", "#a8875a", "#d9bd8a", "#f3e2bd", "#fff7e8", "#ffffff"]),
    FixedArray::from_array(["#1a0516", "#3d0a33", "#701560", "#b0228f", "#f53cd1", "#ff86e6", "#ffd2f6", "#ffffff"]),
    FixedArray::from_array(["#0c1430", "#162c5c", "#1f4f94", "#2f7fcc", "#58b4ec", "#9bdcff", "#d8f4ff", "#ffffff"]),
    FixedArray::from_array(["#151a3d", "#212f6b", "#2c58aa", "#3a8bd8", "#62c8f4", "#b8c9e8", "#e8f1ff", "#ffffff"]),
    FixedArray::from_array(["#1e1206", "#4a2c08", "#86520c", "#c48412", "#f0b424", "#ffe066", "#fff6c4", "#ffffff"]),
  ]
  for hexes in lists {
    let colors = FixedArray::make(hexes.length(), 0)
    for i in 0..<hexes.length() { colors[i] = dsl_parse_hex_string(hexes[i]) }
    g_vfx_transition_palettes.push(vfx_transition_bank(colors, ink))
  }
}

///|
fn vfx_transition_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_transition_palettes.length() == 0 {
    build_vfx_transition_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_transition_palettes.length() }
  g_vfx_transition_palettes[v]
}
