///|
/// Deterministic 12 fps indexed art. All animation components share one
/// absolute-time clock; rendering never depends on the previously drawn frame.
pub const INDEXED_ART_ANIMATION_FPS : Int32 = 12

///|
/// All animation components share this 288-tick cycle.
pub const INDEXED_ART_ANIMATION_PERIOD : Int64 = 288L

///|
pub struct IndexedArtFrame {
  indexed : IndexedSurface
  indices : FixedArray[Byte]
  material_mask : FixedArray[Byte]
  light : FixedArray[Double]
  depth : FixedArray[Double]
  palette : IndexedPalette
  rgba : FixedArray[Int32]
  unique_colors : Int32
  tick : Int64
  animated : Bool
}

///|
/// Floor time to the animation clock. Invalid/non-finite input clamps to zero.
pub fn indexed_art_animation_tick(time_ms : Double) -> Int64 {
  if time_ms <= 0.0 || !time_ms.is_finite() {
    0L
  } else {
    @math.floor(time_ms * 12.0 / 1000.0).to_int64()
  }
}
