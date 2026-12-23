///|
/// Shared indexed-art scratch. Buffers are replaced only when the cached
/// (profile, variant, seed) key changes; cache hits just repoint these fields.
priv struct IndexedArtScratch {
  mut pixels : FixedArray[Int32]
  mut indices : FixedArray[Byte]
  mut palette : FixedArray[Int32]
}

///|
let g_indexed_art_scratch : IndexedArtScratch = {
  pixels: FixedArray::make(INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT, 0),
  indices: FixedArray::make(
    INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT,
    (0).to_byte(),
  ),
  palette: FixedArray::make(16, 0),
}

///|
fn indexed_art_install(frame : IndexedArtFrame) -> Unit {
  g_indexed_art_scratch.pixels = frame.rgba
  g_indexed_art_scratch.indices = frame.indices
  g_indexed_art_scratch.palette = frame.palette.colors
}

///|
/// Render a keyframe. Bits 0/1/2 select palette/ramp/dither; bit 3 enables
/// deterministic 12 fps animation. Static variants 0..7 ignore time_ms.
#export_name("pf_art_render")
pub fn pf_art_render(
  profile : Int32,
  variant : Int32,
  time_ms : Double,
) -> Int32 {
  match render_indexed_art_ffi(profile, variant, time_ms) {
    Some(frame) => {
      indexed_art_install(frame)
      1
    }
    None => 0
  }
}

///|
#export_name("pf_art_pixels")
pub fn pf_art_pixels() -> FixedArray[Int32] {
  g_indexed_art_scratch.pixels
}

///|
#export_name("pf_art_indices")
pub fn pf_art_indices() -> FixedArray[Byte] {
  g_indexed_art_scratch.indices
}

///|
#export_name("pf_art_palette")
pub fn pf_art_palette() -> FixedArray[Int32] {
  g_indexed_art_scratch.palette
}

///|
#export_name("pf_art_size")
pub fn pf_art_size() -> Int32 {
  INDEXED_ART_WIDTH
}

///|
#export_name("pf_art_height")
pub fn pf_art_height() -> Int32 {
  INDEXED_ART_HEIGHT
}

///|
/// Publish a valid default frame before the first JS accessor call.
fn init {
  ignore(pf_art_render(0, ART_VARIANT_RAMP_8 | ART_VARIANT_DITHER, 0.0))
}
