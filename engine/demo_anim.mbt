///|
fn build_demo_timeline(anim_log : LabAnimLog) -> Timeline {
  let tl = Timeline::new()
  ignore(
    tl.add_track(
      AnimTrack::new(
        "slime",
        FixedArray::from_array([0.22, 0.09, 0.16, 0.11]),
        LOOP_LOOP,
        FixedArray::from_array([
          FrameEvent::new(0, "JUMP", 0),
          FrameEvent::new(1, "LAND", 1),
          FrameEvent::new(2, "BLINK", 2),
        ]),
      ),
    ),
  )
  ignore(
    tl.add_track(
      AnimTrack::new(
        "spark",
        FixedArray::from_array([0.30, 0.20, 0.25]),
        LOOP_PINGPONG,
        FixedArray::from_array([
          FrameEvent::new(1, "SPARK", 10),
          FrameEvent::new(2, "FADE", 20),
        ]),
      ),
    ),
  )
  tl.on_event((track, name, value) => {
    ignore(track)
    ignore(value)
    anim_log.push(name)
  })
  tl
}

///|
fn build_anim_lab_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.38))
  let grid = mix(c_ink, c_slate, 0.26)
  let mut x = 10
  while x < 312 {
    draw_line(s, x, 8, x, 124, grid)
    x += 12
  }
  let mut y = 8
  while y < 128 {
    draw_line(s, 10, y, 310, y, grid)
    y += 12
  }
  draw_line(s, 168, 12, 168, 120, mix(c_slate, c_ink, 0.3))
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 4, "ANIMATION LAB", label, 1))
  ignore(draw_text(s, 12, 18, "TIMELINE TRACKS", label, 1))
  ignore(draw_text(s, 180, 18, "SPRITE BLEND", label, 1))
  ignore(draw_text(s, 12, 30, "SLIME", label, 1))
  ignore(draw_text(s, 12, 58, "SPARK", label, 1))
  ignore(draw_text(s, 180, 30, "AQUA > EMBER", label, 1))
  stroke_rect(s, 216, 38, 56, 56, mix(c_slate, c_ink, 0.35), 1)
  s
}

///|
let g_timeline : Surface = Surface::new(320, 132)

///|
let g_timeline_bg : Surface = build_anim_lab_bg()

///|
fn render_timeline(t : Double) -> Unit {
  labs_draw_timeline(g_timeline, LabParams::default(), t, g_lab_render_context)
}
