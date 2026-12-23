///|
/// Shared scratch and ABI for the pure effect library.
priv struct CreatureEffectScratch {
  mut width : Int32
  mut height : Int32
  mut pixels : FixedArray[Int32]
  mut indices : FixedArray[Byte]
  mut palette : FixedArray[Int32]
  mut light : FixedArray[Byte]
  mut name : FixedArray[Byte]
  mut debug : FixedArray[Int32]
}

///|
let g_creature_effect_scratch : CreatureEffectScratch = {
  width: 0,
  height: 0,
  pixels: FixedArray::make(0, 0),
  indices: FixedArray::make(0, (0).to_byte()),
  palette: FixedArray::make(0, 0),
  light: FixedArray::make(0, (0).to_byte()),
  name: FixedArray::make(0, (0).to_byte()),
  debug: FixedArray::make(0, 0),
}

///|
fn creature_effect_store_name(text : String) -> Unit {
  let bytes : Array[Byte] = []
  for ch in text.to_array() {
    bytes.push(ch.to_int().to_byte())
  }
  g_creature_effect_scratch.name = FixedArray::from_array(bytes)
}

///|
#export_name("pf_creature_effect_count")
pub fn pf_creature_effect_count() -> Int32 {
  creature_effect_library().length()
}

///|
#export_name("pf_creature_effect_name_ptr")
pub fn pf_creature_effect_name_ptr(effect : Int32) -> FixedArray[Byte] {
  match creature_effect_at(effect) {
    None => creature_effect_store_name("")
    Some(value) => creature_effect_store_name(value.name)
  }
  g_creature_effect_scratch.name
}

///|
#export_name("pf_creature_effect_name_len")
pub fn pf_creature_effect_name_len() -> Int32 {
  g_creature_effect_scratch.name.length()
}

///|
#export_name("pf_creature_effect_duration_ms")
pub fn pf_creature_effect_duration_ms(effect : Int32) -> Int32 {
  match creature_effect_at(effect) {
    None => 0
    Some(value) => value.duration_ms
  }
}

///|
#export_name("pf_creature_effect_fps")
pub fn pf_creature_effect_fps(effect : Int32) -> Int32 {
  match creature_effect_at(effect) {
    None => 0
    Some(value) => value.fps
  }
}

///|
#export_name("pf_creature_effect_event_count")
pub fn pf_creature_effect_event_count(effect : Int32) -> Int32 {
  match creature_effect_at(effect) {
    None => 0
    Some(value) => value.events.length()
  }
}

///|
#export_name("pf_creature_effect_event_name_ptr")
pub fn pf_creature_effect_event_name_ptr(effect : Int32, event : Int32) -> FixedArray[Byte] {
  let performance = match creature_effect_at(effect) {
    None => return g_creature_effect_scratch.name
    Some(value) => value
  }
  if event < 0 || event >= performance.events.length() {
    creature_effect_store_name("")
  } else {
    creature_effect_store_name(performance.events[event].name)
  }
  g_creature_effect_scratch.name
}

///|
#export_name("pf_creature_effect_event_time_ms")
pub fn pf_creature_effect_event_time_ms(effect : Int32, event : Int32) -> Int32 {
  let performance = match creature_effect_at(effect) {
    None => return -1
    Some(value) => value
  }
  if event < 0 || event >= performance.events.length() {
    -1
  } else {
    performance.events[event].time_ms
  }
}

///|
fn creature_effect_store_frame(frame : CreatureEffectFrame) -> Unit {
  let field = frame.field
  g_creature_effect_scratch.width = field.width
  g_creature_effect_scratch.height = field.height
  g_creature_effect_scratch.pixels = field.rgba
  g_creature_effect_scratch.indices = field.index
  g_creature_effect_scratch.palette = creature_palette(creature_effect_palette())
  g_creature_effect_scratch.light = field.light
  g_creature_effect_scratch.debug = FixedArray::from_array([
    frame.tick,
    field.fx_pixels,
    field.light_sum,
    field.light_peak,
    field.unique_colors,
    frame.seed,
  ])
}

///|
#export_name("pf_creature_effect_frame")
pub fn pf_creature_effect_frame(
  effect : Int32,
  time_ms : Double,
  seed : Int32,
) -> Int32 {
  let performance = match creature_effect_at(effect) {
    None => return 0
    Some(value) => value
  }
  match render_creature_effect(performance, time_ms, seed) {
    None => 0
    Some(frame) => {
      creature_effect_store_frame(frame)
      1
    }
  }
}

///|
#export_name("pf_creature_effect_pixels")
pub fn pf_creature_effect_pixels() -> FixedArray[Int32] {
  g_creature_effect_scratch.pixels
}

///|
#export_name("pf_creature_effect_indices")
pub fn pf_creature_effect_indices() -> FixedArray[Byte] {
  g_creature_effect_scratch.indices
}

///|
#export_name("pf_creature_effect_palette")
pub fn pf_creature_effect_palette() -> FixedArray[Int32] {
  g_creature_effect_scratch.palette
}

///|
#export_name("pf_creature_effect_materials")
pub fn pf_creature_effect_materials() -> Int32 {
  g_creature_effect_scratch.palette.length() / CREATURE_RAMP_STOPS
}

///|
#export_name("pf_creature_effect_light")
pub fn pf_creature_effect_light() -> FixedArray[Byte] {
  g_creature_effect_scratch.light
}

///|
#export_name("pf_creature_effect_debug")
pub fn pf_creature_effect_debug() -> FixedArray[Int32] {
  g_creature_effect_scratch.debug
}

///|
#export_name("pf_creature_effect_width")
pub fn pf_creature_effect_width() -> Int32 {
  g_creature_effect_scratch.width
}

///|
#export_name("pf_creature_effect_height")
pub fn pf_creature_effect_height() -> Int32 {
  g_creature_effect_scratch.height
}

///|
#export_name("pf_creature_effect_render_lab")
pub fn pf_creature_effect_render_lab(
  effect : Int32,
  time_ms : Double,
  seed : Int32,
) -> Int32 {
  let performance = match creature_effect_at(effect) {
    None => return 0
    Some(value) => value
  }
  match render_creature_effect(performance, time_ms, seed) {
    None => 0
    Some(frame) => {
      creature_effect_store_frame(frame)
      creature_paint_effect(performance, frame, time_ms)
      1
    }
  }
}

///|
#export_name("pf_creature_effect_card_pixels")
pub fn pf_creature_effect_card_pixels() -> FixedArray[Int32] {
  g_creature_effect.pixels
}

///|
#export_name("pf_creature_effect_card_size")
pub fn pf_creature_effect_card_size() -> Int32 {
  320
}

///|
#export_name("pf_creature_effect_card_height")
pub fn pf_creature_effect_card_height() -> Int32 {
  170
}
