///|
/// Creature lab framebuffers. Everything is composited in WASM; the demo page
/// only blits these surfaces onto canvases.
let g_creature_stage : Surface = Surface::new(320, 160)

///|
let g_creature_pipeline : Surface = Surface::new(320, 150)

///|
let g_creature_motion : Surface = Surface::new(320, 144)

///|
let g_creature_palette : Surface = Surface::new(320, 84)

///|
/// Lab backdrop: dusk gradient above a darker ground plane.
fn creature_lab_background(surface : Surface, ground_y : Int32) -> Unit {
  fill_multistop_vgrad(
    surface,
    0,
    0,
    surface.width,
    surface.height,
    FixedArray::from_array([0.0, 1.0]),
    FixedArray::from_array([rgb(25, 23, 46), rgb(52, 42, 82)]),
  )
  if ground_y < surface.height {
    surface.fill_rect(0, ground_y, surface.width, surface.height - ground_y, rgb(31, 27, 54))
    surface.fill_rect(0, ground_y, surface.width, 1, rgb(74, 64, 112))
  }
}

///|
/// Nearest-neighbour blit of a rendered frame with alpha blending.
fn creature_blit(
  surface : Surface,
  field : CreatureField,
  x : Int32,
  y : Int32,
  scale : Int32,
) -> Unit {
  let sc = if scale < 1 { 1 } else { scale }
  for sy in 0..<field.height {
    let ty = y + sy * sc
    for sx in 0..<field.width {
      let color = field.rgba[sy * field.width + sx]
      if alpha_of(color) == 0 {
        continue
      }
      for dy in 0..<sc {
        for dx in 0..<sc {
          surface.set_pixel(x + sx * sc + dx, ty + dy, color)
        }
      }
    }
  }
}

///|
/// Soft contact shadow under a sprite box resting on `ground_y`.
fn creature_ground_shadow(
  surface : Surface,
  center_x : Int32,
  ground_y : Int32,
  half_width : Int32,
) -> Unit {
  draw_ellipse(
    surface,
    center_x,
    ground_y,
    half_width,
    2,
    rgba(8, 6, 18, 110),
    true,
  )
}

///|
/// Fixed point with two decimals (loop seconds, loop phase).
fn creature_hundredths(value : Double) -> String {
  let centi = (value * 100.0 + 0.5).to_int()
  (centi / 100).to_string() +
  "." +
  ((centi % 100) / 10).to_string() +
  (centi % 10).to_string()
}

///|
/// Milli-radians as degrees with one decimal.
fn creature_degrees(yaw_milli : Int32) -> String {
  let tenths = @math.floor(yaw_milli.to_double() * 1.8 / 3.141592653589793 + 0.5).to_int()
  (tenths / 10).to_string() + "." + (tenths % 10).to_string()
}

///|
/// Repaint the stage card: the same pose at native scale (2x nearest) and
/// re-rendered at 3x with anti-aliasing, plus frame metrics.
fn creature_paint_stage(
  creature : Creature,
  clip_index : Int32,
  native : CreatureFrame,
  hd : CreatureFrame,
  phase : Double,
  yaw_milli : Int32,
) -> Unit {
  let stage = g_creature_stage
  let ground = 124
  creature_lab_background(stage, ground)
  let bright = rgb(222, 218, 240)
  let dim = rgb(142, 134, 172)
  let accent = rgb(246, 202, 96)
  ignore(draw_text(stage, 8, 6, "01 CREATURE STAGE", dim, 1))
  ignore(draw_text(stage, 8, 17, creature.name, accent, 2))
  let motion = creature.clips[clip_index]
  let line1 = "CLIP " +
    motion.name +
    "  PHASE " +
    creature_hundredths(phase)
  let line2 = "YAW " +
    creature_degrees(yaw_milli) +
    " DEG  LOOP " +
    creature_hundredths(motion.loop_seconds()) +
    " S"
  ignore(draw_text(stage, 312 - text_width(line1, 1), 17, line1, bright, 1))
  ignore(draw_text(stage, 312 - text_width(line2, 1), 27, line2, dim, 1))
  let native_w = native.field.width * 2
  let hd_w = hd.field.width
  let native_x = 72 - native_w / 2
  let hd_x = 208 - hd_w / 2
  creature_ground_shadow(stage, 72, ground + 1, native_w / 3)
  creature_ground_shadow(stage, 208, ground + 1, hd_w / 3)
  creature_blit(stage, native.field, native_x, ground - native.field.height * 2 + 1, 2)
  creature_blit(stage, hd.field, hd_x, ground - hd.field.height + 1, 1)
  ignore(draw_text_centered(stage, 72, ground + 7, "1x NATIVE (2x NEAREST)", dim, 1))
  ignore(draw_text_centered(stage, 208, ground + 7, "3x HD RERENDER + AA", dim, 1))
  let field = native.field
  let metrics = "BODY " +
    field.body_pixels.to_string() +
    "  OUTLINE " +
    field.outline_pixels.to_string() +
    "  AA " +
    field.alias_pixels.to_string() +
    "  ORPHANS " +
    field.orphan_pixels.to_string() +
    "  COLORS " +
    field.unique_colors.to_string()
  let bounds = "BOX " +
    field.width.to_string() +
    "x" +
    field.height.to_string() +
    "  INK " +
    (field.max_x - field.min_x + 1).to_string() +
    "x" +
    (field.max_y - field.min_y + 1).to_string()
  ignore(draw_text(stage, 8, 141, metrics, bright, 1))
  ignore(draw_text(stage, 8, 150, bounds, dim, 1))
  ignore(
    draw_text(stage, 312 - text_width("BONES " + creature.bone_count().to_string(), 1), 150, "BONES " +
      creature.bone_count().to_string(), dim, 1),
  )
}

///|
let g_creature_view_names : FixedArray[String] = FixedArray::from_array([
  "FINAL", "SILHOUETTE", "BONES+Z", "SDF RINGS", "NORMALS", "DEPTH", "LIGHT", "MATERIAL", "TONES", "POST",
])

///|
/// Repaint the pipeline card: ten stage views of the same 1x frame.
fn creature_paint_pipeline(creature : Creature, frame : CreatureFrame, phase : Double) -> Unit {
  let card = g_creature_pipeline
  creature_lab_background(card, card.height)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let title = "02 PIPELINE - " +
    creature.name +
    " - P" +
    creature_hundredths(phase) +
    " - 10 STAGES"
  ignore(draw_text(card, 8, 5, title, dim, 1))
  for view in 0..<CREATURE_VIEW_COUNT {
    let column = view % 5
    let row = view / 5
    let tile_x = 5 + column * 63
    let tile_y = 17 + row * 66
    card.fill_rect(tile_x, tile_y, 61, 51, rgb(20, 18, 36))
    let field = frame.field
    creature_paint_view(
      field,
      frame.ramps,
      view,
      card,
      tile_x + 30 - field.width / 2,
      tile_y + 50 - field.height,
    )
    ignore(
      draw_text_centered(card, tile_x + 30, tile_y + 53, g_creature_view_names[view], bright, 1),
    )
  }
}
