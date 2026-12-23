///|
/// Authored nature palettes: each recipe carries its own main ramp and, where
/// the reference uses warm glow / petals / soil accents, distinct highlight ramps.
let g_vfx_nature_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_nature_palettes() -> Unit {
  g_vfx_nature_palettes.push(vfx_recipe_hex(FixedArray::from_array([
    "#0e140a", "#1c3010", "#2c5214", "#457e18", "#6aae1c", "#a0dc2a", "#dcff6a", "#f8ffd0",
  ]), false))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#100e12", "#1e1a22", "#302a36", "#463e4c", "#5e5464", "#7c7080", "#a0949e", "#cec4c8",
  ]), "#ff8a2a", "#fff3a6"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#120c0c", "#251917", "#3b2a24", "#553d31", "#715440", "#8f6e52", "#b8966e", "#e6d0a8",
  ]), "#ff8a2a", "#ffd27a"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#0c1a10", "#173a1a", "#24582a", "#357a34", "#52a03e", "#86c84e", "#c4ec7a", "#f4ffd0",
  ]), "#ec8ab0", "#ffe680"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#1a2420", "#2e4038", "#4a6656", "#7a9a84", "#b4d0b8", "#eef8e8",
  ]), "#e8b42e", "#fff09a"))
  g_vfx_nature_palettes.push(vfx_recipe_hex(FixedArray::from_array([
    "#0e0816", "#24123a", "#3e2056", "#5a3a62", "#6a6a3a", "#96aa30", "#cce040", "#f4ffa0",
  ]), false))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#0e0c14", "#1a1724", "#211d2d", "#2b2639", "#3a3450", "#4a4263", "#6a6088", "#8e86a8",
  ]), "#ff8a2a", "#ffd27a"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#140c08", "#2a1a10", "#46301e", "#64462a", "#86623a", "#a8824e", "#ccaa70", "#ecd6a0",
  ]), "#6cb83a", "#c8f070"))
  g_vfx_nature_palettes.push(vfx_recipe_hex(FixedArray::from_array([
    "#06141c", "#0c2a34", "#11484e", "#17706a", "#22a08a", "#4cd0a8", "#a8f4d0", "#f0fff6",
  ]), false))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#160c0e", "#2e1418", "#4e2224", "#743a30", "#9a5a3e", "#c08458", "#e2b484", "#fbe8c8",
  ]), "#6cb83a", "#c8f070"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#141221", "#231f33", "#36314a", "#4d4762", "#68617d", "#8a839e", "#b3adc4", "#e2def0",
  ]), "#cbb894", "#e2def0"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#06070a", "#0c100c", "#141a10", "#1e2814", "#2e3c18", "#5a7a1c", "#a6d42a", "#ecff86",
  ]), "#5a2e8e", "#6adccc"))
  g_vfx_nature_palettes.push(vfx_recipe_hex_accent(FixedArray::from_array([
    "#0c1a10", "#173a1a", "#24582a", "#357a34", "#52a03e", "#86c84e", "#c4ec7a", "#f4ffd0",
  ]), "#e89a6a", "#fff4d0"))
}

///|
fn vfx_nature_recipe_palette(variant : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_nature_palettes.length() == 0 {
    build_vfx_nature_palettes()
  }
  let v = if variant < 0 { 0 } else { variant % g_vfx_nature_palettes.length() }
  g_vfx_nature_palettes[v]
}

///|
/// Spirit flame uses the cyan/teal ramp with a dark smoke material rather than
/// the shared warm fire palette.
let g_vfx_fire_spirit_palette : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn vfx_fire_spirit_palette() -> FixedArray[FixedArray[Int32]] {
  if g_vfx_fire_spirit_palette.length() == 0 {
    g_vfx_fire_spirit_palette.push(vfx_ramps(FixedArray::from_array([
      rgb(4, 10, 22), rgb(11, 58, 82), rgb(22, 144, 142), rgb(44, 196, 180),
      rgb(200, 255, 246), rgb(8, 32, 58),
    ])))
  }
  g_vfx_fire_spirit_palette[0]
}
