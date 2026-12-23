///|
/// Per-recipe Sci-Fi ramps from the reference catalog: EMP blue, magenta core,
/// cyan hologram, orange jetpack, red laser grid, green scanner, violet
/// teleporter, teal tractor beam and blue warp effects.
let g_vfx_scifi_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_scifi_palettes() -> Unit {
  let emp = FixedArray::from_array([
    "#0d0820", "#1c1658", "#2d2aa0", "#3f55e8", "#5a8eff", "#9cc4ff", "#dceaff", "#ffffff",
  ])
  let core = FixedArray::from_array([
    "#1a0516", "#3d0a33", "#701560", "#b0228f", "#f53cd1", "#ff86e6", "#ffd2f6", "#ffffff",
  ])
  let field = FixedArray::from_array([
    "#0b1030", "#152a63", "#1d4f9e", "#2582d2", "#36b9ee", "#8ae8ff", "#d4fbff", "#ffffff",
  ])
  let holo = FixedArray::from_array([
    "#050c1e", "#0a1f48", "#123b80", "#1d64b8", "#2e98e8", "#6cd0ff", "#c8f0ff", "#ffffff",
  ])
  let jet = FixedArray::from_array([
    "#2a0e12", "#5c1818", "#a02818", "#e0501a", "#ff8a2a", "#ffc23d", "#fff3a6", "#ffffff",
  ])
  let laser = FixedArray::from_array([
    "#1a0408", "#4a0a12", "#8a1020", "#d01c2a", "#ff4a4a", "#ff9a90", "#ffe4e0", "#ffffff",
  ])
  let scanner = FixedArray::from_array([
    "#03140a", "#06301a", "#0c5a2c", "#16893e", "#2cc256", "#7cf08c", "#d0ffd4", "#ffffff",
  ])
  let teleporter = FixedArray::from_array([
    "#120a26", "#26145a", "#3c2296", "#5a3ad2", "#7f66f0", "#b4a2ff", "#e6deff", "#ffffff",
  ])
  let tractor = FixedArray::from_array([
    "#06161a", "#0b2e33", "#11505a", "#1a7f84", "#2bb5a8", "#7ef0c8", "#d6fff0", "#ffffff",
  ])
  g_vfx_scifi_palettes.push(vfx_recipe_hex(emp, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(core, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(field, false))
  g_vfx_scifi_palettes.push(vfx_ramps(FixedArray::from_array([
    dsl_parse_hex_string("#14101f"), dsl_parse_hex_string("#ff2e63"), dsl_parse_hex_string("#2ef2ff"),
    dsl_parse_hex_string("#b4fbff"), dsl_parse_hex_string("#ffffff"), dsl_parse_hex_string("#ffffff"),
  ])))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(holo, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(jet, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(laser, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(scanner, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(teleporter, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(tractor, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(field, false))
  g_vfx_scifi_palettes.push(vfx_recipe_hex(field, false))
}

///|
fn vfx_scifi_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_scifi_palettes.length() == 0 {
    build_vfx_scifi_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_scifi_palettes.length() }
  g_vfx_scifi_palettes[v]
}
