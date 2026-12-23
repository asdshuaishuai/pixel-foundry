///|
/// Authored impact ramps: blunt dust, bullet fire, crimson crit, ground-slam
/// embers, heavy-landing slate, high-contrast impact frame, gold parry and
/// blue shield block.
let g_vfx_impact_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_impact_palettes() -> Unit {
  let blunt = FixedArray::from_array(["#1d1620", "#4a3a3c", "#7d6a66", "#b09c90", "#dccab4", "#f6ead2", "#ffffff"])
  let fire = FixedArray::from_array(["#4a1712", "#c9281f", "#f2561d", "#ff8a2a", "#ffe26b", "#fff3a6", "#ffffff"])
  let crit = FixedArray::from_array(["#2a0510", "#5c0a1c", "#a3142a", "#e0302c", "#ff7a2a", "#ffc23d", "#fff09a", "#ffffff"])
  let slam = FixedArray::from_array(["#2a1712", "#5e2c1c", "#a4502a", "#e8893a", "#ffc764", "#fff0b4", "#ffffff"])
  let landing = FixedArray::from_array(["#1c1a24", "#2f2a3a", "#4a4258", "#6b6280", "#9088a4", "#bdb6cc", "#e6e1ee"])
  let flash = FixedArray::from_array(["#14040a", "#3a0a14", "#6a101c", "#a01824", "#d42a30", "#ff5a50", "#ff9a8a"])
  let parry = FixedArray::from_array(["#2a1a08", "#6a4410", "#b07a1a", "#e8b030", "#ffe066", "#fff6c4", "#ffffff"])
  let shield = FixedArray::from_array(["#151a3d", "#212f6b", "#2c58aa", "#3a8bd8", "#62c8f4", "#a6ecff", "#dcfbff", "#ffffff"])
  g_vfx_impact_palettes.push(vfx_recipe_hex(blunt, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(crit, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(slam, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(landing, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(flash, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(fire, false))
  let black = vfx_solid_ramp(dsl_parse_hex_string("#000000"))
  let white = vfx_solid_ramp(dsl_parse_hex_string("#ffffff"))
  g_vfx_impact_palettes.push(FixedArray::from_array([black, black, black, white, white, white]))
  g_vfx_impact_palettes.push(vfx_recipe_hex(parry, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_impact_palettes.push(vfx_recipe_hex(shield, false))
}

///|
fn vfx_impact_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_impact_palettes.length() == 0 {
    build_vfx_impact_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_impact_palettes.length() }
  g_vfx_impact_palettes[v]
}
