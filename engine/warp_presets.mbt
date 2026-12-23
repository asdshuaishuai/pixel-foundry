///|
/// Built-in static warp graphs. Preset IDs are stable and can be called from
/// the WASM canvas API without serializing a node graph through JS.
pub fn warp_preset(preset : Int32) -> FixedArray[WarpOp] {
  if preset == 1 {
    FixedArray::from_array([
      WarpNoise(0.55, 11, 0.65),
      WarpTranslate(2.3, -1.7),
      WarpNoise(0.35, 29, 0.35),
    ])
  } else if preset == 2 {
    FixedArray::from_array([
      WarpNoise(0.42, 17, 0.55),
      WarpSwirl(0.0, 0.0, 1.8, 1.2),
      WarpNoise(0.23, 41, 0.22),
    ])
  } else if preset == 3 {
    FixedArray::from_array([
      WarpSwirl(0.0, 0.0, 1.6, 2.4),
      WarpRotate(0.35),
      WarpNoise(0.5, 53, 0.18),
    ])
  } else if preset == 4 {
    FixedArray::from_array([
      WarpNoise(0.32, 67, 0.85),
      WarpScale(1.15),
      WarpNoise(0.18, 79, 0.28),
    ])
  } else {
    FixedArray::from_array([
      WarpNoise(0.48, 5, 0.72),
      WarpRotate(0.22),
      WarpNoise(0.26, 23, 0.3),
    ])
  }
}
