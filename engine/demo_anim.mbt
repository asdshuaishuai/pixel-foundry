///|
/// Tiny readout updated by the timeline event callback (last event name and
/// how many callbacks fired).
priv struct DemoAnimLog {
  mut last : String
  mut count : Int32
}

///|
fn DemoAnimLog::new() -> DemoAnimLog {
  { last: "READY", count: 0, }
}

///|
fn DemoAnimLog::push(self : DemoAnimLog, name : String) -> Unit {
  self.last = name
  self.count += 1
}

///|
let g_anim_log : DemoAnimLog = DemoAnimLog::new()

///|
fn build_demo_timeline() -> Timeline {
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
    g_anim_log.push(name)
  })
  tl
}

///|
let g_timeline_demo : Timeline = build_demo_timeline()

///|
/// Stateful adapter: the demo is driven by absolute rAF timestamps, while the
/// timeline is stateful, so feed it clamped per-frame deltas.
priv struct TimelineAnimState {
  mut last_t : Double
}

///|
let g_timeline_state : TimelineAnimState = { last_t: -1.0, }

///|
fn TimelineAnimState::advance_to(self : TimelineAnimState, t : Double) -> Unit {
  if self.last_t < 0.0 || t < self.last_t {
    self.last_t = t
    return
  }
  let mut dt = t - self.last_t
  if dt > 0.05 {
    dt = 0.05
  }
  if dt > 0.0 {
    g_timeline_demo.advance(dt)
    self.last_t = t
  }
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
let g_anim_blend_orb : Sprite2D = Sprite2D::new(16, 16)

///|
/// Draw one track as duration-proportional frame cells with a live playhead
/// and event markers (ice dots on frames that carry `FrameEvent`s).
fn draw_demo_track(
  idx : Int32,
  y0 : Int32,
  fill_a : Int32,
  fill_b : Int32,
) -> Unit {
  let x0 = 12
  let w = 144
  let h = 12
  let tr = g_timeline_demo.tracks[idx]
  let n = tr.durations.length()
  if n == 0 {
    return
  }
  let mut total = 0.0
  for i in 0..<n {
    total += tr.durations[i]
  }
  if total <= 0.0 {
    return
  }
  let mut cur_x = x0.to_double()
  let mut frame_start = 0.0
  for i in 0..<n {
    let seg_w = tr.durations[i] / total * w.to_double()
    let sx = round_int(cur_x)
    let ex = round_int(cur_x + seg_w)
    let cell_w = if ex - sx > 1 { ex - sx - 1 } else { 1 }
    let base = if i % 2 == 0 { fill_a } else { fill_b }
    let active = i == tr.index
    let col = if active {
      mix(base, c_yellow, 0.42)
    } else {
      mix(base, c_ink, 0.48)
    }
    g_timeline.fill_rect(sx, y0 + 1, cell_w, h - 2, col)
    let mut has_event = false
    for j in 0..<tr.events.length() {
      if tr.events[j].frame == i {
        has_event = true
      }
    }
    if has_event {
      let mx = sx + cell_w / 2
      g_timeline.fill_rect(mx - 1, y0 + 3, 3, 2, c_ice)
      g_timeline.fill_rect(mx, y0 + 2, 1, 4, c_ice)
    }
    if active {
      let px = round_int(
        x0.to_double() + (frame_start + tr.frame_time) / total * w.to_double(),
      )
      let clamped = if px < x0 {
        x0
      } else if px >= x0 + w {
        x0 + w - 1
      } else {
        px
      }
      g_timeline.fill_rect(clamped, y0 - 1, 1, h + 2, c_white)
    }
    cur_x += seg_w
    frame_start += tr.durations[i]
  }
}

///|
/// 09 Animation Lab: two live timeline tracks (loop + pingpong) with frame
/// event markers, callback-driven readout, and an alpha-aware sprite crossfade
/// between the AQUA and EMBER orbs (`blend_sprites`).
fn render_timeline(t : Double) -> Unit {
  g_timeline_state.advance_to(t)
  copy_surface(g_timeline_bg, g_timeline)
  draw_demo_track(0, 40, c_teal, c_cyan)
  draw_demo_track(1, 68, c_plum, c_red)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(g_timeline, 12, 86, "EVENT " + g_anim_log.last, c_ice, 1))
  ignore(
    draw_text(
      g_timeline,
      12,
      98,
      "CALLBACKS " + g_anim_log.count.to_string(),
      label,
      1,
    ),
  )
  ignore(
    draw_text(
      g_timeline,
      12,
      110,
      "SLIME " +
      g_timeline_demo.index(0).to_string() +
      "  SPARK " +
      g_timeline_demo.index(1).to_string(),
      label,
      1,
    ),
  )
  let w = 0.5 + 0.5 * @math.sin(t * 1.1)
  blend_sprites_into(g_anim_blend_orb, g_palette_orbs[0], g_palette_orbs[1], w)
  draw_sprite(g_timeline, g_anim_blend_orb, 220, 42, 3, false, false)
  g_timeline.fill_rect(200, 98, 88, 6, mix(c_ink, c_slate, 0.3))
  let fw = round_int(w * 88.0)
  if fw > 0 {
    g_timeline.fill_rect(200, 99, fw, 4, mix(c_cyan, c_orange, w))
  }
  stroke_rect(g_timeline, 200, 98, 88, 6, mix(c_slate, c_ink, 0.2), 1)
  let wp = round_int(w * 100.0)
  draw_text_centered(
    g_timeline,
    244,
    110,
    "W " + wp.to_string() + "%",
    label,
    1,
  )
}
