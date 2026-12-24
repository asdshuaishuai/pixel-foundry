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
  let x = round_int(dsl_eval_tick(op.x, lt, scene))
  let y = round_int(dsl_eval_tick(op.y, lt, scene))
  let w = round_int(dsl_eval_tick(op.w, lt, scene))
  let h = round_int(dsl_eval_tick(op.h, lt, scene))
  if w <= 0 || h <= 0 || alpha <= 0 {
    return
  }
  let off = round_int(dsl_eval_tick(op.speed, lt, scene))
  let tile = if op.scale > 1 { op.scale } else { 8 }
  let tile64 = tile.to_int64()
  let half = if tile / 2 < 1 { 1 } else { tile / 2 }
  let brick_w = tile64 + half.to_int64()
  let rect = match visible_rect(surf, x, y, w, h) {
    None => return
    Some(value) => value
  }
  let mut yy = rect.y0
  while yy < rect.y1 {
    let mut xx = rect.x0
    while xx < rect.x1 {
      let lx = xx.to_int64() - x.to_int64()
      let ly = yy.to_int64() - y.to_int64()
      let mut use_second = false
      if op.style == PATTERN_CHECKER {
        let tx = (lx + off.to_int64()) / tile64 % 2L
        let ty = ly / tile64 % 2L
        use_second = (tx + ty) % 2L == 0L
      } else if op.style == PATTERN_STRIPES {
        let phase = (lx + off.to_int64() + ly) % tile64
        let p2 = if phase < 0L { phase + tile64 } else { phase }
        use_second = p2 < half.to_int64()
      } else {
        let row = ly / tile64
        let row_lx = lx +
          off.to_int64() +
          (if row % 2L == 1L { half.to_int64() } else { 0L })
        let lx_mod = row_lx % brick_w
        let lw = if lx_mod < 0L { lx_mod + brick_w } else { lx_mod }
        if ly % tile64 == 0L || lw == 0L {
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
fn dsl_glow_radius(
  radius : Double,
  center : Int32,
  clip_start : Int32,
  clip_end : Int32,
) -> Double {
  let d0 = i64_abs(center.to_int64() - clip_start.to_int64())
  let d1 = i64_abs(center.to_int64() - clip_end.to_int64())
  let needed = (if d0 > d1 { d0 } else { d1 }).to_double()
  let limit = @math.ceil(needed) + 1.0
  let capped = if limit > 2147483647.0 { 2147483647.0 } else { limit }
  if radius > capped {
    capped
  } else {
    radius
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
  let alpha = dsl_alpha_value(op.alpha, lt, scene)
  if op.kind == BD_GRADIENT {
    let mut x = round_int(dsl_eval_tick(op.x, lt, scene))
    let mut y = round_int(dsl_eval_tick(op.y, lt, scene))
    let mut w = round_int(dsl_eval_tick(op.w, lt, scene))
    let mut h = round_int(dsl_eval_tick(op.h, lt, scene))
    if w <= 0 {
      x = 0
      w = surf.width
    }
    if h <= 0 {
      y = 0
      h = surf.height
    }
    if w <= 0 || h <= 0 || alpha <= 0 {
      return
    }
    let rect = match visible_rect(surf, x, y, w, h) {
      None => return
      Some(value) => value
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
    for yy in rect.y0..<rect.y1 {
      let local_y = yy.to_int64() - y.to_int64()
      let t = if h > 1 {
        local_y.to_double() / (h.to_int64() - 1L).to_double()
      } else {
        0.0
      }
      let c = if stop_n <= 1 {
        stops[0]
      } else {
        let pos = t * (stop_n - 1).to_double()
        let idx = @math.floor(pos).to_int()
        let i0 = if idx < 0 {
          0
        } else if idx >= stop_n - 1 {
          stop_n - 2
        } else {
          idx
        }
        let loc = pos - i0.to_double()
        let tt = if loc < 0.0 { 0.0 } else if loc > 1.0 { 1.0 } else { loc }
        mix(stops[i0], stops[i0 + 1], tt)
      }
      surf.fill_rect(rect.x0, yy, rect.x1 - rect.x0, 1, with_alpha(c, alpha))
    }
  } else if op.kind == BD_STARS {
    let count = if op.count < 0 { 48 } else { op.count }
    let seed = op.seed
    let mut ymax = dsl_eval_tick(op.h, lt, scene)
    if ymax <= 0.0 {
      ymax = surf.height.to_double() * 0.4
    }
    let speed = dsl_eval_tick(op.speed, lt, scene)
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
    let cx = round_int(dsl_eval_tick(op.x, lt, scene))
    let cy = round_int(dsl_eval_tick(op.y, lt, scene))
    let rx = dsl_eval_tick(op.rx, lt, scene)
    let ry = dsl_eval_tick(op.ry, lt, scene)
    if alpha <= 0 ||
      rx <= 0.0 ||
      ry <= 0.0 ||
      surf.clip_w <= 0 ||
      surf.clip_h <= 0 {
      return
    }
    let clip_right = surf.clip_x.to_int64() + surf.clip_w.to_int64() - 1L
    let clip_bottom = surf.clip_y.to_int64() + surf.clip_h.to_int64() - 1L
    let cxd = cx.to_double()
    let cyd = cy.to_double()
    if cxd + rx < surf.clip_x.to_double() ||
      cxd - rx > clip_right.to_double() ||
      cyd + ry < surf.clip_y.to_double() ||
      cyd - ry > clip_bottom.to_double() {
      return
    }
    let draw_rx = dsl_glow_radius(rx, cx, surf.clip_x, clip_right.to_int())
    let draw_ry = dsl_glow_radius(ry, cy, surf.clip_y, clip_bottom.to_int())
    draw_pixel_glow(surf, cx, cy, draw_rx, draw_ry, col, alpha)
  } else if op.kind == BD_ELLIPSE {
    let cx = round_int(dsl_eval_tick(op.x, lt, scene))
    let cy = round_int(dsl_eval_tick(op.y, lt, scene))
    let rx = round_int(dsl_eval_tick(op.rx, lt, scene))
    let ry = round_int(dsl_eval_tick(op.ry, lt, scene))
    if rx > 0 && ry > 0 && alpha > 0 {
      draw_ellipse(surf, cx, cy, rx, ry, with_alpha(col, alpha), true)
    }
  } else if op.kind == BD_RECT {
    let x = round_int(dsl_eval_tick(op.x, lt, scene))
    let y = round_int(dsl_eval_tick(op.y, lt, scene))
    let w = round_int(dsl_eval_tick(op.w, lt, scene))
    let h = round_int(dsl_eval_tick(op.h, lt, scene))
    if w > 0 && h > 0 && alpha > 0 {
      surf.fill_rect(x, y, w, h, with_alpha(col, alpha))
    }
  } else if op.kind == BD_LINE {
    let x0 = round_int(dsl_eval_tick(op.x, lt, scene))
    let y0 = round_int(dsl_eval_tick(op.y, lt, scene))
    let x1 = round_int(dsl_eval_tick(op.x2, lt, scene))
    let y1 = round_int(dsl_eval_tick(op.y2, lt, scene))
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
      pts.push(round_int(dsl_eval_tick(op.points[i], lt, scene)))
    }
    if pts.length() >= 6 && alpha > 0 {
      draw_polygon(
        surf,
        FixedArray::from_array(pts),
        with_alpha(col, alpha),
        true,
      )
    }
  } else if op.kind == BD_TEXT {
    let x = round_int(dsl_eval_tick(op.x, lt, scene))
    let y = round_int(dsl_eval_tick(op.y, lt, scene))
    let sc = if op.scale < 1 { 1 } else { op.scale }
    if alpha > 0 {
      ignore(draw_text(surf, x, y, op.text, with_alpha(col, alpha), sc))
    }
  } else if op.kind == BD_EVENT_TEXT {
    let x = round_int(dsl_eval_tick(op.x, lt, scene))
    let y = round_int(dsl_eval_tick(op.y, lt, scene))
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
