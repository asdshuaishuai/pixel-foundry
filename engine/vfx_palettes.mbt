///|
/// VFX ramps keep the authored hue intact. Unlike the 3D creature material
/// ramp, they do not rotate shadows toward violet or highlights toward sunlight.
fn vfx_material_ramp(base : Int32) -> FixedArray[Int32] {
  let black = rgb(0, 0, 0)
  let white = rgb(255, 255, 255)
  FixedArray::from_array([
    mix(base, black, 0.68),
    mix(base, black, 0.38),
    base,
    mix(base, white, 0.30),
    mix(base, white, 0.62),
  ])
}

///|
fn vfx_material_ramps(colors : FixedArray[Int32]) -> FixedArray[FixedArray[Int32]] {
  let ramps = FixedArray::make(colors.length(), FixedArray::make(1, 0))
  for i in 0..<colors.length() {
    ramps[i] = vfx_material_ramp(colors[i])
  }
  ramps
}

///|
fn vfx_background_ramp(_base : Int32) -> FixedArray[Int32] {
  FixedArray::from_array([
    rgb(13, 11, 20),
    rgb(16, 14, 26),
    rgb(21, 19, 31),
    rgb(27, 24, 41),
    rgb(34, 29, 51),
  ])
}

///|
fn vfx_ramps(colors : FixedArray[Int32]) -> FixedArray[FixedArray[Int32]] {
  vfx_material_ramps(colors)
}

///|
let g_vfx_palettes : Array[FixedArray[FixedArray[Int32]]] = []

///|
fn build_vfx_palettes() -> Unit {
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(92, 104, 148), rgb(226, 190, 92), rgb(74, 52, 72), rgb(255, 236, 180), rgb(120, 72, 96), rgb(56, 60, 92),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(86, 24, 28), rgb(198, 52, 32), rgb(246, 112, 40), rgb(255, 190, 72), rgb(255, 238, 158), rgb(70, 44, 50),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(52, 38, 54), rgb(112, 62, 58), rgb(206, 92, 48), rgb(255, 176, 72), rgb(255, 232, 150), rgb(38, 30, 42),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(24, 58, 92), rgb(42, 112, 156), rgb(86, 176, 210), rgb(178, 232, 240), rgb(240, 250, 246), rgb(30, 74, 112),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(42, 76, 112), rgb(92, 162, 204), rgb(166, 226, 242), rgb(232, 248, 250), rgb(255, 255, 244), rgb(70, 116, 156),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(18, 10, 51), rgb(42, 27, 120), rgb(70, 48, 192), rgb(90, 98, 240), rgb(88, 166, 255), rgb(158, 216, 255),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(20, 28, 44), rgb(38, 72, 92), rgb(58, 148, 164), rgb(112, 226, 220), rgb(202, 255, 238), rgb(92, 52, 122),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(48, 36, 58), rgb(104, 62, 82), rgb(190, 78, 92), rgb(246, 152, 120), rgb(255, 228, 178), rgb(70, 46, 72),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(48, 42, 54), rgb(96, 82, 92), rgb(190, 162, 120), rgb(246, 214, 150), rgb(255, 246, 208), rgb(120, 56, 54),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(32, 40, 54), rgb(70, 92, 116), rgb(150, 178, 194), rgb(226, 238, 232), rgb(255, 214, 118), rgb(110, 58, 54),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(38, 30, 54), rgb(82, 58, 104), rgb(146, 102, 174), rgb(214, 178, 232), rgb(250, 232, 198), rgb(70, 44, 88),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(44, 28, 72), rgb(94, 62, 142), rgb(160, 112, 210), rgb(220, 182, 250), rgb(252, 240, 196), rgb(62, 40, 104),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(84, 72, 40), rgb(164, 142, 72), rgb(230, 204, 112), rgb(255, 240, 178), rgb(255, 252, 224), rgb(120, 96, 56),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(24, 20, 36), rgb(52, 38, 66), rgb(96, 64, 112), rgb(158, 112, 168), rgb(222, 182, 214), rgb(40, 28, 52),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(52, 28, 42), rgb(112, 42, 54), rgb(184, 62, 70), rgb(236, 122, 112), rgb(252, 206, 172), rgb(72, 32, 48),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(38, 66, 44), rgb(76, 122, 62), rgb(132, 174, 82), rgb(202, 218, 128), rgb(242, 236, 180), rgb(82, 54, 48),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(28, 42, 58), rgb(54, 84, 104), rgb(98, 136, 150), rgb(162, 190, 192), rgb(226, 236, 222), rgb(48, 62, 74),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(48, 36, 24), rgb(104, 72, 40), rgb(176, 132, 64), rgb(236, 198, 104), rgb(255, 238, 178), rgb(72, 48, 36),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(38, 44, 70), rgb(72, 92, 138), rgb(132, 158, 202), rgb(202, 218, 242), rgb(250, 246, 218), rgb(58, 64, 98),
  ])))
  g_vfx_palettes.push(vfx_ramps(FixedArray::from_array([
    rgb(38, 28, 52), rgb(76, 52, 88), rgb(132, 88, 144), rgb(196, 144, 188), rgb(244, 206, 214), rgb(54, 38, 68),
  ])))
}

///|
pub fn vfx_palette(kind : Int32) -> FixedArray[FixedArray[Int32]] {
  if g_vfx_palettes.length() == 0 {
    build_vfx_palettes()
  }
  if kind < 0 || kind >= g_vfx_palettes.length() {
    g_vfx_palettes[0]
  } else {
    g_vfx_palettes[kind]
  }
}
