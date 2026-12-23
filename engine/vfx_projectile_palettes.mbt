///|
/// Authored projectile ramps: arrow steel/red, warm bullet/muzzle/rocket
/// fire, blue energy disc, crimson flare/laser, arcane magic missile and
/// emerald plasma shot.
let g_vfx_projectile_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_projectile_palettes() -> Unit {
  let arrow = FixedArray::from_array(["#7a1f2c", "#b8323c", "#e8e2d6", "#ffffff"])
  let fire = FixedArray::from_array(["#4a1712", "#8a1f17", "#c9281f", "#f2561d", "#ff8a2a", "#ffc23d", "#ffe26b", "#fff3a6", "#ffffff"])
  let disc = FixedArray::from_array(["#0a0f2e", "#172a78", "#2550d0", "#3f8cff", "#7cc8ff", "#c8f0ff", "#ffffff"])
  let flare = FixedArray::from_array(["#2a0610", "#5c0d1c", "#9a1428", "#d8243a", "#ff4d5e", "#ff8a94", "#ffd0d4", "#ffffff"])
  let arcane = FixedArray::from_array(["#140a26", "#2b1252", "#481c88", "#6b2cc0", "#9a48ec", "#c684ff", "#ecc8ff", "#ffffff"])
  let plasma = FixedArray::from_array(["#061a1c", "#0b3b34", "#0f6a4a", "#18a05a", "#3fd46a", "#8cf57e", "#d6ffc4", "#ffffff"])
  g_vfx_projectile_palettes.push(vfx_recipe_hex(arrow, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(disc, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(flare, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(flare, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(arcane, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(plasma, false))
  g_vfx_projectile_palettes.push(vfx_recipe_hex(fire, false))
}

///|
fn vfx_projectile_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_projectile_palettes.length() == 0 {
    build_vfx_projectile_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_projectile_palettes.length() }
  g_vfx_projectile_palettes[v]
}
