///|
/// Shared scratch and ABI for the independent VFX Foundry registry.
priv struct VfxScratch {
  mut width : Int32
  mut height : Int32
  mut pixels : FixedArray[Int32]
  mut display : FixedArray[Int32]
  mut field_display : FixedArray[Int32]
  mut indices : FixedArray[Byte]
  mut coverage : FixedArray[Byte]
  mut palette : FixedArray[Int32]
  mut light : FixedArray[Byte]
  mut name : FixedArray[Byte]
  mut category : FixedArray[Byte]
  mut debug : FixedArray[Int32]
  mut generation : Int32
  ids : FixedArray[Int32]
}

///|
let g_vfx_scratch : VfxScratch = {
  width: 0,
  height: 0,
  pixels: FixedArray::make(0, 0),
  display: FixedArray::make(0, 0),
  field_display: FixedArray::make(0, 0),
  indices: FixedArray::make(0, (0).to_byte()),
  coverage: FixedArray::make(0, (0).to_byte()),
  palette: FixedArray::make(0, 0),
  light: FixedArray::make(0, (0).to_byte()),
  name: FixedArray::make(0, (0).to_byte()),
  category: FixedArray::make(0, (0).to_byte()),
  debug: FixedArray::make(0, 0),
  generation: 0,
  ids: FixedArray::make(15, 0),
}

///|
fn vfx_store_bytes(text : String) -> FixedArray[Byte] {
  let bytes : Array[Byte] = []
  for ch in text.to_array() {
    bytes.push(ch.to_int().to_byte())
  }
  FixedArray::from_array(bytes)
}

///|
fn vfx_store_name(text : String) -> Unit {
  g_vfx_scratch.name = vfx_store_bytes(text)
}

///|
fn vfx_store_category(text : String) -> Unit {
  g_vfx_scratch.category = vfx_store_bytes(text)
}

///|
#export_name("pf_vfx_count")
pub fn pf_vfx_count() -> Int32 {
  vfx_library().length()
}

///|
#export_name("pf_vfx_name_ptr")
pub fn pf_vfx_name_ptr(effect : Int32) -> FixedArray[Byte] {
  match vfx_at(effect) {
    None => vfx_store_name("")
    Some(value) => vfx_store_name(value.name)
  }
  g_vfx_scratch.name
}

///|
#export_name("pf_vfx_name_len")
pub fn pf_vfx_name_len() -> Int32 {
  g_vfx_scratch.name.length()
}

///|
#export_name("pf_vfx_category_ptr")
pub fn pf_vfx_category_ptr(effect : Int32) -> FixedArray[Byte] {
  match vfx_at(effect) {
    None => vfx_store_category("")
    Some(value) => vfx_store_category(value.category)
  }
  g_vfx_scratch.category
}

///|
#export_name("pf_vfx_category_len")
pub fn pf_vfx_category_len() -> Int32 {
  g_vfx_scratch.category.length()
}

///|
#export_name("pf_vfx_kind")
pub fn pf_vfx_kind(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => -1
    Some(value) => value.kind
  }
}

///|
#export_name("pf_vfx_variant")
pub fn pf_vfx_variant(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => -1
    Some(value) => value.variant
  }
}

///|
#export_name("pf_vfx_duration_ms")
pub fn pf_vfx_duration_ms(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => 0
    Some(value) => value.duration_ms
  }
}

///|
#export_name("pf_vfx_fps")
pub fn pf_vfx_fps(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => 0
    Some(value) => value.fps
  }
}

///|
#export_name("pf_vfx_loop")
pub fn pf_vfx_loop(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => 0
    Some(value) => if value.looping { 1 } else { 0 }
  }
}

///|
#export_name("pf_vfx_source_width")
pub fn pf_vfx_source_width(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => 0
    Some(value) => value.source_width
  }
}

///|
#export_name("pf_vfx_source_height")
pub fn pf_vfx_source_height(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => 0
    Some(value) => value.source_height
  }
}

///|
#export_name("pf_vfx_event_count")
pub fn pf_vfx_event_count(effect : Int32) -> Int32 {
  match vfx_at(effect) {
    None => 0
    Some(value) => vfx_events(value).length()
  }
}

///|
#export_name("pf_vfx_event_name_ptr")
pub fn pf_vfx_event_name_ptr(effect : Int32, event : Int32) -> FixedArray[Byte] {
  let value = match vfx_at(effect) {
    None => return g_vfx_scratch.name
    Some(entry) => entry
  }
  let events = vfx_events(value)
  if event < 0 || event >= events.length() {
    vfx_store_name("")
  } else {
    vfx_store_name(events[event].name)
  }
  g_vfx_scratch.name
}

///|
#export_name("pf_vfx_event_time_ms")
pub fn pf_vfx_event_time_ms(effect : Int32, event : Int32) -> Int32 {
  let value = match vfx_at(effect) {
    None => return -1
    Some(entry) => entry
  }
  let events = vfx_events(value)
  if event < 0 || event >= events.length() {
    -1
  } else {
    events[event].time_ms
  }
}

///|
fn vfx_store_frame(frame : VfxFrame) -> Unit {
  let field = frame.field
  g_vfx_scratch.width = field.width
  g_vfx_scratch.height = field.height
  g_vfx_scratch.pixels = field.rgba
  if g_vfx_scratch.display.length() != field.rgba.length() {
    g_vfx_scratch.display = FixedArray::make(field.rgba.length(), 0)
  }
  if g_vfx_scratch.field_display.length() != field.rgba.length() {
    g_vfx_scratch.field_display = FixedArray::make(field.rgba.length(), 0)
  }
  for offset in 0..<field.rgba.length() {
    g_vfx_scratch.display[offset] = vfx_composite_pixel(field, offset, rgb(20, 18, 36), vfx_light_scale(frame.effect), vfx_effect_glow_color(frame.effect))
    g_vfx_scratch.field_display[offset] = field.display[offset]
  }
  g_vfx_scratch.indices = field.index
  g_vfx_scratch.coverage = field.coverage
  g_vfx_scratch.palette = creature_palette(vfx_effect_palette(frame.effect))
  g_vfx_scratch.light = field.light
  g_vfx_scratch.debug = FixedArray::from_array([
    frame.tick,
    field.fx_pixels,
    field.light_sum,
    field.light_peak,
    field.unique_colors,
    frame.seed,
    frame.effect.kind,
    frame.effect.variant,
    if frame.effect.looping { 1 } else { 0 },
    frame.effect.source_width,
    frame.effect.source_height,
  ])
  g_vfx_scratch.generation += 1
}

///|
#export_name("pf_vfx_frame")
pub fn pf_vfx_frame(effect : Int32, time_ms : Double, seed : Int32) -> Int32 {
  let value = match vfx_at(effect) {
    None => return 0
    Some(entry) => entry
  }
  match render_vfx(value, time_ms, seed) {
    None => 0
    Some(frame) => {
      vfx_store_frame(frame)
      1
    }
  }
}

///|
#export_name("pf_vfx_frame_at")
pub fn pf_vfx_frame_at(effect : Int32, time_ms : Double, seed : Int32, scale : Int32) -> Int32 {
  let value = match vfx_at(effect) {
    None => return 0
    Some(entry) => entry
  }
  if scale != 1 && scale != 2 {
    return 0
  }
  match render_vfx_at(value, time_ms, seed, scale) {
    None => 0
    Some(frame) => {
      vfx_store_frame(frame)
      1
    }
  }
}

///|
#export_name("pf_vfx_pixels")
pub fn pf_vfx_pixels() -> FixedArray[Int32] {
  g_vfx_scratch.pixels
}

///|
#export_name("pf_vfx_display_pixels")
pub fn pf_vfx_display_pixels() -> FixedArray[Int32] {
  g_vfx_scratch.display
}

///|
/// Raw pre-composite CreatureField.display words for the current scratch frame.
#export_name("pf_vfx_field_display")
pub fn pf_vfx_field_display() -> FixedArray[Int32] {
  g_vfx_scratch.field_display
}

///|
/// Monotonic successful scratch-frame generation; failed renders do not advance it.
#export_name("pf_vfx_generation")
pub fn pf_vfx_generation() -> Int32 {
  g_vfx_scratch.generation
}

///|
#export_name("pf_vfx_indices")
pub fn pf_vfx_indices() -> FixedArray[Byte] {
  g_vfx_scratch.indices
}

///|
#export_name("pf_vfx_coverage")
pub fn pf_vfx_coverage() -> FixedArray[Byte] {
  g_vfx_scratch.coverage
}

///|
#export_name("pf_vfx_palette")
pub fn pf_vfx_palette() -> FixedArray[Int32] {
  g_vfx_scratch.palette
}

///|
#export_name("pf_vfx_materials")
pub fn pf_vfx_materials() -> Int32 {
  g_vfx_scratch.palette.length() / CREATURE_RAMP_STOPS
}

///|
#export_name("pf_vfx_light")
pub fn pf_vfx_light() -> FixedArray[Byte] {
  g_vfx_scratch.light
}

///|
#export_name("pf_vfx_debug")
pub fn pf_vfx_debug() -> FixedArray[Int32] {
  g_vfx_scratch.debug
}

///|
#export_name("pf_vfx_width")
pub fn pf_vfx_width() -> Int32 {
  g_vfx_scratch.width
}

///|
#export_name("pf_vfx_height")
pub fn pf_vfx_height() -> Int32 {
  g_vfx_scratch.height
}

///|
#export_name("pf_vfx_render_lab")
pub fn pf_vfx_render_lab(effect : Int32, time_ms : Double, seed : Int32) -> Int32 {
  let value = match vfx_at(effect) {
    None => return 0
    Some(entry) => entry
  }
  match render_vfx(value, time_ms, seed) {
    None => 0
    Some(frame) => {
      vfx_store_frame(frame)
      vfx_paint_lab(value, frame, time_ms)
      1
    }
  }
}

///|
#export_name("pf_vfx_gallery_ids")
pub fn pf_vfx_gallery_ids() -> FixedArray[Int32] {
  g_vfx_scratch.ids
}

///|
#export_name("pf_vfx_render_gallery")
pub fn pf_vfx_render_gallery(count : Int32, selected : Int32, time_ms : Double, seed : Int32) -> Int32 {
  let cells = if count < 0 { 0 } else if count > 15 { 15 } else { count }
  vfx_paint_gallery(g_vfx_scratch.ids, cells, selected, time_ms, seed)
  1
}

///|
#export_name("pf_vfx_card_pixels")
pub fn pf_vfx_card_pixels() -> FixedArray[Int32] {
  g_vfx_stage.pixels
}

///|
#export_name("pf_vfx_card_size")
pub fn pf_vfx_card_size() -> Int32 {
  480
}

///|
#export_name("pf_vfx_card_height")
pub fn pf_vfx_card_height() -> Int32 {
  300
}

///|
#export_name("pf_vfx_gallery_pixels")
pub fn pf_vfx_gallery_pixels() -> FixedArray[Int32] {
  g_vfx_gallery.pixels
}

///|
#export_name("pf_vfx_gallery_size")
pub fn pf_vfx_gallery_size() -> Int32 {
  960
}

///|
#export_name("pf_vfx_gallery_height")
pub fn pf_vfx_gallery_height() -> Int32 {
  vfx_gallery_height()
}

///|
#export_name("pf_vfx_set_clarity")
pub fn pf_vfx_set_clarity(mode : Int32) -> Int32 {
  g_vfx_clarity[0] = if mode == 1 { 1 } else { 0 }
  vfx_gallery_height()
}
