///|
/// Authored status ramps: bleeding, burning, charmed, confused, cursed,
/// frozen, haste, petrified, poisoned, rage, sleep, slowed and stunned.
let g_vfx_status_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_status_palettes() -> Unit {
  let burning = FixedArray::from_array(["#4a1712", "#8a1f17", "#c9281f", "#f2561d", "#ff8a2a", "#ffc23d", "#ffe26b", "#fff3a6", "#ffffff"])
  let lists : Array[FixedArray[String]] = [
    FixedArray::from_array(["#350711", "#5e0c1b", "#931327", "#c71e33", "#f2384a", "#ff8a7a"]),
    burning,
    FixedArray::from_array(["#3a0a1e", "#7a1238", "#c4245a", "#f04e86", "#ff8ab0", "#ffc8da", "#ffffff"]),
    FixedArray::from_array(["#1e0f2e", "#4b2070", "#8a3ab0", "#c66ae0", "#f0a8ff", "#ffffff"]),
    FixedArray::from_array(["#0c0612", "#1f0f2e", "#3a1a55", "#5e2a85", "#8a3fc0", "#b86ef0", "#e0b0ff", "#ffffff"]),
    FixedArray::from_array(["#151a3d", "#212f6b", "#2c58aa", "#3a8bd8", "#62c8f4", "#a6ecff", "#dcfbff", "#ffffff"]),
    FixedArray::from_array(["#4c25ab", "#773ae4", "#5b6cff", "#5eb0ff", "#a3dcff", "#ccf6ff", "#ffffff"]),
    FixedArray::from_array(["#16141c", "#2a2733", "#433f4d", "#5f5a6a", "#7d7889", "#a29dab", "#cdc8d2", "#f0edf3"]),
    FixedArray::from_array(["#0e1d14", "#173320", "#23552e", "#318232", "#55b92f", "#8eea3f", "#cfff63", "#f6ffc2"]),
    FixedArray::from_array(["#1a0208", "#4a0612", "#8a0c1c", "#c81828", "#ff3040", "#ff7a7a", "#ffc8c8", "#ffffff"]),
    FixedArray::from_array(["#1a1636", "#3c3a7a", "#6f78c8", "#a9b8f0", "#dfe6ff", "#ffffff"]),
    FixedArray::from_array(["#081a24", "#0e3446", "#165a6e", "#2a8a9a", "#52bcc4", "#9ee6e0", "#e2fff8", "#ffffff"]),
    FixedArray::from_array(["#3a1e0c", "#8a4a12", "#d88a1c", "#f5c030", "#ffe36e", "#fff6c8", "#ffffff"]),
  ]
  for colors in lists { g_vfx_status_palettes.push(vfx_recipe_hex(colors, false)) }
}

///|
fn vfx_status_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_status_palettes.length() == 0 {
    build_vfx_status_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_status_palettes.length() }
  g_vfx_status_palettes[v]
}

///|
/// Most lightning effects share the blue-violet VOLT ramp; Plasma ball uses
/// its own magenta-violet arc palette.
let g_vfx_plasma_palette : Array[FixedArray[FixedArray[Int32]]] = []
let g_vfx_zap_hit_palette : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn vfx_zap_hit_recipe_palette() -> FixedArray[FixedArray[Int32]] {
  if g_vfx_zap_hit_palette.length() == 0 {
    // Zap's burn steps through the authored VOLT colours. Sample that ramp
    // directly for the main material so its late C1/C2 embers stay visible;
    // the generic lightning base collapses them into near-black shadows.
    let ramps = vfx_recipe_hex(FixedArray::from_array([
      "#120a33", "#2a1b78", "#4630c0", "#5a62f0", "#58a6ff", "#9ed8ff", "#e4f6ff", "#ffffff",
    ]), true)
    let base = vfx_palette(5)
    // Smoke and sparks keep the established family material roles.
    for i in 1..<base.length() { ramps[i] = base[i] }
    g_vfx_zap_hit_palette.push(ramps)
  }
  g_vfx_zap_hit_palette[0]
}

///|
fn vfx_lightning_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  let v = variant % 11
  if v == 5 {
    if g_vfx_plasma_palette.length() == 0 {
      g_vfx_plasma_palette.push(vfx_recipe_hex_accent(FixedArray::from_array([
        "#1a0828", "#3b0f5e", "#6a1d9c", "#a03ad6", "#d46cf2", "#f2a8ff", "#ffe2ff", "#ffffff",
      ]), "#6a1d9c", "#ffe2ff"))
    }
    g_vfx_plasma_palette[0]
  } else if v == 10 {
    vfx_zap_hit_recipe_palette()
  } else {
    vfx_palette(5)
  }
}
