///|
/// Shared scratch for one-shot action queries and the action lab card.
priv struct CreatureActionScratch {
  mut width : Int32
  mut height : Int32
  mut pixels : FixedArray[Int32]
  mut indices : FixedArray[Byte]
  mut palette : FixedArray[Int32]
  mut light : FixedArray[Byte]
  mut target_width : Int32
  mut target_height : Int32
  mut target_pixels : FixedArray[Int32]
  mut target_indices : FixedArray[Byte]
  mut target_palette : FixedArray[Int32]
  mut target_light : FixedArray[Byte]
  mut name : FixedArray[Byte]
  mut debug : FixedArray[Int32]
}

///|
let g_creature_action_scratch : CreatureActionScratch = {
  width: 0,
  height: 0,
  pixels: FixedArray::make(0, 0),
  indices: FixedArray::make(0, (0).to_byte()),
  palette: FixedArray::make(0, 0),
  light: FixedArray::make(0, (0).to_byte()),
  target_width: 0,
  target_height: 0,
  target_pixels: FixedArray::make(0, 0),
  target_indices: FixedArray::make(0, (0).to_byte()),
  target_palette: FixedArray::make(0, 0),
  target_light: FixedArray::make(0, (0).to_byte()),
  name: FixedArray::make(0, (0).to_byte()),
  debug: FixedArray::make(0, 0),
}

///|
fn creature_action_store_name(text : String) -> Unit {
  let bytes : Array[Byte] = []
  for ch in text.to_array() {
    bytes.push(ch.to_int().to_byte())
  }
  g_creature_action_scratch.name = FixedArray::from_array(bytes)
}

///|
fn creature_action_at(action : Int32) -> CreatureAction? {
  let actions = creature_action_library()
  if action < 0 || action >= actions.length() {
    None
  } else {
    Some(actions[action])
  }
}

///|
#export_name("pf_creature_action_count")
pub fn pf_creature_action_count() -> Int32 {
  creature_action_library().length()
}

///|
#export_name("pf_creature_action_creature")
pub fn pf_creature_action_creature(action : Int32) -> Int32 {
  match creature_action_at(action) {
    None => -1
    Some(value) => value.creature
  }
}

///|
#export_name("pf_creature_action_ms")
pub fn pf_creature_action_ms(action : Int32) -> Int32 {
  match creature_action_at(action) {
    None => 0
    Some(value) => value.ticks * 1000 / 12
  }
}

///|
#export_name("pf_creature_action_name_ptr")
pub fn pf_creature_action_name_ptr(action : Int32) -> FixedArray[Byte] {
  match creature_action_at(action) {
    None => creature_action_store_name("")
    Some(value) => creature_action_store_name(value.name)
  }
  g_creature_action_scratch.name
}

///|
#export_name("pf_creature_action_name_len")
pub fn pf_creature_action_name_len() -> Int32 {
  g_creature_action_scratch.name.length()
}

///|
fn creature_action_store_frame(frame : CreatureActionFrame) -> Unit {
  let field = frame.field
  g_creature_action_scratch.width = field.width
  g_creature_action_scratch.height = field.height
  g_creature_action_scratch.pixels = field.rgba
  g_creature_action_scratch.indices = field.index
  g_creature_action_scratch.palette = creature_status_palette(frame.ramps)
  g_creature_action_scratch.light = field.light
  g_creature_action_scratch.target_width = frame.target_field.width
  g_creature_action_scratch.target_height = frame.target_field.height
  g_creature_action_scratch.target_pixels = frame.target_field.rgba
  g_creature_action_scratch.target_indices = frame.target_field.index
  g_creature_action_scratch.target_palette = creature_palette(frame.target_ramps)
  g_creature_action_scratch.target_light = frame.target_field.light
  g_creature_action_scratch.debug = FixedArray::from_array([
    frame.sample.raw_tick,
    frame.sample.pose_tick,
    frame.sample.fx_tick,
    frame.sample.freeze_remaining,
    frame.sample.phase,
    field.fx_pixels,
    field.light_sum,
    field.light_peak,
    field.body_pixels,
    field.unique_colors,
    frame.sample.target.age,
    (frame.sample.target.push * 1000.0).to_int(),
    (frame.sample.target.angle * 1000.0).to_int(),
    (frame.sample.target.flash * 1000.0).to_int(),
    frame.sample.target.shiver,
    frame.target_field.fx_pixels,
    frame.target_field.body_pixels,
    frame.target_field.unique_colors,
  ])
}

///|
#export_name("pf_creature_action_frame")
pub fn pf_creature_action_frame(
  creature : Int32,
  action : Int32,
  time_ms : Double,
  yaw_milli : Int32,
  scale : Int32,
  style_bits : Int32,
  tones : Int32,
  status : Int32,
  status_intensity_milli : Int32,
) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    return 0
  }
  let performance = match creature_action_at(action) {
    None => return 0
    Some(value) => value
  }
  if performance.creature != creature {
    return 0
  }
  let style = CreatureStyle::make(style_bits, tones)
  match render_creature_action_with_status(
    roster[creature],
    performance,
    time_ms,
    yaw_milli.to_double() * 0.001,
    scale,
    style,
    status,
    status_intensity_milli.to_double() * 0.001,
  ) {
    None => 0
    Some(frame) => {
      creature_action_store_frame(frame)
      1
    }
  }
}

///|
#export_name("pf_creature_action_pixels")
pub fn pf_creature_action_pixels() -> FixedArray[Int32] {
  g_creature_action_scratch.pixels
}

///|
#export_name("pf_creature_action_indices")
pub fn pf_creature_action_indices() -> FixedArray[Byte] {
  g_creature_action_scratch.indices
}

///|
#export_name("pf_creature_action_palette")
pub fn pf_creature_action_palette() -> FixedArray[Int32] {
  g_creature_action_scratch.palette
}

///|
#export_name("pf_creature_action_materials")
pub fn pf_creature_action_materials() -> Int32 {
  g_creature_action_scratch.palette.length() / CREATURE_RAMP_STOPS
}

///|
#export_name("pf_creature_action_light")
pub fn pf_creature_action_light() -> FixedArray[Byte] {
  g_creature_action_scratch.light
}

///|
#export_name("pf_creature_action_debug")
pub fn pf_creature_action_debug() -> FixedArray[Int32] {
  g_creature_action_scratch.debug
}

///|
#export_name("pf_creature_action_width")
pub fn pf_creature_action_width() -> Int32 {
  g_creature_action_scratch.width
}

///|
#export_name("pf_creature_action_height")
pub fn pf_creature_action_height() -> Int32 {
  g_creature_action_scratch.height
}

///|
#export_name("pf_creature_action_target_materials")
pub fn pf_creature_action_target_materials() -> Int32 {
  g_creature_action_scratch.target_palette.length() / CREATURE_RAMP_STOPS
}

///|
#export_name("pf_creature_action_target_pixels")
pub fn pf_creature_action_target_pixels() -> FixedArray[Int32] {
  g_creature_action_scratch.target_pixels
}

///|
#export_name("pf_creature_action_target_indices")
pub fn pf_creature_action_target_indices() -> FixedArray[Byte] {
  g_creature_action_scratch.target_indices
}

///|
#export_name("pf_creature_action_target_palette")
pub fn pf_creature_action_target_palette() -> FixedArray[Int32] {
  g_creature_action_scratch.target_palette
}

///|
#export_name("pf_creature_action_target_light")
pub fn pf_creature_action_target_light() -> FixedArray[Byte] {
  g_creature_action_scratch.target_light
}

///|
#export_name("pf_creature_action_target_width")
pub fn pf_creature_action_target_width() -> Int32 {
  g_creature_action_scratch.target_width
}

///|
#export_name("pf_creature_action_target_height")
pub fn pf_creature_action_target_height() -> Int32 {
  g_creature_action_scratch.target_height
}

///|
#export_name("pf_creature_action_render_lab")
pub fn pf_creature_action_render_lab(
  creature : Int32,
  action : Int32,
  style_bits : Int32,
  tones : Int32,
  yaw_milli : Int32,
  time_ms : Double,
  status : Int32,
  status_intensity_milli : Int32,
) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    return 0
  }
  let performance = match creature_action_at(action) {
    None => return 0
    Some(value) => value
  }
  if performance.creature != creature {
    return 0
  }
  let style = CreatureStyle::make(style_bits, tones)
  match render_creature_action_with_status(
    roster[creature],
    performance,
    time_ms,
    yaw_milli.to_double() * 0.001,
    1,
    style,
    status,
    status_intensity_milli.to_double() * 0.001,
  ) {
    None => 0
    Some(frame) => {
      creature_action_store_frame(frame)
      creature_paint_action(roster[creature], performance, frame, yaw_milli)
      1
    }
  }
}

///|
#export_name("pf_creature_action_card_pixels")
pub fn pf_creature_action_card_pixels() -> FixedArray[Int32] {
  g_creature_action.pixels
}

///|
#export_name("pf_creature_action_card_size")
pub fn pf_creature_action_card_size() -> Int32 {
  320
}

///|
#export_name("pf_creature_action_card_height")
pub fn pf_creature_action_card_height() -> Int32 {
  170
}
