///|
/// 01 Scene Lab: sunset diorama with animated tokens and slice-stack props.
pub fn labs_draw_scene(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_scene_bg, surface)
  let mut i = 0
  while i < 16 {
    let it = i.to_double()
    let fx = 20.0 + (it * 73.0 + @math.sin(t * 0.7 + it) * 14.0) % 280.0
    let fy = 128.0 + @math.sin(t * 1.3 + it * 1.7) * 9.0
    let aa = 70.0 + 120.0 * (0.5 + 0.5 * @math.sin(t * 3.2 + it * 2.1))
    surface.set_pixel(fx.to_int(), fy.to_int(), with_alpha(c_lime, aa.to_int()))
    i += 1
  }
  let moth_durs = g_anims[2].durations
  let mut b = 0
  while b < 3 {
    let bt = b.to_double()
    let fi = frame_at(t + bt * 0.5, moth_durs, LOOP_LOOP)
    let x = (bt * 90.0 + t * 15.0) % 360.0 - 20.0
    let y = 24.0 + bt * 13.0 + @math.sin(t * 1.6 + bt * 1.9) * 6.0
    draw_sprite(
      surface,
      g_anims[2].frames[fi],
      x.to_int(),
      y.to_int(),
      2,
      false,
      false,
    )
    b += 1
  }
  draw_ellipse(surface, 56, 155, 23, 5, with_alpha(c_ink, 90), true)
  draw_ellipse(surface, 252, 155, 21, 5, with_alpha(c_ink, 90), true)
  draw_ellipse(surface, 160, 159, 25, 5, with_alpha(c_ink, 80), true)
  stack_lit_outlined(
    surface,
    context.scene_scratch,
    g_tree,
    56.0,
    154.0,
    t * 0.55,
    0.72,
    1.0,
    2,
    1.0,
    t * 1.6,
    g_scene_light,
  )
  stack_lit_outlined(
    surface,
    context.scene_scratch,
    g_mushroom,
    250.0,
    154.0,
    1.0 - t * 0.4,
    0.72,
    1.0,
    2,
    0.25,
    t * 1.2 + 1.0,
    g_scene_light,
  )
  let bob = @math.sin(t * 1.2) * 4.0
  stack_tilt_outlined(
    surface,
    context.scene_scratch,
    g_gem,
    160.0,
    118.0 - bob,
    t * 0.9,
    0.78,
    1.0,
    2,
    0.0,
    0.0,
    @math.sin(t * 0.7) * 0.16,
    @math.cos(t * 0.5) * 0.14,
  )
  let coin_durs = g_anims[1].durations
  let mut c = 0
  while c < 3 {
    let ct = c.to_double()
    let ci = frame_at(t + ct * 0.27, coin_durs, LOOP_LOOP)
    let cx = 84.0 + ct * 22.0
    let cy = 94.0 - (c % 2).to_double() * 10.0 + @math.sin(t * 2.1 + ct) * 3.0
    draw_circle(
      surface,
      cx.to_int(),
      cy.to_int(),
      12,
      with_alpha(c_yellow, 28),
      true,
    )
    draw_sprite(
      surface,
      g_anims[1].frames[ci],
      cx.to_int() - 12,
      cy.to_int() - 12,
      2,
      false,
      false,
    )
    c += 1
  }
  let slime = g_slime_clip.frame_at(t)
  let sin_hop = @math.sin(t * 2.25)
  let hop = if sin_hop >= 0.0 { sin_hop * 6.0 } else { -sin_hop * 6.0 }
  let sx = 114.0 + @math.sin(t * 0.6) * 7.0
  draw_ellipse(surface, sx.to_int(), 157, 15, 4, with_alpha(c_ink, 100), true)
  stack_tilt_outlined(
    surface,
    context.scene_scratch,
    slime,
    sx,
    151.0 - hop,
    0.15 + @math.sin(t * 0.6) * 0.55,
    0.72,
    1.0,
    2,
    0.35,
    t * 1.8,
    sin_hop * 0.20,
    @math.sin(t * 1.1) * 0.16,
  )
}

///|
/// 02 Slice Lab: layered gem reveal and orbiting motes.
pub fn labs_draw_slice_lab(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_lab_bg, surface)
  let spread = 0.5 + 0.5 * @math.sin(t * 0.9)
  let spacing = 0.85 + 0.5 * spread
  let yaw = t * 0.62
  draw_ellipse(surface, 120, 134, 48, 7, with_alpha(c_ink, 140), true)
  let reveal = if t < 1.8 { 30.0 * (t / 1.8) } else { 30.0 }
  context.lab_scratch.clear(TRANSPARENT)
  draw_stack_reveal(
    context.lab_scratch,
    g_gem,
    120.0,
    120.0,
    yaw,
    0.75,
    spacing,
    2,
    0.0,
    0.0,
    reveal,
    2.5,
  )
  outline_surface(context.lab_scratch, c_ink)
  blit_surface(surface, context.lab_scratch)
  let mut z = 0
  while z < g_gem.count {
    let tz = z.to_double() / (g_gem.count - 1).to_double()
    let yy = 130 - z * 3
    surface.fill_rect(224, yy, 7, 2, mix(c_blue, c_ice, tz))
    z += 1
  }
  draw_line(surface, 221, 54, 221, 132, mix(c_slate, c_ink, 0.35))
  let mut k = 0
  while k < 10 {
    let kt = k.to_double()
    let ang = kt * 0.63 + t * 0.4
    let rad = 46.0 + @math.sin(t * 1.3 + kt) * 6.0
    let px = 120.0 + @math.cos(ang) * rad
    let py = 84.0 + @math.sin(ang) * rad * 0.55
    let blink = @math.sin(t * 3.0 + kt * 1.7)
    if blink > 0.2 {
      let a = 80 + (blink * 160.0).to_int()
      surface.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, a))
      surface.set_pixel(px.to_int() + 1, py.to_int(), with_alpha(c_ice, a / 2))
    }
    k += 1
  }
}

///|
/// 03 Token Lab: three looping sprite tokens with phase meters.
pub fn labs_draw_tokens(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_tokens_bg, surface)
  let mut i = 0
  while i < 3 {
    let anim = g_anims[i]
    let cell_x = i * 80
    let cx = cell_x + 40
    let offset = i.to_double() * 0.37
    let fi = frame_at(t + offset, anim.durations, LOOP_LOOP)
    let frame = anim.frames[fi]
    let bob = round_int(@math.sin(t * 2.0 + i.to_double()) * 2.0)
    let sw = frame.width * 3
    let sh = frame.height * 3
    let dx = cx - sw / 2
    let dy = 8 + bob + (46 - sh) / 2
    draw_ellipse(surface, cx, 52, 14, 3, with_alpha(c_ink, 110), true)
    draw_sprite(surface, frame, dx, dy, 3, false, false)
    let mut total = 0.0
    for j in 0..<anim.durations.length() {
      total += anim.durations[j]
    }
    let mut phase = (t + offset) % total
    if phase < 0.0 {
      phase += total
    }
    surface.fill_rect(cell_x + 12, 60, 56, 4, mix(c_ink, c_dark, 0.5))
    let wfill = round_int(56.0 * phase / total)
    let accent = if i == 0 {
      c_cyan
    } else if i == 1 {
      c_yellow
    } else {
      c_orange
    }
    surface.fill_rect(cell_x + 12, 60, wfill, 4, accent)
    let mut acc = 0.0
    for j in 0..<(anim.durations.length() - 1) {
      acc += anim.durations[j]
      let tx = cell_x + 12 + round_int(56.0 * acc / total)
      surface.fill_rect(tx, 59, 1, 6, c_ink)
    }
    i += 1
  }
}

///|
/// 04 Forge Lab: four orthographic rocket views and a tilted carved stack.
pub fn labs_draw_forge(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_forge_bg, surface)
  draw_sprite(surface, g_rocket_views.top, 14, 47, 2, false, false)
  draw_sprite(surface, g_rocket_views.side, 62, 38, 2, false, false)
  draw_sprite(surface, g_rocket_views.front, 110, 38, 2, false, false)
  draw_sprite(surface, g_rocket_views.back, 158, 38, 2, false, false)
  let bob = @math.sin(t * 1.4) * 2.0
  draw_ellipse(surface, 266, 121, 24, 5, with_alpha(c_ink, 120), true)
  stack_tilt_outlined(
    surface,
    context.forge_scratch,
    g_rocket,
    266.0,
    115.0 - bob,
    t * 0.85,
    0.75,
    0.9,
    2,
    0.0,
    0.0,
    @math.sin(t * 1.3) * 0.13,
    @math.sin(t * 0.8 + 0.7) * 0.12,
  )
  let mut k = 0
  while k < 6 {
    let kt = k.to_double()
    let px = 246.0 + @math.sin(t * 0.9 + kt) * 28.0
    let py = 78.0 + @math.cos(t * 1.1 + kt * 1.7) * 18.0
    if @math.sin(t * 2.6 + kt * 2.1) > 0.3 {
      surface.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, 120))
    }
    k += 1
  }
}

///|
/// 05 Rig Lab: hierarchical car rig with independently spinning wheels.
pub fn labs_draw_rig(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_rig_bg, surface)
  let spin = t * 5.2
  let steer = @math.sin(t * 1.4) * 0.28
  car_wheel_animate(context.car_rig.parts[1].stack, -spin)
  context.car_rig.set_yaw(1, steer)
  context.car_rig.set_yaw(2, steer)
  context.car_rig.set_yaw(3, 0.0)
  context.car_rig.set_yaw(4, 0.0)
  context.car_rig.set_yaw(5, t * 2.2)
  let base_yaw = t * 0.42
  draw_ellipse(surface, 160, 116, 56, 9, with_alpha(c_ink, 120), true)
  draw_rig_outlined(
    surface,
    context.rig_scratch,
    context.car_rig,
    160.0,
    98.0,
    base_yaw,
    0.74,
    0.85,
    3,
    c_ink,
  )
  let mut k = 0
  while k < 6 {
    let kt = k.to_double()
    let px = 34.0 + (kt * 53.0 + t * 9.0) % 252.0
    let py = 30.0 + @math.sin(t * 1.3 + kt * 1.7) * 14.0
    if @math.sin(t * 2.4 + kt * 1.9) > 0.4 {
      surface.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, 110))
    }
    k += 1
  }
}

///|
fn labs_draw_timeline_track(
  surface : Surface,
  timeline : Timeline,
  idx : Int32,
  y0 : Int32,
  fill_a : Int32,
  fill_b : Int32,
) -> Unit {
  let x0 = 12
  let w = 144
  let h = 12
  let tr = timeline.tracks[idx]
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
    surface.fill_rect(sx, y0 + 1, cell_w, h - 2, col)
    let mut has_event = false
    for j in 0..<tr.events.length() {
      if tr.events[j].frame == i {
        has_event = true
      }
    }
    if has_event {
      let mx = sx + cell_w / 2
      surface.fill_rect(mx - 1, y0 + 3, 3, 2, c_ice)
      surface.fill_rect(mx, y0 + 2, 1, 4, c_ice)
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
      surface.fill_rect(clamped, y0 - 1, 1, h + 2, c_white)
    }
    cur_x += seg_w
    frame_start += tr.durations[i]
  }
}

///|
/// 09 Animation Lab: stateful timeline tracks and sprite crossfade.
pub fn labs_draw_timeline(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  context.timeline_state.advance_to(context.timeline, t)
  copy_surface(g_timeline_bg, surface)
  labs_draw_timeline_track(surface, context.timeline, 0, 40, c_teal, c_cyan)
  labs_draw_timeline_track(surface, context.timeline, 1, 68, c_plum, c_red)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(surface, 12, 86, "EVENT " + context.anim_log.last, c_ice, 1))
  ignore(
    draw_text(
      surface,
      12,
      98,
      "CALLBACKS " + context.anim_log.count.to_string(),
      label,
      1,
    ),
  )
  ignore(
    draw_text(
      surface,
      12,
      110,
      "SLIME " +
      context.timeline.index(0).to_string() +
      "  SPARK " +
      context.timeline.index(1).to_string(),
      label,
      1,
    ),
  )
  let w = 0.5 + 0.5 * @math.sin(t * 1.1)
  blend_sprites_into(
    context.anim_blend_orb,
    g_palette_orbs[0],
    g_palette_orbs[1],
    w,
  )
  draw_sprite(surface, context.anim_blend_orb, 220, 42, 3, false, false)
  surface.fill_rect(200, 98, 88, 6, mix(c_ink, c_slate, 0.3))
  let fw = round_int(w * 88.0)
  if fw > 0 {
    surface.fill_rect(200, 99, fw, 4, mix(c_cyan, c_orange, w))
  }
  stroke_rect(surface, 200, 98, 88, 6, mix(c_slate, c_ink, 0.2), 1)
  let wp = round_int(w * 100.0)
  draw_text_centered(surface, 244, 110, "W " + wp.to_string() + "%", label, 1)
}
