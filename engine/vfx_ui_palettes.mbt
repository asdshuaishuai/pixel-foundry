///|
/// Authored UI ramps: gold for achievements and reward text, magenta for
/// combos, blue for countdowns, red for damage/health/heart, orange for
/// warnings, with Confetti keeping its multicolour palette.
let g_vfx_ui_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_ui_palettes() -> Unit {
  let gold = FixedArray::from_array([
    "#2a1405", "#5c3008", "#9a5a0e", "#d48e18", "#f5b92c", "#ffde5e", "#fff4bc", "#ffffff",
  ])
  let neon = FixedArray::from_array([
    "#1a0516", "#3d0a33", "#701560", "#b0228f", "#f53cd1", "#ff86e6", "#ffd2f6", "#ffffff",
  ])
  let countdown = FixedArray::from_array([
    "#0a1030", "#142a66", "#1f4fae", "#2f86e6", "#5cc4ff", "#a8e8ff", "#e6fbff", "#ffffff",
  ])
  let crit = FixedArray::from_array([
    "#2a0710", "#5e0f16", "#a3191c", "#e0401c", "#ff7b22", "#ffb93b", "#ffe68a", "#ffffff",
  ])
  let damage = FixedArray::from_array([
    "#1a0508", "#4a0b12", "#8c1420", "#d42a2e", "#ff5a4a", "#ff9a86", "#ffd8cc", "#ffffff",
  ])
  let warning = FixedArray::from_array([
    "#2a1405", "#6a2e06", "#b85a0a", "#f08c14", "#ffc23a", "#ffe580", "#fff6c8", "#ffffff",
  ])
  g_vfx_ui_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(neon, false))
  g_vfx_ui_palettes.push(vfx_confetti_recipe_palette())
  g_vfx_ui_palettes.push(vfx_recipe_hex(countdown, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(crit, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(damage, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(warning, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(damage, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(damage, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(gold, false))
  g_vfx_ui_palettes.push(vfx_recipe_hex(gold, false))
}

///|
fn vfx_ui_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_ui_palettes.length() == 0 {
    build_vfx_ui_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_ui_palettes.length() }
  g_vfx_ui_palettes[v]
}
