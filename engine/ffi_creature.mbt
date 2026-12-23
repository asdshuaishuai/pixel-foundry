///|
/// Shared scratch for single-frame queries. Pixels repoint at the last frame.
priv struct CreatureScratch {
  mut width : Int32
  mut height : Int32
  mut pixels : FixedArray[Int32]
  mut indices : FixedArray[Byte]
  mut palette : FixedArray[Int32]
  mut name : FixedArray[Byte]
}

///|
let g_creature_scratch : CreatureScratch = {
  width: 0,
  height: 0,
  pixels: FixedArray::make(0, 0),
  indices: FixedArray::make(0, (0).to_byte()),
  palette: FixedArray::make(0, 0),
  name: FixedArray::make(0, (0).to_byte()),
}

///|
/// Clamp a roster or clip index to a valid range; -1 when out of range.
fn creature_clip_index(creature : Creature, clip : Int32) -> Int32 {
  if clip < 0 || clip >= creature.clips.length() {
    -1
  } else {
    clip
  }
}

///|
fn creature_store_name(text : String) -> Unit {
  let bytes : Array[Byte] = []
  for ch in text.to_array() {
    bytes.push(ch.to_int().to_byte())
  }
  g_creature_scratch.name = FixedArray::from_array(bytes)
}

///|
#export_name("pf_creature_count")
pub fn pf_creature_count() -> Int32 {
  creature_library().length()
}

///|
#export_name("pf_creature_clip_count")
pub fn pf_creature_clip_count(creature : Int32) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    0
  } else {
    roster[creature].clip_count()
  }
}

///|
#export_name("pf_creature_name_ptr")
pub fn pf_creature_name_ptr(creature : Int32) -> FixedArray[Byte] {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    creature_store_name("")
  } else {
    creature_store_name(roster[creature].name)
  }
  g_creature_scratch.name
}

///|
#export_name("pf_creature_clip_name_ptr")
pub fn pf_creature_clip_name_ptr(
  creature : Int32,
  clip : Int32,
) -> FixedArray[Byte] {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() || clip < 0 ||
    clip >= roster[creature].clips.length() {
    creature_store_name("")
  } else {
    creature_store_name(roster[creature].clips[clip].name)
  }
  g_creature_scratch.name
}

///|
/// Material (ramp) count of a creature; zero for an invalid index.
#export_name("pf_creature_materials")
pub fn pf_creature_materials(creature : Int32) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    0
  } else {
    roster[creature].ramps.length()
  }
}

///|
/// Loop length of a clip in milliseconds; zero for an invalid index.
#export_name("pf_creature_clip_ms")
pub fn pf_creature_clip_ms(creature : Int32, clip : Int32) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    return 0
  }
  let index = creature_clip_index(roster[creature], clip)
  if index < 0 {
    0
  } else {
    (roster[creature].clips[index].loop_seconds() * 1000.0).to_int()
  }
}

///|
#export_name("pf_creature_name_len")
pub fn pf_creature_name_len() -> Int32 {
  g_creature_scratch.name.length()
}

///|
/// Render one creature frame into the shared scratch (pixels, indices, palette).
#export_name("pf_creature_frame")
pub fn pf_creature_frame(
  creature : Int32,
  clip : Int32,
  phase_milli : Int32,
  yaw_milli : Int32,
  scale : Int32,
  style_bits : Int32,
  tones : Int32,
) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    return 0
  }
  let index = creature_clip_index(roster[creature], clip)
  if index < 0 {
    return 0
  }
  let style = CreatureStyle::make(style_bits, tones)
  match render_creature(
    roster[creature],
    index,
    phase_milli.to_double() / 1000.0,
    yaw_milli.to_double() * 0.001,
    scale,
    style,
  ) {
    Some(frame) => {
      g_creature_scratch.width = frame.field.width
      g_creature_scratch.height = frame.field.height
      g_creature_scratch.pixels = frame.field.rgba
      g_creature_scratch.indices = frame.field.index
      g_creature_scratch.palette = creature_palette(frame.ramps)
      1
    }
    None => 0
  }
}

///|
#export_name("pf_creature_pixels")
pub fn pf_creature_pixels() -> FixedArray[Int32] {
  g_creature_scratch.pixels
}

///|
#export_name("pf_creature_indices")
pub fn pf_creature_indices() -> FixedArray[Byte] {
  g_creature_scratch.indices
}

///|
#export_name("pf_creature_palette")
pub fn pf_creature_palette() -> FixedArray[Int32] {
  g_creature_scratch.palette
}

///|
#export_name("pf_creature_width")
pub fn pf_creature_width() -> Int32 {
  g_creature_scratch.width
}

///|
#export_name("pf_creature_height")
pub fn pf_creature_height() -> Int32 {
  g_creature_scratch.height
}

///|
/// Repaint the stage and pipeline cards at a wall-clock time.
#export_name("pf_creature_render_lab")
pub fn pf_creature_render_lab(
  creature : Int32,
  clip : Int32,
  style_bits : Int32,
  tones : Int32,
  yaw_milli : Int32,
  time_ms : Double,
) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    return 0
  }
  let subject = roster[creature]
  let index = creature_clip_index(subject, clip)
  if index < 0 {
    return 0
  }
  let motion = subject.clips[index]
  let phase = motion.phase_at(time_ms)
  let yaw = yaw_milli.to_double() * 0.001
  let style = CreatureStyle::make(style_bits, tones)
  let hd_style = CreatureStyle::make(
    style_bits | CREATURE_STYLE_ANTI_ALIAS,
    tones,
  )
  match render_creature(subject, index, phase, yaw, 1, style) {
    None => 0
    Some(native) =>
      match render_creature(subject, index, phase, yaw, 3, hd_style) {
        None => 0
        Some(hd) => {
          creature_paint_stage(subject, index, native, hd, phase, yaw_milli)
          creature_paint_pipeline(subject, native, phase)
          1
        }
      }
  }
}

///|
/// Repaint the motion and palette sheets for a creature, clip and style.
#export_name("pf_creature_render_sheets")
pub fn pf_creature_render_sheets(
  creature : Int32,
  clip : Int32,
  style_bits : Int32,
  tones : Int32,
) -> Int32 {
  let roster = creature_library()
  if creature < 0 || creature >= roster.length() {
    return 0
  }
  let subject = roster[creature]
  let index = creature_clip_index(subject, clip)
  if index < 0 {
    return 0
  }
  let style = CreatureStyle::make(style_bits, tones)
  creature_paint_motion(subject, index, style)
  creature_paint_palette(subject, index, style)
  1
}

///|
#export_name("pf_creature_stage_pixels")
pub fn pf_creature_stage_pixels() -> FixedArray[Int32] {
  g_creature_stage.pixels
}

///|
#export_name("pf_creature_pipeline_pixels")
pub fn pf_creature_pipeline_pixels() -> FixedArray[Int32] {
  g_creature_pipeline.pixels
}

///|
#export_name("pf_creature_motion_pixels")
pub fn pf_creature_motion_pixels() -> FixedArray[Int32] {
  g_creature_motion.pixels
}

///|
#export_name("pf_creature_palette_pixels")
pub fn pf_creature_palette_pixels() -> FixedArray[Int32] {
  g_creature_palette.pixels
}

///|
#export_name("pf_creature_stage_size")
pub fn pf_creature_stage_size() -> Int32 {
  320
}

///|
#export_name("pf_creature_stage_height")
pub fn pf_creature_stage_height() -> Int32 {
  160
}

///|
#export_name("pf_creature_pipeline_size")
pub fn pf_creature_pipeline_size() -> Int32 {
  320
}

///|
#export_name("pf_creature_pipeline_height")
pub fn pf_creature_pipeline_height() -> Int32 {
  150
}

///|
#export_name("pf_creature_motion_size")
pub fn pf_creature_motion_size() -> Int32 {
  320
}

///|
#export_name("pf_creature_motion_height")
pub fn pf_creature_motion_height() -> Int32 {
  144
}

///|
#export_name("pf_creature_palette_size")
pub fn pf_creature_palette_size() -> Int32 {
  320
}

///|
#export_name("pf_creature_palette_height")
pub fn pf_creature_palette_height() -> Int32 {
  84
}
