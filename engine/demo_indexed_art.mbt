///|
/// Default-seed FFI entry point; bit 3 selects the quantized animation clock.
pub fn render_indexed_art_ffi(
  profile : Int32,
  variant : Int32,
  time_ms : Double,
) -> IndexedArtFrame? {
  render_indexed_art_at(profile, variant, time_ms, INDEXED_ART_SEED)
}
