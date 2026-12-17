///|
fn clamp01(t : Double) -> Double {
  if t < 0.0 {
    0.0
  } else if t > 1.0 {
    1.0
  } else {
    t
  }
}

///|
fn build_scene_bg() -> Surface {
  let s = Surface::new(320, 180)
  let horizon = 132
  let stops_t : FixedArray[Double] = FixedArray::from_array([
    0.0, 0.28, 0.55, 0.74, 0.88, 1.0,
  ])
  let stops_c : FixedArray[Int32] = FixedArray::from_array([
    c_ink, c_plum, c_red, c_orange, c_yellow, c_yellow,
  ])
  let mut y = 0
  while y < horizon {
    let t = (y.to_double() + 3.0) / horizon.to_double()
    let mut i = 1
    while i < stops_t.length() - 1 && t > stops_t[i] {
      i += 1
    }
    let t0 = stops_t[i - 1]
    let t1 = stops_t[i]
    let col = mix(stops_c[i - 1], stops_c[i], clamp01((t - t0) / (t1 - t0)))
    s.fill_rect(0, y, 320, 6, col)
    y += 6
  }
  let mut i = 0
  while i < 90 {
    let x = (i * 37 + 11) % 320
    let yy = (i * 19 + 5) % 70
    let pick = hash01(i * 11 + 3)
    let col = if pick < 0.12 {
      c_white
    } else if pick < 0.35 {
      c_ice
    } else if pick < 0.7 {
      c_steel
    } else {
      c_slate
    }
    s.set_pixel(x, yy, col)
    if pick < 0.1 {
      s.set_pixel(x + 1, yy, c_steel)
      s.set_pixel(x - 1, yy, c_steel)
      s.set_pixel(x, yy + 1, c_steel)
      s.set_pixel(x, yy - 1, c_steel)
    }
    i += 1
  }
  draw_circle(s, 252, 114, 34, with_alpha(c_orange, 34), true)
  draw_circle(s, 252, 114, 25, with_alpha(c_yellow, 64), true)
  draw_circle(s, 252, 114, 18, c_yellow, true)
  draw_circle(s, 252, 114, 13, mix(c_yellow, c_white, 0.6), true)
  let hills1 : FixedArray[Int32] = FixedArray::from_array([
    0, 126, 30, 114, 64, 122, 96, 109, 132, 124, 170, 113, 206, 124, 236, 116, 270,
    124, 300, 114, 320, 121, 320, 150, 0, 150,
  ])
  draw_polygon(s, hills1, mix(c_plum, c_ink, 0.4), true)
  let hills2 : FixedArray[Int32] = FixedArray::from_array([
    0, 134, 34, 124, 76, 132, 118, 121, 158, 133, 204, 124, 246, 134, 286, 125, 320,
    132, 320, 154, 0, 154,
  ])
  draw_polygon(s, hills2, mix(c_teal, c_ink, 0.45), true)
  let ground_y = 140
  let ground = mix(c_green, c_ink, 0.72)
  s.fill_rect(0, ground_y, 320, 40, ground)
  let grass = mix(c_green, c_teal, 0.35)
  dither_rect(s, 0, ground_y, 320, 4, grass, 0.5)
  s.fill_rect(0, ground_y + 4, 320, 1, mix(c_teal, c_ink, 0.55))
  let mut k = 0
  while k < 48 {
    let gx = (k * 67 + 23) % 320
    let gy = ground_y + 6 + k * 29 % 28
    let hgt = 1 + k % 2
    let col = if k % 2 == 0 { grass } else { mix(c_lime, c_green, 0.5) }
    draw_line(s, gx, gy, gx, gy - hgt, col)
    k += 1
  }
  let mut fl = 0
  while fl < 14 {
    let fx = (fl * 53 + 17) % 300 + 8
    let fy = 146 + fl * 37 % 26
    s.set_pixel(fx, fy, if fl % 3 == 0 { c_yellow } else { c_white })
    s.set_pixel(fx, fy + 1, c_green)
    fl += 1
  }
  s
}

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
fn copy_surface(src : Surface, dst : Surface) -> Unit {
  for i in 0..<dst.pixels.length() {
    dst.pixels[i] = src.pixels[i]
  }
}

///|
fn render_scene(t : Double) -> Unit {
  copy_surface(g_scene_bg, g_scene)
  let mut i = 0
  while i < 16 {
    let it = i.to_double()
    let fx = 20.0 + (it * 73.0 + @math.sin(t * 0.7 + it) * 14.0) % 280.0
    let fy = 128.0 + @math.sin(t * 1.3 + it * 1.7) * 9.0
    let aa = 70.0 + 120.0 * (0.5 + 0.5 * @math.sin(t * 3.2 + it * 2.1))
    g_scene.set_pixel(fx.to_int(), fy.to_int(), with_alpha(c_lime, aa.to_int()))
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
      g_scene,
      g_anims[2].frames[fi],
      x.to_int(),
      y.to_int(),
      2,
      false,
      false,
    )
    b += 1
  }
  draw_ellipse(g_scene, 56, 155, 23, 5, with_alpha(c_ink, 90), true)
  draw_ellipse(g_scene, 252, 155, 21, 5, with_alpha(c_ink, 90), true)
  draw_ellipse(g_scene, 160, 159, 25, 5, with_alpha(c_ink, 80), true)
  stack_lit_outlined(
    g_scene,
    g_scene_scratch,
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
    g_scene,
    g_scene_scratch,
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
    g_scene,
    g_scene_scratch,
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
      g_scene,
      cx.to_int(),
      cy.to_int(),
      12,
      with_alpha(c_yellow, 28),
      true,
    )
    draw_sprite(
      g_scene,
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
  draw_ellipse(g_scene, sx.to_int(), 157, 15, 4, with_alpha(c_ink, 100), true)
  stack_tilt_outlined(
    g_scene,
    g_scene_scratch,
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
fn build_forge_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.32))
  // faint blueprint grid on the view-sheet side
  let grid = mix(c_ink, c_slate, 0.28)
  let mut x = 10
  while x < 204 {
    draw_line(s, x, 8, x, 123, grid)
    x += 12
  }
  let mut y = 8
  while y < 124 {
    draw_line(s, 10, y, 203, y, grid)
    y += 12
  }
  draw_line(s, 206, 10, 206, 121, mix(c_slate, c_ink, 0.35))
  draw_ellipse(s, 266, 119, 34, 7, mix(c_navy, c_slate, 0.35), false)
  draw_ellipse(s, 266, 124, 40, 5, with_alpha(c_ink, 120), true)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 14, 26, "TOP", label, 1))
  ignore(draw_text(s, 62, 26, "SIDE", label, 1))
  ignore(draw_text(s, 110, 26, "FRONT", label, 1))
  ignore(draw_text(s, 158, 26, "BACK", label, 1))
  ignore(draw_text(s, 244, 26, "CARVED", label, 1))
  s
}

///|
let g_forge : Surface = Surface::new(320, 132)

///|
let g_forge_bg : Surface = build_forge_bg()

///|
let g_rocket_views : FourViews = build_rocket_views()

///|
let g_rocket : SliceStack = build_rocket_carved()

///|
let g_slime_clip : StackClip = build_bounce_slime_clip()

///|
fn render_forge(t : Double) -> Unit {
  copy_surface(g_forge_bg, g_forge)
  draw_sprite(g_forge, g_rocket_views.top, 14, 47, 2, false, false)
  draw_sprite(g_forge, g_rocket_views.side, 62, 38, 2, false, false)
  draw_sprite(g_forge, g_rocket_views.front, 110, 38, 2, false, false)
  draw_sprite(g_forge, g_rocket_views.back, 158, 38, 2, false, false)
  let bob = @math.sin(t * 1.4) * 2.0
  draw_ellipse(g_forge, 266, 121, 24, 5, with_alpha(c_ink, 120), true)
  stack_tilt_outlined(
    g_forge,
    g_forge_scratch,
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
      g_forge.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, 120))
    }
    k += 1
  }
}

///|
let g_scene_scratch : Surface = Surface::new(320, 180)

///|
let g_lab_scratch : Surface = Surface::new(240, 144)

///|
let g_forge_scratch : Surface = Surface::new(320, 132)

///|
fn stack_tilt_outlined(
  target : Surface,
  scratch : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
) -> Unit {
  draw_stack_tilt_outlined(
    target, scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    pitch, roll, c_ink,
  )
}

///|
let g_scene_light : StackLight = { x: 0.65, y: 0.22, z: 0.73, ambient: 0.6, }

///|
/// Lit + outlined stack composite: normals rotate with the model, the light
/// direction is fixed in world space (sunset sun at upper right).
fn stack_lit_outlined(
  target : Surface,
  scratch : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  light : StackLight,
) -> Unit {
  draw_stack_lit_outlined(
    target, scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    light, c_ink,
  )
}

///|
fn build_rig_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.36))
  let grid = mix(c_ink, c_slate, 0.30)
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
  draw_ellipse(s, 160, 116, 58, 10, mix(c_navy, c_steel, 0.35), false)
  draw_ellipse(s, 160, 122, 72, 6, with_alpha(c_ink, 120), true)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 14, 12, "RIG LAB", label, 1))
  ignore(draw_text(s, 230, 12, "6 PARTS", label, 1))
  s
}

///|
let g_rig : Surface = Surface::new(320, 132)

///|
let g_rig_bg : Surface = build_rig_bg()

///|
let g_rig_scratch : Surface = Surface::new(320, 132)

///|
let g_car_rig : Rig = build_car_rig()

///|
/// 05 Rig Lab: a 6-part hierarchical car rig. The whole rig turns on a
/// turntable (`base_yaw`); four wheel sub-stacks spin independently around
/// their own centres (front pair adds a steering wiggle); a roof radar stack
/// is a child of the body at offset_z=6 and yaws independently.
fn render_rig(t : Double) -> Unit {
  copy_surface(g_rig_bg, g_rig)
  let spin = t * 5.2
  let steer = @math.sin(t * 1.4) * 0.28
  g_car_rig.set_yaw(1, -spin + steer)
  g_car_rig.set_yaw(2, -spin + steer)
  g_car_rig.set_yaw(3, -spin)
  g_car_rig.set_yaw(4, -spin)
  g_car_rig.set_yaw(5, t * 2.2)
  let base_yaw = t * 0.42
  draw_ellipse(g_rig, 160, 116, 56, 9, with_alpha(c_ink, 120), true)
  draw_rig_outlined(
    g_rig, g_rig_scratch, g_car_rig, 160.0, 98.0, base_yaw, 0.74, 0.85, 3, c_ink,
  )
  let mut k = 0
  while k < 6 {
    let kt = k.to_double()
    let px = 34.0 + (kt * 53.0 + t * 9.0) % 252.0
    let py = 30.0 + @math.sin(t * 1.3 + kt * 1.7) * 14.0
    if @math.sin(t * 2.4 + kt * 1.9) > 0.4 {
      g_rig.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, 110))
    }
    k += 1
  }
}

///|
fn build_blend_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.38))
  let grid = mix(c_ink, c_slate, 0.28)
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
  draw_line(s, 158, 12, 158, 120, mix(c_slate, c_ink, 0.3))
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 10, "PALETTE REMAP", label, 1))
  ignore(draw_text(s, 176, 10, "BLEND MODES", label, 1))
  let orb_labels = ["AQUA", "EMBER", "MOSS", "ROSE"]
  for i in 0..<4 {
    draw_text_centered(s, 24 + i * 36, 64, orb_labels[i], label, 1)
  }
  let blend_labels = ["NORM", "ADD", "MUL", "SCRN"]
  for i in 0..<4 {
    draw_text_centered(s, 180 + i * 38, 64, blend_labels[i], label, 1)
  }
  s
}

///|
let g_blend : Surface = Surface::new(320, 132)

///|
let g_blend_bg : Surface = build_blend_bg()

///|
let g_blend_layer : Surface = Surface::new(20, 20)

///|
let g_palette_orbs : FixedArray[Sprite2D] = build_palette_orbs()

///|
/// 06 Palette & Blend Lab: left side re-colours one flat-palette orb through
/// `PaletteMap` into four themes; right side composites an identical orange
/// overlay circle over a blue base using NORMAL / ADD / MULTIPLY / SCREEN.
fn render_blend(t : Double) -> Unit {
  copy_surface(g_blend_bg, g_blend)
  for i in 0..<4 {
    let bob = round_int(@math.sin(t * 1.8 + i.to_double()) * 2.0)
    draw_sprite(
      g_blend,
      g_palette_orbs[i],
      8 + i * 36,
      26 + bob,
      2,
      false,
      false,
    )
  }
  let modes = FixedArray::from_array([
    BLEND_NORMAL,
    BLEND_ADD,
    BLEND_MULTIPLY,
    BLEND_SCREEN,
  ])
  let base_col = rgb(70, 130, 205)
  let over_col = rgb(255, 145, 40)
  for i in 0..<4 {
    let cx = 180 + i * 38
    draw_circle(g_blend, cx, 42, 11, base_col, true)
    draw_circle(g_blend, cx - 3, 39, 5, mix(base_col, c_white, 0.22), true)
    g_blend_layer.clear(TRANSPARENT)
    draw_circle(g_blend_layer, 10, 10, 9, over_col, true)
    draw_circle(g_blend_layer, 8, 8, 4, mix(over_col, c_yellow, 0.35), true)
    blit_surface_mode(g_blend, g_blend_layer, cx - 10, 32, modes[i])
  }
}

///|
fn build_pattern_bg() -> Surface {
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
  stroke_rect(s, 12, 32, 80, 80, mix(c_slate, c_steel, 0.25), 1)
  stroke_rect(s, 112, 32, 80, 80, mix(c_slate, c_steel, 0.25), 1)
  s.fill_rect_mode(212, 32, 80, 80, mix(c_ink, c_navy, 0.65), BLEND_NORMAL)
  stroke_rect(s, 212, 32, 80, 80, mix(c_slate, c_steel, 0.25), 1)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 8, "PATTERN LAB", label, 1))
  draw_text_centered(s, 52, 20, "CHECKER", label, 1)
  draw_text_centered(s, 152, 20, "BRICK", label, 1)
  draw_text_centered(s, 252, 20, "SUN RAY", label, 1)
  s
}

///|
let g_pattern : Surface = Surface::new(320, 132)

///|
let g_pattern_bg : Surface = build_pattern_bg()

///|
let g_pattern_brushes : FixedArray[PatternBrush] = build_pattern_brushes()

///|
/// 07 Pattern Lab: an 8x8 checker and a 12x8 brick tile scroll through
/// `fill_pattern`; on the right a rotating sunburst is drawn with
/// `stroke_pattern_line` (thickness 3) using a transparent diagonal-stripe tile.
fn render_pattern(t : Double) -> Unit {
  copy_surface(g_pattern_bg, g_pattern)
  let off_x = round_int(t * 6.0) % 8
  let off_y = round_int(t * 3.0) % 8
  fill_pattern(
    g_pattern,
    g_pattern_brushes[0],
    12,
    32,
    80,
    80,
    off_x,
    0,
    BLEND_NORMAL,
  )
  fill_pattern(
    g_pattern,
    g_pattern_brushes[1],
    112,
    32,
    80,
    80,
    0,
    off_y,
    BLEND_NORMAL,
  )
  let cx = 252
  let cy = 72
  let slider = round_int(t * 5.0) % 8
  let mut i = 0
  while i < 8 {
    let ang = i.to_double() * @math.PI / 4.0 + t * 0.22
    let ex = cx.to_double() + @math.cos(ang) * 31.0
    let ey = cy.to_double() + @math.sin(ang) * 31.0
    stroke_pattern_line(
      g_pattern,
      g_pattern_brushes[2],
      cx,
      cy,
      ex.to_int(),
      ey.to_int(),
      slider,
      0,
      BLEND_NORMAL,
      3,
    )
    i += 1
  }
  draw_circle(g_pattern, cx, cy, 3, c_orange, true)
  g_pattern.set_pixel(cx, cy, c_white)
}

///|
fn paint_snap_scene(s : Surface, t : Double) -> Unit {
  s.clear(mix(c_ink, c_navy, 0.55))
  s.fill_rect(0, 7, 60, 7, mix(c_navy, c_plum, 0.45))
  s.fill_rect(0, 14, 60, 6, mix(c_plum, c_red, 0.45))
  s.fill_rect(0, 20, 60, 6, mix(c_red, c_orange, 0.55))
  let sx = 6 + round_int(t * 9.0) % 46
  draw_circle(s, sx, 11, 7, with_alpha(c_orange, 55), true)
  draw_circle(s, sx, 11, 4, c_yellow, true)
  draw_circle(s, sx - 1, 10, 2, mix(c_yellow, c_white, 0.55), true)
  draw_polygon(
    s,
    [0, 27, 12, 21, 24, 26, 36, 20, 48, 26, 60, 22, 60, 33, 0, 33],
    mix(c_teal, c_ink, 0.55),
    true,
  )
  s.fill_rect(0, 30, 60, 10, mix(c_green, c_ink, 0.68))
  dither_rect(s, 0, 30, 60, 2, mix(c_green, c_teal, 0.35), 0.5)
  let bx = 5 + round_int(t * 11.0) % 50
  let bob = @math.sin(t * 3.2)
  let up = if bob < 0.0 { -bob } else { bob }
  let by = 31 - round_int(up * 8.0)
  draw_ellipse(s, bx, 36, 4, 1, with_alpha(c_ink, 110), true)
  draw_circle(s, bx, by, 3, c_cyan, true)
  draw_circle(s, bx - 1, by - 1, 1, c_ice, true)
  s.set_pixel(bx + 1, by, c_ink)
  let mut k = 0
  while k < 4 {
    let fx = 6 + k * 13
    let fy = 34 + k % 2
    s.set_pixel(fx, fy, if k % 2 == 0 { c_yellow } else { c_white })
    s.set_pixel(fx, fy + 1, c_green)
    k += 1
  }
}

///|
fn build_snapshot_bg() -> Surface {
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
  s.fill_rect(12, 28, 132, 92, mix(c_ink, c_navy, 0.65))
  s.fill_rect(176, 28, 132, 92, mix(c_ink, c_navy, 0.65))
  stroke_rect(s, 12, 28, 132, 92, mix(c_slate, c_steel, 0.25), 1)
  stroke_rect(s, 176, 28, 132, 92, mix(c_slate, c_steel, 0.25), 1)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 4, "SNAPSHOT LAB", label, 1))
  draw_text_centered(s, 78, 16, "LIVE", label, 1)
  draw_text_centered(s, 242, 16, "RESTORED RLE", label, 1)
  s
}

///|
let g_snapshot : Surface = Surface::new(320, 132)

///|
let g_snapshot_bg : Surface = build_snapshot_bg()

///|
let g_snap_live : Surface = Surface::new(60, 40)

///|
let g_snap_restored : Surface = Surface::new(60, 40)

///|
/// 08 Snapshot Lab: every 0.75 s boundary the live 60x40 canvas is snapshotted,
/// RLE-encoded, decoded and restored into a second surface. The right pane
/// therefore lags the live left pane and shows the round-trip result; the
/// bottom line reports token count and MATCH/DIFF status.
fn render_snapshot(t : Double) -> Unit {
  copy_surface(g_snapshot_bg, g_snapshot)
  let capture_time = @math.floor(t / 0.75) * 0.75
  paint_snap_scene(g_snap_live, capture_time)
  let snap = snapshot_surface(g_snap_live)
  let tokens = encode_snapshot(snap)
  let round = match decode_snapshot(tokens) {
    Some(d) => d
    None => snap
  }
  let restored_ok = restore_snapshot(round, g_snap_restored)
  let match_ok = restored_ok &&
    snapshot_equal(snap, snapshot_surface(g_snap_restored))
  paint_snap_scene(g_snap_live, t)
  let live_sprite = Sprite2D::from_surface(g_snap_live)
  let saved_sprite = Sprite2D::from_surface(g_snap_restored)
  draw_sprite(g_snapshot, live_sprite, 18, 34, 2, false, false)
  draw_sprite(g_snapshot, saved_sprite, 182, 34, 2, false, false)
  let label = mix(c_steel, c_slate, 0.25)
  let status = if match_ok { "MATCH" } else { "DIFF" }
  ignore(
    draw_text(
      g_snapshot,
      12,
      121,
      "RLE " + tokens.length().to_string() + " TOKENS  ROUNDTRIP " + status,
      label,
      1,
    ),
  )
}
