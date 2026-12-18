///|
fn dsl_eval_tick(expr : DslExpr, time : Double) -> Double {
  dsl_eval(expr, time, @math.floor(time * 60.0))
}


///|
fn dsl_alpha_value(expr : DslExpr, time : Double) -> Int32 {
  let v = @math.floor(dsl_eval_tick(expr, time) + 0.5).to_int()
  if v < 0 {
    0
  } else if v > 255 {
    255
  } else {
    v
  }
}

///|
fn dsl_scene_color(scene : DslScene, cref : String, fallback : Int32) -> Int32 {
  if cref == "" {
    return fallback
  }
  let chars = cref.to_array()
  if chars.length() > 0 && chars[0].to_int() == 35 {
    return dsl_parse_hex_string(cref)
  }
  for i in 0..<scene.colors.length() {
    if scene.colors[i].key == cref {
      return scene.colors[i].color
    }
  }
  fallback
}

///|
fn dsl_entity_frame_count(e : DslCompiledEntity) -> Int32 {
  match e.sprite_frames {
    Some(frames) => frames.length()
    None => match e.model_frames {
      Some(frames) => frames.length()
      None => 0
    }
  }
}

///|
fn dsl_entity_frame_index(e : DslCompiledEntity, time : Double) -> Int32 {
  let n = dsl_entity_frame_count(e)
  if n <= 1 {
    0
  } else if e.durations.length() == 0 {
    0
  } else {
    frame_at(time, e.durations, e.loop_mode)
  }
}

///|
/// Currently active frame-event name for the scene at absolute time `time`.
/// Closed-form and stateless: frames are sampled with `frame_at`, events on the
/// current frame are returned (last matching event wins for a track).
fn dsl_scene_active_event(scene : DslScene, time : Double) -> String {
  let mut result = ""
  for i in 0..<scene.tracks.length() {
    let tr = scene.tracks[i]
    let e = scene.entities[tr.entity_index]
    let fi = dsl_entity_frame_index(e, time)
    for j in 0..<tr.events.length() {
      if tr.events[j].frame == fi {
        result = tr.events[j].name
      }
    }
  }
  result
}

///|
fn dsl_draw_pattern(
  scene : DslScene,
  op : DslBackdropOp,
  lt : Double,
  col : Int32,
  col2 : Int32,
  alpha : Int32,
) -> Unit {
  let surf = scene.surface
  let x = round_int(dsl_eval_tick(op.x, lt))
  let y = round_int(dsl_eval_tick(op.y, lt))
  let w = round_int(dsl_eval_tick(op.w, lt))
  let h = round_int(dsl_eval_tick(op.h, lt))
  if w <= 0 || h <= 0 {
    return
  }
  let off = round_int(dsl_eval_tick(op.speed, lt))
  let tile = if op.scale > 1 { op.scale } else { 8 }
  let half = if tile / 2 < 1 { 1 } else { tile / 2 }
  let brick_w = tile + half
  let x0 = if x < 0 { 0 } else { x }
  let y0 = if y < 0 { 0 } else { y }
  let x1 = if x + w > surf.width { surf.width } else { x + w }
  let y1 = if y + h > surf.height { surf.height } else { y + h }
  let mut yy = y0
  while yy < y1 {
    let mut xx = x0
    while xx < x1 {
      let mut use_second = false
      if op.style == PATTERN_CHECKER {
        let tx = ((xx - x + off) / tile) % 2
        let ty = (yy - y) / tile % 2
        use_second = ((tx + ty) % 2) == 0
      } else if op.style == PATTERN_STRIPES {
        let phase = (xx - x + off + yy - y) % tile
        let p2 = if phase < 0 { phase + tile } else { phase }
        use_second = p2 < half
      } else {
        let row = (yy - y) / tile
        let lx = xx - x + off + (if row % 2 == 1 { half } else { 0 })
        let lx_mod = lx % brick_w
        let lw = if lx_mod < 0 { lx_mod + brick_w } else { lx_mod }
        if (yy - y) % tile == 0 || lw == 0 {
          use_second = true
        }
      }
      let c = if use_second { col2 } else { col }
      if alpha >= 255 {
        surf.set_pixel(xx, yy, c)
      } else if alpha > 0 {
        surf.set_pixel(xx, yy, with_alpha(c, alpha))
      }
      xx += 1
    }
    yy += 1
  }
}

///|
fn dsl_render_backdrop(
  scene : DslScene,
  op : DslBackdropOp,
  time : Double,
  active_event : String,
) -> Unit {
  let lt = time * op.parallax
  let surf = scene.surface
  let col = dsl_scene_color(scene, op.color, rgb(255, 255, 255))
  let col2 = dsl_scene_color(scene, op.color2, col)
  let alpha = dsl_alpha_value(op.alpha, lt)
  if op.kind == BD_GRADIENT {
    let mut x = round_int(dsl_eval_tick(op.x, lt))
    let mut y = round_int(dsl_eval_tick(op.y, lt))
    let mut w = round_int(dsl_eval_tick(op.w, lt))
    let mut h = round_int(dsl_eval_tick(op.h, lt))
    if w <= 0 {
      x = 0
      w = surf.width
    }
    if h <= 0 {
      y = 0
      h = surf.height
    }
    if w <= 0 || h <= 0 {
      return
    }
    let stops : Array[Int32] = []
    if op.colors.length() > 0 {
      for i in 0..<op.colors.length() {
        stops.push(dsl_scene_color(scene, op.colors[i], col))
      }
    } else {
      stops.push(col)
      stops.push(col2)
    }
    let stop_n = stops.length()
    for yy in 0..<h {
      let t = if h > 1 { yy.to_double() / (h - 1).to_double() } else { 0.0 }
      let c = if stop_n <= 1 {
        stops[0]
      } else {
        let pos = t * (stop_n - 1).to_double()
        let idx = @math.floor(pos).to_int()
        let i0 = if idx < 0 { 0 } else if idx >= stop_n - 1 { stop_n - 2 } else { idx }
        let local = pos - i0.to_double()
        let tt = if local < 0.0 { 0.0 } else if local > 1.0 { 1.0 } else { local }
        mix(stops[i0], stops[i0 + 1], tt)
      }
      surf.fill_rect(x, y + yy, w, 1, with_alpha(c, alpha))
    }
  } else if op.kind == BD_STARS {
    let count = if op.count <= 0 { 48 } else { op.count }
    let seed = op.seed
    let mut ymax = dsl_eval_tick(op.h, lt)
    if ymax <= 0.0 {
      ymax = surf.height.to_double() * 0.4
    }
    let speed = dsl_eval_tick(op.speed, lt)
    let mut i = 0
    while i < count {
      let hx = showcase_hash(i, seed, 1)
      let hy = showcase_hash(i, seed + 7, 2)
      let hr = showcase_hash(i, seed + 13, 3)
      let wf = surf.width.to_double()
      let raw = hx * wf + lt * speed
      let wrapped = raw - @math.floor(raw / wf) * wf
      let px = round_int(wrapped)
      let py = round_int(hy * ymax)
      if px >= 0 && px < surf.width && py >= 0 && py < surf.height {
        let tw = 0.5 + 0.5 * @math.sin(lt * 2.2 + i.to_double() * 1.3)
        let a = round_int((60.0 + 195.0 * tw) * alpha.to_double() / 255.0)
        let c = if hr > 0.85 { mix(col, rgb(255, 255, 255), 0.6) } else { col }
        surf.set_pixel(px, py, with_alpha(c, a))
      }
      i += 1
    }
  } else if op.kind == BD_GLOW {
    let cx = round_int(dsl_eval_tick(op.x, lt))
    let cy = round_int(dsl_eval_tick(op.y, lt))
    let rx = dsl_eval_tick(op.rx, lt)
    let ry = dsl_eval_tick(op.ry, lt)
    draw_pixel_glow(surf, cx, cy, rx, ry, col, alpha)
  } else if op.kind == BD_ELLIPSE {
    let cx = round_int(dsl_eval_tick(op.x, lt))
    let cy = round_int(dsl_eval_tick(op.y, lt))
    let rx = round_int(dsl_eval_tick(op.rx, lt))
    let ry = round_int(dsl_eval_tick(op.ry, lt))
    if rx > 0 && ry > 0 && alpha > 0 {
      draw_ellipse(surf, cx, cy, rx, ry, with_alpha(col, alpha), true)
    }
  } else if op.kind == BD_RECT {
    let x = round_int(dsl_eval_tick(op.x, lt))
    let y = round_int(dsl_eval_tick(op.y, lt))
    let w = round_int(dsl_eval_tick(op.w, lt))
    let h = round_int(dsl_eval_tick(op.h, lt))
    if w > 0 && h > 0 && alpha > 0 {
      surf.fill_rect(x, y, w, h, with_alpha(col, alpha))
    }
  } else if op.kind == BD_LINE {
    let x0 = round_int(dsl_eval_tick(op.x, lt))
    let y0 = round_int(dsl_eval_tick(op.y, lt))
    let x1 = round_int(dsl_eval_tick(op.x2, lt))
    let y1 = round_int(dsl_eval_tick(op.y2, lt))
    let thick = round_int(op.thick)
    if alpha > 0 {
      let c = with_alpha(col, alpha)
      if thick <= 1 {
        draw_line(surf, x0, y0, x1, y1, c)
      } else {
        draw_line_thick(surf, x0, y0, x1, y1, c, thick)
      }
    }
  } else if op.kind == BD_POLYGON {
    let pts : Array[Int32] = []
    for i in 0..<op.points.length() {
      pts.push(round_int(dsl_eval_tick(op.points[i], lt)))
    }
    if pts.length() >= 6 && alpha > 0 {
      draw_polygon(surf, FixedArray::from_array(pts), with_alpha(col, alpha), true)
    }
  } else if op.kind == BD_TEXT {
    let x = round_int(dsl_eval_tick(op.x, lt))
    let y = round_int(dsl_eval_tick(op.y, lt))
    let sc = if op.scale < 1 { 1 } else { op.scale }
    if alpha > 0 {
      ignore(draw_text(surf, x, y, op.text, with_alpha(col, alpha), sc))
    }
  } else if op.kind == BD_EVENT_TEXT {
    let x = round_int(dsl_eval_tick(op.x, lt))
    let y = round_int(dsl_eval_tick(op.y, lt))
    let sc = if op.scale < 1 { 1 } else { op.scale }
    if alpha > 0 {
      let text = if active_event == "" { "--" } else { active_event }
      ignore(draw_text(surf, x, y, text, with_alpha(col, alpha), sc))
    }
  } else if op.kind == BD_PATTERN {
    dsl_draw_pattern(scene, op, lt, col, col2, alpha)
  } else if op.kind == BD_CLOUDS {
    dsl_draw_clouds(scene, op, lt, col, alpha)
  } else if op.kind == BD_WATER {
    dsl_draw_water(scene, op, lt, col, col2, alpha)
  } else if op.kind == BD_RAIN {
    dsl_draw_rain(scene, op, lt, col, alpha)
  } else if op.kind == BD_SNOW {
    dsl_draw_snow(scene, op, lt, col, alpha)
  }
}

///|
fn dsl_draw_rain(
  scene : DslScene,
  op : DslBackdropOp,
  lt : Double,
  col : Int32,
  alpha : Int32,
) -> Unit {
  let surf = scene.surface
  let x = round_int(dsl_eval_tick(op.x, lt))
  let y = round_int(dsl_eval_tick(op.y, lt))
  let mut w = round_int(dsl_eval_tick(op.w, lt))
  let mut h = round_int(dsl_eval_tick(op.h, lt))
  let x0 = if w <= 0 { 0 } else { x }
  let y0 = if h <= 0 { 0 } else { y }
  if w <= 0 { w = surf.width }
  if h <= 0 { h = surf.height }
  let x1 = if x0 + w > surf.width { surf.width } else { x0 + w }
  let y1 = if y0 + h > surf.height { surf.height } else { y0 + h }
  if alpha <= 0 || x1 <= x0 || y1 <= y0 {
    return
  }
  let mut count = op.count
  if count <= 0 { count = 90 }
  let mut speed = dsl_eval_tick(op.speed, lt)
  if speed <= 0.0 { speed = 90.0 }
  let mut wind = dsl_eval_tick(op.amp, lt)
  if wind == 0.0 { wind = 18.0 }
  let mut slen = round_int(dsl_eval_tick(op.step, lt))
  if slen <= 0 { slen = 3 }
  let seed = op.seed
  let wf = (x1 - x0).to_double()
  let hf = (y1 - y0).to_double()
  let mut i = 0
  while i < count {
    let hx = showcase_hash(i, seed, 1)
    let hy = showcase_hash(i, seed + 7, 2)
    let hr = showcase_hash(i, seed + 13, 3)
    let jitter = (hr - 0.5) * 10.0
    let mut px = x0.to_double() + hx * wf + lt * (wind + jitter)
    px = x0.to_double() + (px - x0.to_double()) - @math.floor((px - x0.to_double()) / wf) * wf
    let mut py = y0.to_double() + hy * hf + lt * (speed + hr * 35.0)
    py = y0.to_double() + (py - y0.to_double()) - @math.floor((py - y0.to_double()) / hf) * hf
    let ix = round_int(px)
    let iy = round_int(py)
    let drift = if wind >= 0.0 { 1 } else { -1 }
    let a = round_int(alpha.to_double() * (0.45 + 0.55 * (1.0 - hr * 0.5)))
    let c = with_alpha(col, if a > 255 { 255 } else if a < 0 { 0 } else { a })
    let mut k = 0
    while k < slen {
      let yy = iy + k
      let xx = ix + (k * drift) / 2
      if xx >= x0 && xx < x1 && yy >= y0 && yy < y1 {
        surf.set_pixel(xx, yy, c)
      }
      k += 1
    }
    i += 1
  }
}

///|
fn dsl_draw_snow(
  scene : DslScene,
  op : DslBackdropOp,
  lt : Double,
  col : Int32,
  alpha : Int32,
) -> Unit {
  let surf = scene.surface
  let x = round_int(dsl_eval_tick(op.x, lt))
  let y = round_int(dsl_eval_tick(op.y, lt))
  let mut w = round_int(dsl_eval_tick(op.w, lt))
  let mut h = round_int(dsl_eval_tick(op.h, lt))
  let x0 = if w <= 0 { 0 } else { x }
  let y0 = if h <= 0 { 0 } else { y }
  if w <= 0 { w = surf.width }
  if h <= 0 { h = surf.height }
  let x1 = if x0 + w > surf.width { surf.width } else { x0 + w }
  let y1 = if y0 + h > surf.height { surf.height } else { y0 + h }
  if alpha <= 0 || x1 <= x0 || y1 <= y0 {
    return
  }
  let mut count = op.count
  if count <= 0 { count = 70 }
  let mut speed = dsl_eval_tick(op.speed, lt)
  if speed <= 0.0 { speed = 18.0 }
  let drift = dsl_eval_tick(op.amp, lt)
  let mut size = round_int(dsl_eval_tick(op.step, lt))
  if size <= 0 { size = 1 }
  let seed = op.seed
  let wf = (x1 - x0).to_double()
  let hf = (y1 - y0).to_double()
  let mut i = 0
  while i < count {
    let hx = showcase_hash(i, seed, 21)
    let hy = showcase_hash(i, seed + 9, 22)
    let hr = showcase_hash(i, seed + 17, 23)
    let sway = @math.sin(lt * (0.6 + hr * 0.8) + i.to_double() * 0.7) * (4.0 + drift * 0.3)
    let mut px = x0.to_double() + hx * wf + sway + lt * drift * 0.2
    px = x0.to_double() + (px - x0.to_double()) - @math.floor((px - x0.to_double()) / wf) * wf
    let mut py = y0.to_double() + hy * hf + lt * (speed * (0.55 + hr * 0.7))
    py = y0.to_double() + (py - y0.to_double()) - @math.floor((py - y0.to_double()) / hf) * hf
    let ix = round_int(px)
    let iy = round_int(py)
    let a = round_int(alpha.to_double() * (0.55 + 0.45 * (1.0 - hr * 0.35)))
    let c = with_alpha(col, if a > 255 { 255 } else if a < 0 { 0 } else { a })
    if size <= 1 {
      if ix >= x0 && ix < x1 && iy >= y0 && iy < y1 {
        surf.set_pixel(ix, iy, c)
      }
    } else {
      let r = if size / 2 < 1 { 1 } else { size / 2 }
      draw_ellipse(surf, ix, iy, r, r, c, true)
    }
    i += 1
  }
}

///|
fn dsl_draw_clouds(
  scene : DslScene,
  op : DslBackdropOp,
  lt : Double,
  col : Int32,
  alpha : Int32,
) -> Unit {
  let surf = scene.surface
  let mut x = round_int(dsl_eval_tick(op.x, lt))
  let y = round_int(dsl_eval_tick(op.y, lt))
  let mut w = round_int(dsl_eval_tick(op.w, lt))
  let mut h = round_int(dsl_eval_tick(op.h, lt))
  if w <= 0 {
    x = 0
    w = surf.width
  }
  if h <= 0 {
    h = 44
  }
  if w <= 0 || h <= 0 || alpha <= 0 {
    return
  }
  let speed = dsl_eval_tick(op.speed, lt)
  let mut amp = dsl_eval_tick(op.amp, lt)
  if amp <= 0.0 {
    amp = 8.0
  }
  let mut count = op.count
  if count <= 0 {
    count = 5
  }
  let seed = op.seed.to_double()
  let mut scale = op.scale
  if scale < 2 {
    scale = 14
  }
  let dark = dsl_scene_color(scene, op.color2, mix(col, rgb(20, 20, 40), 0.25))
  let x0 = if x < 0 { 0 } else { x }
  let y0 = if y < 0 { 0 } else { y }
  let x1 = if x + w > surf.width { surf.width } else { x + w }
  let y1 = if y + h > surf.height { surf.height } else { y + h }
  let wf = w.to_double()
  let hf = h.to_double()
  let mut yy = y0
  while yy < y1 {
    let mut xx = x0
    while xx < x1 {
      let lx = (xx - x).to_double()
      let ly = (yy - y).to_double()
      let scroll = lx + lt * speed
      let u = scroll / wf * 6.283185307179586
      let c = count.to_double()
      let wave = 0.58 * @math.sin(u * c + seed * 0.7) +
        0.28 * @math.sin(u * (c * 2.0 + 1.0) + seed * 1.9) +
        0.14 * @math.sin(u * (c * 4.0 + 3.0) + seed * 2.7)
      let n = (wave + 1.0) * 0.5
      let top = amp * (1.0 - n) + (1.0 - n) * (scale.to_double() * 0.35)
      let bottom = hf - amp * 0.35 * n
      if ly >= top && ly <= bottom {
        let depth = (ly - top) / (bottom - top + 0.001)
        let mut cloud_col = if depth < 0.18 {
          mix(col, rgb(255, 255, 255), 0.25)
        } else if depth < 0.55 {
          col
        } else {
          mix(col, dark, (depth - 0.55) * 0.9)
        }
        let hsh = showcase_hash((xx - x) * 3 + seed.to_int(), (yy - y) * 5, seed.to_int() * 7)
        if depth >= 0.14 && depth < 0.22 && ((xx + yy) & 1) == 0 {
          cloud_col = mix(cloud_col, col, 0.5)
        }
        if depth > 0.82 && hsh > 0.35 {
          // sparse underside gaps
        } else {
          let a = if depth < 0.08 { round_int(alpha.to_double() * (0.7 + depth * 3.0)) } else { alpha }
          let aa = if a > 255 { 255 } else if a < 0 { 0 } else { a }
          if aa >= 255 {
            surf.set_pixel(xx, yy, cloud_col)
          } else if aa > 0 {
            surf.set_pixel(xx, yy, with_alpha(cloud_col, aa))
          }
        }
      }
      xx += 1
    }
    yy += 1
  }
}

///|
fn dsl_draw_water(
  scene : DslScene,
  op : DslBackdropOp,
  lt : Double,
  col : Int32,
  col2 : Int32,
  alpha : Int32,
) -> Unit {
  let surf = scene.surface
  let mut x = round_int(dsl_eval_tick(op.x, lt))
  let mut y = round_int(dsl_eval_tick(op.y, lt))
  let mut w = round_int(dsl_eval_tick(op.w, lt))
  let mut h = round_int(dsl_eval_tick(op.h, lt))
  if w <= 0 {
    x = 0
    w = surf.width
  }
  if h <= 0 {
    y = surf.height * 2 / 3
    h = surf.height - y
  }
  if w <= 0 || h <= 0 || alpha <= 0 {
    return
  }
  let speed = dsl_eval_tick(op.speed, lt)
  let mut amp = dsl_eval_tick(op.amp, lt)
  if amp <= 0.0 {
    amp = 2.0
  }
  let mut step = round_int(dsl_eval_tick(op.step, lt))
  if step <= 0 {
    step = if op.scale > 1 { op.scale } else { 6 }
  }
  let highlight = if op.color2 == "" { mix(col, rgb(255, 255, 255), 0.45) } else { dsl_scene_color(scene, op.color2, col2) }
  let x0 = if x < 0 { 0 } else { x }
  let y0 = if y < 0 { 0 } else { y }
  let x1 = if x + w > surf.width { surf.width } else { x + w }
  let y1 = if y + h > surf.height { surf.height } else { y + h }
  let mut yy = y0
  while yy < y1 {
    let ly = (yy - y).to_double()
    let t = if h > 1 { ly / (h - 1).to_double() } else { 0.0 }
    let base = mix(col, mix(col, rgb(0, 0, 0), 0.25), t)
    let mut xx = x0
    while xx < x1 {
      let lx = (xx - x).to_double()
      let wave = @math.sin((lx + lt * speed * 18.0) * 0.18 + ly * 0.35) * amp +
        @math.sin((lx - lt * speed * 10.0) * 0.07 + ly * 0.18) * amp * 0.5
      let mut c = base
      let row = ((yy - y) + round_int(wave)) % step
      let row2 = if row < 0 { row + step } else { row }
      if row2 == 0 {
        c = mix(base, highlight, 0.55)
      } else if row2 == 1 && ((xx + (yy / step)) & 1) == 0 {
        c = mix(base, highlight, 0.25)
      }
      let sparkle = showcase_hash(xx + round_int(lt * speed * 6.0), yy, op.seed)
      if sparkle > 0.985 && t < 0.55 {
        c = mix(c, rgb(255, 255, 255), 0.7)
      }
      if alpha >= 255 {
        surf.set_pixel(xx, yy, c)
      } else {
        surf.set_pixel(xx, yy, with_alpha(c, alpha))
      }
      xx += 1
    }
    yy += 1
  }
}

///|
fn dsl_render_entities_2d(scene : DslScene, time : Double) -> Unit {
  for i in 0..<scene.entities.length() {
    let e = scene.entities[i]
    match e.sprite_frames {
      Some(frames) => {
        if frames.length() == 0 {
          continue
        }
        let fi = dsl_entity_frame_index(e, time)
        let sp = frames[fi]
        let tick = @math.floor(time * 60.0)
        let sx = round_int(dsl_eval(e.x, time, tick))
        let sy = round_int(dsl_eval(e.y, time, tick))
        let mut sc = round_int(dsl_eval(e.scale, time, tick))
        if sc < 1 {
          sc = 1
        }
        if e.outlined {
          scene.scratch.clear(TRANSPARENT)
          scene.scratch.reset_clip()
          draw_sprite(scene.scratch, sp, sx, sy, sc, e.flip_x, false)
          outline_surface(scene.scratch, e.outline_color)
          blit_surface(scene.surface, scene.scratch)
        } else {
          draw_sprite(scene.surface, sp, sx, sy, sc, e.flip_x, false)
        }
      }
      None => ()
    }
  }
}

///|
fn dsl_render_entities_stage(scene : DslScene, time : Double) -> Unit {
  let tick = @math.floor(time * 60.0)
  let cam = scene.camera
  scene.camera_state.set_origin(
    dsl_eval(cam.origin_x, time, tick), dsl_eval(cam.origin_y, time, tick),
  )
  scene.camera_state.set_orbit(
    dsl_eval(cam.yaw, time, tick), dsl_eval(cam.elevation, time, tick),
  )
  scene.camera_state.set_zoom(dsl_eval(cam.zoom, time, tick))
  scene.camera_state.set_target(
    dsl_eval(cam.target_x, time, tick), dsl_eval(cam.target_y, time, tick),
  )
  match scene.stage {
    Some(stage) => {
      for i in 0..<scene.entities.length() {
        let e = scene.entities[i]
        if e.stage_index < 0 {
          continue
        }
        let idx = e.stage_index
        if e.physics_ball >= 0 {
          match scene.physics {
            Some(ph) => {
              let b = ph.world.balls[e.physics_ball]
              stage.set_pos(idx, b.x, b.y, b.z - b.r * 0.85)
            }
            None => {
              stage.set_pos(
                idx,
                dsl_eval(e.x, time, tick),
                dsl_eval(e.y, time, tick),
                dsl_eval(e.z, time, tick),
              )
            }
          }
        } else {
          stage.set_pos(
            idx,
            dsl_eval(e.x, time, tick),
            dsl_eval(e.y, time, tick),
            dsl_eval(e.z, time, tick),
          )
        }
        stage.set_yaw(idx, dsl_eval(e.yaw, time, tick))
        stage.set_pitch_roll(
          idx, dsl_eval(e.pitch, time, tick), dsl_eval(e.roll, time, tick),
        )
        let mut sc = round_int(dsl_eval(e.scale, time, tick))
        if sc < 1 {
          sc = 1
        }
        stage.set_scale(idx, sc, dsl_eval(e.spacing, time, tick))
        stage.set_sway(
          idx, dsl_eval(e.sway_x, time, tick), dsl_eval(e.sway_phase, time, tick),
        )
        let mut sr = dsl_eval(e.shadow, time, tick)
        if sr < 0.0 {
          sr = 0.0
        }
        let sa = @math.floor(dsl_eval(e.shadow_alpha, time, tick) + 0.5).to_int()
        stage.set_shadow(idx, sr, if sa < 0 { 0 } else if sa > 255 { 255 } else { sa })
        stage.set_sort_bias(idx, dsl_eval(e.sort_bias, time, tick))
        match e.rig_yaws {
          Some(yaws) => {
            for pi in 0..<yaws.length() {
              stage.set_rig_part_yaw(idx, pi, dsl_eval(yaws[pi], time, tick))
            }
          }
          None => ()
        }
      }
      render_stage(
        scene.surface, scene.scratch, stage, scene.camera_state, time,
        scene.outline_color,
      )
    }
    None => ()
  }
}

///|
const DSL_PHYS_DT : Double = 0.016666666666666666

///|
/// Advance the optional fixed-step physics world in a compiled scene. The first
/// render pre-rolls 2 seconds (120 ticks) so the first visible frame is lively;
/// subsequent calls consume wall-clock delta in fixed 1/60s steps (capped).
fn dsl_advance_physics(scene : DslScene, time : Double) -> Unit {
  match scene.physics {
    Some(ph) => {
      let st = ph.state
      if st[2] < 0.5 {
        for i in 0..<120 {
          ignore(i)
          ph.world.step(DSL_PHYS_DT)
        }
        st[0] = time
        st[1] = 0.0
        st[2] = 1.0
        return
      }
      if time <= st[0] {
        return
      }
      let mut dt = time - st[0]
      if dt > 0.1 {
        dt = 0.1
      }
      st[0] = time
      st[1] += dt
      let mut steps = 0
      while st[1] >= DSL_PHYS_DT && steps < 8 {
        ph.world.step(DSL_PHYS_DT)
        st[1] -= DSL_PHYS_DT
        steps += 1
      }
    }
    None => ()
  }
}

///|
/// Render a compiled .pxs scene into its owned framebuffer at absolute time
/// `time` seconds: clear, draw backdrops/layers, then 2D entities or the 2.5D /
/// 3D Stage (projected slice stacks + billboards, sorted with shadows).
fn dsl_render_scene(scene : DslScene, time : Double) -> Unit {
  dsl_advance_physics(scene, time)
  scene.surface.clear(rgb(8, 10, 16))
  let active = dsl_scene_active_event(scene, time)
  for i in 0..<scene.backdrops.length() {
    dsl_render_backdrop(scene, scene.backdrops[i], time, active)
  }
  if scene.space == SPACE_2D {
    dsl_render_entities_2d(scene, time)
  } else {
    dsl_render_entities_stage(scene, time)
  }
}
