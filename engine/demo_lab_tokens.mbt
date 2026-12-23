///|
fn build_lab_bg() -> Surface {
  let s = Surface::new(240, 144)
  let base = mix(c_ink, c_navy, 0.30)
  s.clear(base)
  let grid = mix(c_ink, c_slate, 0.30)
  let mut x = 12
  while x < 240 {
    draw_line(s, x, 0, x, 143, grid)
    x += 12
  }
  let mut y = 12
  while y < 144 {
    draw_line(s, 0, y, 239, y, grid)
    y += 12
  }
  let mut gx = 12
  while gx < 240 {
    let mut gy = 12
    while gy < 144 {
      s.set_pixel(gx, gy, mix(c_slate, c_steel, 0.5))
      gy += 24
    }
    gx += 24
  }
  draw_ellipse(s, 120, 128, 62, 9, mix(c_navy, c_steel, 0.35), false)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 4, "SLICE LAB", label, 1))
  ignore(draw_text(s, 208, 42, "26", label, 1))
  s
}

///|
fn build_tokens_bg() -> Surface {
  let s = Surface::new(240, 72)
  s.clear(mix(c_ink, c_navy, 0.25))
  s.fill_rect(0, 0, 240, 2, mix(c_cyan, c_ink, 0.55))
  let mut x = 80
  while x < 240 {
    let mut y = 6
    while y < 58 {
      s.set_pixel(x, y, mix(c_slate, c_ink, 0.4))
      y += 3
    }
    x += 80
  }
  let label = mix(c_slate, c_steel, 0.35)
  draw_text_centered(s, 40, 65, "SLIME", label, 1)
  draw_text_centered(s, 120, 65, "COIN", label, 1)
  draw_text_centered(s, 200, 65, "MOTH", label, 1)
  s
}

///|
/// Demo state (built once at module start).
let g_scene : Surface = Surface::new(320, 180)

///|
let g_lab : Surface = Surface::new(240, 144)

///|
let g_tokens : Surface = Surface::new(240, 72)

///|
let g_scene_bg : Surface = build_scene_bg()

///|
let g_lab_bg : Surface = build_lab_bg()

///|
let g_tokens_bg : Surface = build_tokens_bg()

///|
let g_gem : SliceStack = build_gem()

///|
let g_tree : SliceStack = build_tree()

///|
let g_mushroom : SliceStack = build_mushroom()

///|
let g_anims : FixedArray[SpriteFrames] = build_token_anims()

///|
fn render_lab(t : Double) -> Unit {
  copy_surface(g_lab_bg, g_lab)
  let spread = 0.5 + 0.5 * @math.sin(t * 0.9)
  let spacing = 0.85 + 0.5 * spread
  let yaw = t * 0.62
  draw_ellipse(g_lab, 120, 134, 48, 7, with_alpha(c_ink, 140), true)
  let reveal = if t < 1.8 { 30.0 * (t / 1.8) } else { 30.0 }
  g_lab_scratch.clear(TRANSPARENT)
  draw_stack_reveal(
    g_lab_scratch, g_gem, 120.0, 120.0, yaw, 0.75, spacing, 2, 0.0, 0.0, reveal,
    2.5,
  )
  outline_surface(g_lab_scratch, c_ink)
  blit_surface(g_lab, g_lab_scratch)
  let mut z = 0
  while z < g_gem.count {
    let tz = z.to_double() / (g_gem.count - 1).to_double()
    let yy = 130 - z * 3
    g_lab.fill_rect(224, yy, 7, 2, mix(c_blue, c_ice, tz))
    z += 1
  }
  draw_line(g_lab, 221, 54, 221, 132, mix(c_slate, c_ink, 0.35))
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
      g_lab.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, a))
      g_lab.set_pixel(px.to_int() + 1, py.to_int(), with_alpha(c_ice, a / 2))
    }
    k += 1
  }
}

///|
fn render_tokens(t : Double) -> Unit {
  copy_surface(g_tokens_bg, g_tokens)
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
    draw_ellipse(g_tokens, cx, 52, 14, 3, with_alpha(c_ink, 110), true)
    draw_sprite(g_tokens, frame, dx, dy, 3, false, false)
    let mut total = 0.0
    for j in 0..<anim.durations.length() {
      total += anim.durations[j]
    }
    let mut phase = (t + offset) % total
    if phase < 0.0 {
      phase += total
    }
    g_tokens.fill_rect(cell_x + 12, 60, 56, 4, mix(c_ink, c_dark, 0.5))
    let wfill = round_int(56.0 * phase / total)
    let accent = if i == 0 {
      c_cyan
    } else if i == 1 {
      c_yellow
    } else {
      c_orange
    }
    g_tokens.fill_rect(cell_x + 12, 60, wfill, 4, accent)
    let mut acc = 0.0
    for j in 0..<(anim.durations.length() - 1) {
      acc += anim.durations[j]
      let tx = cell_x + 12 + round_int(56.0 * acc / total)
      g_tokens.fill_rect(tx, 59, 1, 6, c_ink)
    }
    i += 1
  }
}

///|
