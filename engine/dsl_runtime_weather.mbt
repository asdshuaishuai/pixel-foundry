///|
fn dsl_draw_rain(
  scene : DslScene,
  op : DslBackdropOp,
  lt : Double,
  col : Int32,
  alpha : Int32,
) -> Unit {
  let surf = scene.surface
  let x = round_int(dsl_eval_tick(op.x, lt, scene))
  let y = round_int(dsl_eval_tick(op.y, lt, scene))
  let mut w = round_int(dsl_eval_tick(op.w, lt, scene))
  let mut h = round_int(dsl_eval_tick(op.h, lt, scene))
  let x0 = if w <= 0 { 0 } else { x }
  let y0 = if h <= 0 { 0 } else { y }
  if w <= 0 {
    w = surf.width
  }
  if h <= 0 {
    h = surf.height
  }
  let rect = match visible_rect(surf, x0, y0, w, h) {
    None => return
    Some(value) => value
  }
  let x0 = rect.x0
  let y0 = rect.y0
  let x1 = rect.x1
  let y1 = rect.y1
  if alpha <= 0 {
    return
  }
  let mut count = op.count
  if count < 0 {
    count = 90
  }
  if count == 0 {
    return
  }
  let mut speed = dsl_eval_tick(op.speed, lt, scene)
  if speed <= 0.0 {
    speed = 90.0
  }
  let mut wind = dsl_eval_tick(op.amp, lt, scene)
  if wind == 0.0 {
    wind = 18.0
  }
  let mut slen = round_int(dsl_eval_tick(op.step, lt, scene))
  if slen <= 0 {
    slen = 3
  }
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
    px = x0.to_double() +
      (px - x0.to_double()) -
      @math.floor((px - x0.to_double()) / wf) * wf
    let mut py = y0.to_double() + hy * hf + lt * (speed + hr * 35.0)
    py = y0.to_double() +
      (py - y0.to_double()) -
      @math.floor((py - y0.to_double()) / hf) * hf
    let ix = round_int(px)
    let iy = round_int(py)
    let drift = if wind >= 0.0 { 1 } else { -1 }
    let a = round_int(alpha.to_double() * (0.45 + 0.55 * (1.0 - hr * 0.5)))
    let c = with_alpha(col, if a > 255 { 255 } else if a < 0 { 0 } else { a })
    let mut k = if iy < y0 { y0 - iy } else { 0 }
    let k_end = if slen < y1 - iy { slen } else { y1 - iy }
    while k < k_end {
      let yy = iy + k
      let xx = ix + k * drift / 2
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
  let x = round_int(dsl_eval_tick(op.x, lt, scene))
  let y = round_int(dsl_eval_tick(op.y, lt, scene))
  let mut w = round_int(dsl_eval_tick(op.w, lt, scene))
  let mut h = round_int(dsl_eval_tick(op.h, lt, scene))
  let x0 = if w <= 0 { 0 } else { x }
  let y0 = if h <= 0 { 0 } else { y }
  if w <= 0 {
    w = surf.width
  }
  if h <= 0 {
    h = surf.height
  }
  let rect = match visible_rect(surf, x0, y0, w, h) {
    None => return
    Some(value) => value
  }
  let x0 = rect.x0
  let y0 = rect.y0
  let x1 = rect.x1
  let y1 = rect.y1
  if alpha <= 0 {
    return
  }
  let mut count = op.count
  if count < 0 {
    count = 70
  }
  if count == 0 {
    return
  }
  let mut speed = dsl_eval_tick(op.speed, lt, scene)
  if speed <= 0.0 {
    speed = 18.0
  }
  let drift = dsl_eval_tick(op.amp, lt, scene)
  let mut size = round_int(dsl_eval_tick(op.step, lt, scene))
  if size <= 0 {
    size = 1
  }
  let seed = op.seed
  let wf = (x1 - x0).to_double()
  let hf = (y1 - y0).to_double()
  let mut i = 0
  while i < count {
    let hx = showcase_hash(i, seed, 21)
    let hy = showcase_hash(i, seed + 9, 22)
    let hr = showcase_hash(i, seed + 17, 23)
    let sway = @math.sin(lt * (0.6 + hr * 0.8) + i.to_double() * 0.7) *
      (4.0 + drift * 0.3)
    let mut px = x0.to_double() + hx * wf + sway + lt * drift * 0.2
    px = x0.to_double() +
      (px - x0.to_double()) -
      @math.floor((px - x0.to_double()) / wf) * wf
    let mut py = y0.to_double() + hy * hf + lt * (speed * (0.55 + hr * 0.7))
    py = y0.to_double() +
      (py - y0.to_double()) -
      @math.floor((py - y0.to_double()) / hf) * hf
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
  let mut x = round_int(dsl_eval_tick(op.x, lt, scene))
  let y = round_int(dsl_eval_tick(op.y, lt, scene))
  let mut w = round_int(dsl_eval_tick(op.w, lt, scene))
  let mut h = round_int(dsl_eval_tick(op.h, lt, scene))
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
  let speed = dsl_eval_tick(op.speed, lt, scene)
  let mut amp = dsl_eval_tick(op.amp, lt, scene)
  if amp <= 0.0 {
    amp = 8.0
  }
  let mut count = op.count
  if count < 0 {
    count = 5
  }
  if count == 0 {
    return
  }
  let seed = op.seed.to_double()
  let mut scale = op.scale
  if scale < 2 {
    scale = 14
  }
  let dark = dsl_scene_color(scene, op.color2, mix(col, rgb(20, 20, 40), 0.25))
  let rect = match visible_rect(surf, x, y, w, h) {
    None => return
    Some(value) => value
  }
  let x0 = rect.x0
  let y0 = rect.y0
  let x1 = rect.x1
  let y1 = rect.y1
  let wf = w.to_double()
  let hf = h.to_double()
  let mut yy = y0
  while yy < y1 {
    let mut xx = x0
    while xx < x1 {
      let local_x = xx.to_int64() - x.to_int64()
      let local_y = yy.to_int64() - y.to_int64()
      let lx = local_x.to_double()
      let ly = local_y.to_double()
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
        let hsh = showcase_hash(
          (local_x * 3L + seed.to_int64()).to_int(),
          (local_y * 5L).to_int(),
          seed.to_int() * 7,
        )
        if depth >= 0.14 && depth < 0.22 && ((xx + yy) & 1) == 0 {
          cloud_col = mix(cloud_col, col, 0.5)
        }
        if depth > 0.82 && hsh > 0.35 {
          // sparse underside gaps
        } else {
          let a = if depth < 0.08 {
            round_int(alpha.to_double() * (0.7 + depth * 3.0))
          } else {
            alpha
          }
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
  let mut x = round_int(dsl_eval_tick(op.x, lt, scene))
  let mut y = round_int(dsl_eval_tick(op.y, lt, scene))
  let mut w = round_int(dsl_eval_tick(op.w, lt, scene))
  let mut h = round_int(dsl_eval_tick(op.h, lt, scene))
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
  let speed = dsl_eval_tick(op.speed, lt, scene)
  let mut amp = dsl_eval_tick(op.amp, lt, scene)
  if amp <= 0.0 {
    amp = 2.0
  }
  let mut step = round_int(dsl_eval_tick(op.step, lt, scene))
  if step <= 0 {
    step = if op.scale > 1 { op.scale } else { 6 }
  }
  let highlight = if op.color2 == "" {
    mix(col, rgb(255, 255, 255), 0.45)
  } else {
    dsl_scene_color(scene, op.color2, col2)
  }
  let rect = match visible_rect(surf, x, y, w, h) {
    None => return
    Some(value) => value
  }
  let x0 = rect.x0
  let y0 = rect.y0
  let x1 = rect.x1
  let y1 = rect.y1
  let mut yy = y0
  while yy < y1 {
    let local_y = yy.to_int64() - y.to_int64()
    let ly = local_y.to_double()
    let t = if h > 1 { ly / (h - 1).to_double() } else { 0.0 }
    let base = mix(col, mix(col, rgb(0, 0, 0), 0.25), t)
    let mut xx = x0
    while xx < x1 {
      let local_x = xx.to_int64() - x.to_int64()
      let lx = local_x.to_double()
      let wave = @math.sin((lx + lt * speed * 18.0) * 0.18 + ly * 0.35) * amp +
        @math.sin((lx - lt * speed * 10.0) * 0.07 + ly * 0.18) * amp * 0.5
      let mut c = base
      let row = (local_y + round_int(wave).to_int64()) % step.to_int64()
      let row2 = if row < 0L { row + step.to_int64() } else { row }
      if row2 == 0 {
        c = mix(base, highlight, 0.55)
      } else if row2 == 1 && ((xx + yy / step) & 1) == 0 {
        c = mix(base, highlight, 0.25)
      }
      let sparkle = showcase_hash(
        (xx.to_int64() + round_int(lt * speed * 6.0).to_int64()).to_int(),
        yy,
        op.seed,
      )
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
