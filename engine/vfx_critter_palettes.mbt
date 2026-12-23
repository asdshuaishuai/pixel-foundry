///|
/// Critter-local palettes. Material roles are stable across all twelve bases:
/// 0 background, 1 floor/shadow, 2 primary, 3 secondary, 4 highlight, 5 glow.
fn vfx_critter_ramps(colors : FixedArray[Int32]) -> FixedArray[FixedArray[Int32]] {
  let ramps = vfx_material_ramps(colors)
  ramps[0] = vfx_background_ramp(colors[0])
  ramps
}

///|
let g_vfx_critter_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_critter_palettes() -> Unit {
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(12, 9, 18), rgb(31, 22, 41), rgb(56, 38, 69), rgb(91, 63, 102), rgb(134, 96, 137), rgb(255, 59, 48),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(10, 14, 30), rgb(24, 36, 74), rgb(36, 64, 122), rgb(52, 102, 170), rgb(156, 200, 240), rgb(232, 120, 58),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(11, 15, 36), rgb(22, 34, 79), rgb(31, 63, 138), rgb(47, 116, 200), rgb(79, 180, 240), rgb(255, 180, 60),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(42, 20, 32), rgb(106, 48, 64), rgb(176, 112, 120), rgb(220, 188, 180), rgb(244, 233, 222), rgb(63, 174, 58),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(10, 26, 42), rgb(18, 53, 82), rgb(29, 90, 126), rgb(47, 138, 168), rgb(98, 188, 204), rgb(216, 88, 42),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(26, 17, 20), rgb(62, 43, 42), rgb(158, 132, 103), rgb(239, 226, 191), rgb(242, 86, 29), rgb(255, 195, 61),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(10, 22, 12), rgb(23, 58, 24), rgb(37, 96, 36), rgb(58, 138, 46), rgb(98, 180, 64), rgb(189, 180, 90),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(16, 20, 42), rgb(35, 44, 82), rgb(107, 132, 187), rgb(163, 184, 226), rgb(216, 228, 255), rgb(248, 252, 255),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(20, 11, 43), rgb(42, 22, 80), rgb(75, 35, 134), rgb(122, 60, 184), rgb(176, 102, 224), rgb(79, 210, 232),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(6, 20, 18), rgb(11, 47, 43), rgb(31, 143, 79), rgb(71, 199, 82), rgb(166, 240, 106), rgb(240, 255, 210),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(8, 20, 16), rgb(18, 58, 30), rgb(47, 138, 54), rgb(92, 184, 72), rgb(168, 224, 112), rgb(240, 216, 120),
  ])))
  g_vfx_critter_palettes.push(vfx_critter_ramps(FixedArray::from_array([
    rgb(10, 31, 46), rgb(15, 61, 82), rgb(31, 168, 168), rgb(79, 224, 200), rgb(168, 255, 240), rgb(255, 255, 255),
  ])))
  vfx_apply_critter_exact_palettes(g_vfx_critter_palettes)
}

///|
pub fn vfx_critter_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_critter_palettes.length() == 0 {
    build_vfx_critter_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % 12 }
  g_vfx_critter_palettes[v]
}

///|
/// Effective palette for a registry entry. Critters override the family bank.
pub fn vfx_effect_palette(effect : VfxEffect) -> FixedArray[FixedArray[Int32]] {
  if effect.kind == 20 {
    vfx_critter_palette(effect.variant)
  } else if effect.kind == 16 {
    vfx_weather_recipe_palette(effect.variant)
  } else if effect.kind == 17 {
    vfx_ui_recipe_palette(effect.variant)
  } else if effect.kind == 18 {
    vfx_pickup_recipe_palette(effect.variant)
  } else if effect.kind == 19 {
    vfx_transition_recipe_palette(effect.variant)
  } else if effect.kind == 15 {
    vfx_nature_recipe_palette(effect.variant)
  } else if effect.kind == 6 {
    vfx_scifi_recipe_palette(effect.variant)
  } else if effect.kind == 8 {
    vfx_impact_recipe_palette(effect.variant)
  } else if effect.kind == 9 {
    vfx_projectile_recipe_palette(effect.variant)
  } else if effect.kind == 14 {
    vfx_status_recipe_palette(effect.variant)
  } else if effect.kind == 7 {
    vfx_melee_recipe_palette(effect.variant)
  } else if effect.kind == 10 {
    vfx_spawn_recipe_palette(effect.variant)
  } else if effect.kind == 12 {
    vfx_holy_recipe_palette(effect.variant)
  } else if effect.kind == 5 {
    vfx_lightning_recipe_palette(effect.variant)
  } else if effect.kind == 1 && effect.variant == 10 {
    vfx_fire_spirit_palette()
  } else {
    vfx_palette(effect.kind)
  }
}
