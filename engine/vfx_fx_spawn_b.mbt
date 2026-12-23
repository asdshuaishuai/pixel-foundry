///| Spawn recipes, part B: dissolve burn, respawn beam and shatter death.
fn vfx_spawn_dissolve(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 96
  let sh = 112
  let ground = 100.0
  vfx_scene_backdrop(field, palette, seed, 2, vfx_spawn_y(0.0, ground, sw, sh))
  let ignite = 0.15
  let burn = 1.9
  let front = -0.04 + 1.1 * (-@math.cos(3.141592653589793 * vfx_clamp((time - ignite) / burn, 0.0, 1.0)) + 1.0) * 0.5
  let key = fn(b : (Int32, Int32, Int32)) -> Double { let (mx, my, _tone) = b; (37.0 - my.to_double()) / 38.0 + 0.08 * (vfx_hash(mx, my * 31 + seed + 3) - 0.5) + 0.06 * vfx_spawn_noise2(mx.to_double() * 0.35, 4.0, seed) - (if vfx_spawn_on(mx - 1, my) && vfx_spawn_on(mx + 1, my) && vfx_spawn_on(mx, my - 1) && vfx_spawn_on(mx, my + 1) { 0.0 } else { 0.02 }) }
  let fr = (time * 30.0).floor().to_int()
  let body = vfx_spawn_body_list()
  for b in body {
    let (mx, my, tone) = b
    if key(b) < front { continue }
    let d = key(b) - front
    let stop = if d < 0.025 { if vfx_hash(mx, my * 31 + fr) < 0.35 { 4 } else { 3 } } else if d < 0.05 { if vfx_hash(mx, my * 31 + fr + 7) < 0.5 { 3 } else { 2 } } else if d < 0.11 { if vfx_hash(mx, my * 31 + 13) < 0.15 && vfx_hash(mx, fr * 31 + 2) < 0.6 { 2 } else { 0 } } else if d < 0.16 { 1 } else if d < 0.26 { tone } else { tone }
    vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), if d < 0.11 { 0 } else { 3 }, stop, if d < 0.05 { 70 } else { 0 })
  }
  if front > -0.02 && front < 1.05 {
    let fy = -38.0 + (1.0 - vfx_clamp(front, 0.0, 1.0)) * 38.0
    let k = 1.0 - vfx_spawn_smooth(0.95, 1.05, front)
    for i in 0..<6 {
      let x = -9.0 + i.to_double() * 3.6 + vfx_hash(i, seed + 1) * 1.5
      let row = (fy + 38.0).round().to_int()
      if row < 0 || row >= 38 { continue }
      let h = (6.0 + vfx_hash(i, seed + 2) * 6.0) * k * (0.6 + 0.6 * (vfx_spawn_noise2(time * 2.6 + i.to_double() * 13.0, i.to_double() * 13.0, seed) * 0.5 + 0.5)) * vfx_spawn_smooth(-0.02, 0.06, front)
      for layer in 0..<4 {
        let lh = if layer == 0 { 1.0 } else if layer == 1 { 0.8 } else if layer == 2 { 0.6 } else { 0.35 }
        let lw = if layer == 0 { 1.0 } else if layer == 1 { 0.7 } else if layer == 2 { 0.45 } else { 0.25 }
        let hh = h * lh
        for r in 0..=hh.ceil().to_int() {
          let u = r.to_double() / hh.max(1.0)
          let half = 1.8 * lw * @math.pow(1.0 - u, 0.9) + vfx_spawn_noise2(time * 9.0 + r.to_double() * 0.5, i.to_double(), seed) * 0.4
          if half < 0.3 { continue }
          let cx = x + vfx_spawn_noise2(time * 4.0 + r.to_double() * 0.25, i.to_double() + 7.0, seed) * u * 1.6
          for px in (cx - half).round().to_int()..=(cx + half).round().to_int() { vfx_paint(field, palette, vfx_spawn_x(px.to_double(), sw, sh), vfx_spawn_y(fy + 1.0 - r.to_double(), ground, sw, sh), 3 - layer, 1 + layer, if layer >= 2 { 45 } else { 0 }) }
        }
      }
    }
    vfx_spawn_line(field, palette, -11.0, fy, 11.0, fy, sw, ground, sh, 3, 3, 0)
    vfx_spawn_glow(field, 0.0, fy - 6.0, 56.0, sw, ground, sh, (0.38 * k * 255.0).to_int())
  }
  for i in 0..<(body.length()) {
    let b = body[i]
    if time < ignite || key(b) >= front { continue }
    let born = ignite + vfx_clamp((key(b) + 0.04) / 1.1, 0.0, 1.0) * burn
    let age = time - born
    let r = vfx_hash(i, seed + 20)
    let life = if r < 0.2 { 0.6 + vfx_hash(i, seed + 21) * 0.6 } else if r < 0.5 { 0.5 + vfx_hash(i, seed + 21) * 0.9 } else { 0.3 + vfx_hash(i, seed + 21) * 0.5 }
    if age < 0.0 || age > life { continue }
    let x = b.0.to_double() - 11.5 + (vfx_hash(i, seed + 22) - 0.5) * 24.0 * age
    let y = b.1.to_double() - 37.5 + (-10.0 - vfx_hash(i, seed + 23) * 30.0) * age + 95.0 * age * age
    if y < 0.5 { vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), if r < 0.2 { 1 } else { 3 }, if r < 0.2 { 1 } else { 2 }, if r < 0.2 { 0 } else { 35 }) }
  }
  if time >= ignite && time < ignite + 0.4 { vfx_spawn_glow(field, 0.0, -4.0, 34.0, sw, ground, sh, ((1.0 - (time - ignite) / 0.4) * 180.0).to_int()) }}

///| Reference strand parameters: offset, speed and width from respawn-beam.js:45.
let g_vfx_respawn_strands : FixedArray[(Double, Double, Double)] = FixedArray::from_array([
  (0.29572254158556466, 1.4452740277629346, 0.40784137207083404),
  (-0.5948105376213789, 3.8064410225488245, 0.22391482768580317),
  (0.3384123496711253, 3.8554269378073514, 0.38651941902935505),
  (-0.685906270518899, 1.188346557551995, 0.6998289059847593),
  (0.10283474065363407, 1.907305303728208, 0.18581160926260054),
  (0.44465483315289034, 2.78227299451828, 0.955379466759041),
])

fn vfx_respawn_fill_strand(q : Double, time : Double) -> Bool {
  for i in 0..<g_vfx_respawn_strands.length() {
    let (offset, speed, width) = g_vfx_respawn_strands[i]
    let center = offset + 0.06 * @math.sin(time * speed + offset * 7.0)
    if (q - center).abs() < 0.045 + 0.03 * width { return true }
  }
  false
}

fn vfx_respawn_core_strand(q : Double, time : Double, y : Double) -> Bool {
  for i in 0..<g_vfx_respawn_strands.length() {
    let (offset, speed, _width) = g_vfx_respawn_strands[i]
    let center = offset * 0.6 + 0.05 * @math.sin(time * speed * 3.0 + y * 0.05)
    if (q - center).abs() < 0.04 { return true }
  }
  false
}

fn vfx_spawn_respawn(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 128
  let sh = 150
  let ground = 136.0
  vfx_scene_backdrop(field, palette, seed, 5, vfx_spawn_y(0.0, ground, sw, sh))
  let slam = 0.32
  let write0 = 0.4
  let write = 0.95
  let done = write0 + write
  let lift = done + 0.12
  let bw = 15.0
  let topy = -136.0
  let width = if time < slam - 0.07 { 0.0 } else if time < slam { bw * 0.6 } else if time < lift { bw * (1.0 + 0.4 * @math.exp(-(time - slam) * 10.0)) * (0.92 + 0.08 * @math.sin(time * 40.0)) } else { bw * (1.0 - vfx_spawn_out_cubic((time - lift) / 0.3)) }
  let bottom = if time < lift { 0.0 } else { -150.0 * vfx_spawn_in_cubic((time - lift) / 0.4) }
  let y_end = if time < slam { topy + (-1.0 - topy) * vfx_spawn_in_cubic(vfx_clamp((time - slam + 0.07) / 0.07, 0.0, 1.0)) } else { -1.0 + bottom }
  if time < slam {
    let k = vfx_spawn_smooth(0.0, slam * 0.7, time) * (1.0 - vfx_spawn_smooth(slam - 0.07, slam, time) * 0.5)
    let mut y = topy.round().to_int()
    while y.to_double() < -1.0 { vfx_spawn_blend(field, palette, 0.0, y.to_double() + (time * 60.0).floor() % 2.0, sw, ground, sh, k * (0.35 + 0.65 * (y.to_double() - topy) / -topy), seed + y, 4, 3, 0); y += 2 }
    vfx_spawn_ring(field, palette, 0.0, 0.0, 10.0 - 4.0 * k, 2.0, 1.0, sw, ground, sh, k, seed, 3, 3)
  }
  if width > 0.2 {
    let writing = vfx_spawn_smooth(write0 - 0.05, write0 + 0.1, time) * (1.0 - vfx_spawn_smooth(done, lift, time))
    let fill = 0.2 - 0.1 * writing
    let target_1x = vfx_target_w() == VFX_WIDTH && vfx_target_h() == VFX_HEIGHT
    // Some owns six target columns; None is the legacy source-lattice fallback.
    let target_plan = if target_1x && time >= write0 + 0.08 && time < lift {
      vfx_respawn_target_plan(time, width, writing, vfx_spawn_y(topy, ground, sw, sh), vfx_spawn_y(y_end, ground, sw, sh))
    } else {
      None
    }
    for y in (topy.round().to_int())..=(y_end.round().to_int()) {
      for x in -width.ceil().to_int()..=width.ceil().to_int() {
        // Reserve complete target columns before any source-lattice beam ink is
        // laid down; the six target strands are painted once after this pass.
        if target_plan is Some(plan) {
          let target_x = vfx_spawn_x(x.to_double(), sw, sh)
          if vfx_respawn_target_reserved(plan, target_x) { continue }
        }
        // Signed lane coordinates keep all six offsets distinct; beam bands use |x|.
        let strand_q = (x.to_double() + 0.5) / width
        let q = (x.to_double() + 0.5).abs() / width
        if q > 1.0 { continue }
        if q > 0.86 { vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), 4, if q > 0.94 && vfx_hash(x, y * 31 + (time * 30.0).floor().to_int()) < 0.7 { 4 } else { 3 }, 30); continue }
        let core = 1.0 - vfx_spawn_smooth(slam + 0.06, write0 + 0.08, time)
        if q < 0.7 * core {
          let strand = vfx_respawn_core_strand(strand_q, time, y.to_double())
          let hot = q < 0.35 * core && !strand
          let material = if strand || q >= 0.5 * core { 4 } else { 5 }
          let stop = if material == 4 { 2 } else { 4 }
          vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), material, stop, if hot { 80 } else { 30 })
          continue
        }
        let a = fill * (1.2 - q)
        // Target-owned 1x frames reserve the six oracle columns above. Keep
        // their complement structurally on background fill: the legacy strand
        // mask is evaluated only when no target plan owns the frame.
        if target_plan is Some(_) {
          vfx_spawn_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, a, seed + x * 17 + y, 3, 3, 0)
        } else {
          // Legacy source-lattice fallback: only frames without a target plan
          // may evaluate the historical strand mask (including all 2x frames).
          if vfx_respawn_fill_strand(strand_q, time) {
            vfx_spawn_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, 0.55 - 0.25 * writing, seed + x * 17 + y, 4, 2, 0)
          } else {
            vfx_spawn_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, a, seed + x * 17 + y, 3, 3, 0)
          }
        }
      }
    }
    match target_plan {
      None => ()
      Some(plan) => vfx_respawn_paint_target(field, palette, plan, seed)
    }
    vfx_spawn_glow(field, 0.0, -5.0, width * 1.5 + 6.0, sw, ground, sh, 110)}
  if time >= write0 && time < done + 0.05 {
    let sy = -(-@math.cos(3.141592653589793 * vfx_clamp((time - write0) / write, 0.0, 1.0)) + 1.0) * 0.5 * -40.0
    for b in vfx_spawn_body_list() {
      let (mx, my, tone) = b
      let t0 = write0 + write * @math.acos(1.0 - 2.0 * vfx_clamp((38.0 - my.to_double()) / 40.0, 0.0, 1.0)) / 3.141592653589793
      let age = time - t0
      if age < 0.0 { continue }
      let edge = !vfx_spawn_on(mx - 1, my) || !vfx_spawn_on(mx + 1, my) || !vfx_spawn_on(mx, my - 1) || !vfx_spawn_on(mx, my + 1)
      let stop = if age < 0.05 { 4 } else if age < 0.14 { 3 } else if age < 0.3 { tone } else { tone }
      vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), 3, stop, if age < 0.14 { 80 } else { 0 })
      if edge && age < 0.3 { vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), 4, 4, 30) }
    }
    if time < done { vfx_spawn_line(field, palette, -width - 2.0, sy, width + 2.0, sy, sw, ground, sh, 5, 4, 100); vfx_spawn_line(field, palette, -width, sy + 1.0, width, sy + 1.0, sw, ground, sh, 3, 3, 0) }
  }
  let sk = (time - slam) / 0.45
  if sk > 0.0 && sk < 1.0 { let rx = 14.0 + 18.0 * vfx_spawn_out_cubic(sk); let ry = 3.0 + 1.5 * sk; vfx_spawn_ring(field, palette, 0.0, 0.5, rx, ry, 1.0, sw, ground, sh, (1.0 - sk) * 1.4, seed, 4, 4) }
  for i in 0..<2 { let k = (time - slam - 0.08 * i.to_double()) / 0.5; if k > 0.0 && k < 1.0 { vfx_spawn_ring(field, palette, 0.0, 0.0, 8.0 + (if i == 1 { 22.0 } else { 34.0 }) * vfx_spawn_out_cubic(k), 2.0, 1.0, sw, ground, sh, 1.15 - k, seed + i, 4, 3) } }
  for i in 0..<40 {
    let age = time - slam
    let life = 0.25 + vfx_hash(i, seed + 30) * 0.45
    if age < 0.0 || age > life { continue }
    let side = if vfx_hash(i, seed + 31) < 0.5 { -1.0 } else { 1.0 }
    let sp = 60.0 + vfx_hash(i, seed + 32) * 75.0
    let x = side * vfx_hash(i, seed + 33) * 6.0 + side * sp * age
    let y = -1.0 - (20.0 + vfx_hash(i, seed + 34) * 120.0) * age + 475.0 * age * age
    if y < 0.5 { vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), 4, 4, 60) }
  }
  for i in 0..<14 {
    let age = time - done
    let life = 0.4 + vfx_hash(i, seed + 40) * 0.5
    if age < 0.0 || age > life { continue }
    let r = vfx_spawn_rim()
    let c = r[(i * 17) % r.length()]
    let x = (c.0 - 12).to_double() + (vfx_hash(i, seed + 41) - 0.5) * 50.0 * age
    let y = (c.1 - 38).to_double() - (10.0 + vfx_hash(i, seed + 42) * 40.0) * age
    if y < 0.0 { vfx_spawn_star(field, palette, x, y, (0.8 + vfx_hash(i, seed + 43)) * (1.0 - age / life), sw, ground, sh, 4, 4, seed + i) }
  }
  vfx_spawn_glow(field, 0.0, -28.0, 64.0, sw, ground, sh, if time >= slam && time < slam + 0.5 { ((1.0 - (time - slam) / 0.5) * 220.0).to_int() } else { 0 })}

fn vfx_spawn_shatter(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 172
  let sh = 96
  let ground = 84.0
  vfx_scene_backdrop(field, palette, seed, 6, vfx_spawn_y(0.0, ground, sw, sh))
  let lock = 0.5
  let crack = 1.05
  let burst = 1.4
  let w = 26
  let h = 39
  let ice = FixedArray::make(w * h, -1)
  let tone = FixedArray::make(w * h, 2)
  let solid = FixedArray::make(w * h, false)
  let in_body = fn(mx : Int32, my : Int32) -> Bool { vfx_spawn_on(mx, my) }
  for y in 0..<h {
    for x in 0..<w {
      let mx = x - 1
      let my = y - 1
      if in_body(mx, my) || (my < 37 && (in_body(mx - 1, my) || in_body(mx + 1, my) || in_body(mx, my - 1) || in_body(mx, my + 1))) { ice[y * w + x] = 0 }
    }
  }
  let seeds = FixedArray::make(22, (0.0, 0.0))
  for i in 0..<22 { seeds[i] = (vfx_hash(i, seed + 10) * w.to_double(), vfx_hash(i, seed + 11) * h.to_double()) }
  let at = fn(x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < w && y < h && ice[y * w + x] >= 0 }
  for y in 0..<h {
    for x in 0..<w {
      let i = y * w + x
      if ice[i] < 0 { continue }
      let mut d1 = 1.0e9
      let mut d2 = 1.0e9
      let mut k = 0
      for j in 0..<22 { let (sx, sy) = seeds[j]; let dx = x.to_double() + 0.5 - sx; let dy = (y.to_double() + 0.5 - sy) * 0.85; let d = (dx * dx + dy * dy).sqrt(); if d < d1 { d2 = d1; d1 = d; k = j } else if d < d2 { d2 = d } }
      ice[i] = k
      let own = if x > 0 && y > 0 && vfx_spawn_on(x - 1, y - 1) { vfx_spawn_tone(g_vfx_spawn_mask[(y - 1) * 24 + x - 1]) } else { 1 }
      let mut stop = if own >= 4 { 3 } else if own >= 2 { 2 } else { 1 }
      if d2 - d1 < 0.42 { stop = if x > 0 && y > 0 && vfx_spawn_on(x - 1, y - 1) { 3 } else { 4 } }
      if !at(x - 1, y) || !at(x, y - 1) { stop = 4; solid[i] = true }
      if !at(x + 1, y) || (!at(x, y + 1) && y < h - 1) { stop = 1; solid[i] = true }
      tone[i] = stop
    }
  }
  let groups : Array[Array[(Int32, Int32, Int32)]] = []
  for _i in 0..<22 { groups.push([]) }
  for y in 0..<h { for x in 0..<w { let i = y * w + x; if ice[i] >= 0 { groups[ice[i]].push((x, y, tone[i])) } } }
  let level = h.to_double() * (1.0 - vfx_spawn_out_cubic(time / lock))
  if time < burst {
    let shake = if time > crack && time < burst { if (time * 50.0).floor().to_int() % 2 == 1 { 1 } else { -1 } } else { 0 }
    let glint = if time > lock { ((time - lock) * 0.9) % 1.6 } else { -1.0 }
    for y in level.floor().to_int()..<h {
      for x in 0..<w {
        let i = y * w + x
        if ice[i] < 0 { continue }
        let mut stop = tone[i]
        if y == level.floor().to_int() && time < lock { stop = if vfx_hash(x, 5) < 0.6 { 4 } else { 3 } }
        if time >= lock && time < lock + 0.05 { stop = 4 }
        let g = ((x.to_double() + (h - y).to_double() * 0.6) / (w.to_double() + h.to_double() * 0.6) - glint).abs()
        if glint >= 0.0 && glint <= 1.0 && g < 0.035 { stop = 4 }
        vfx_paint(field, palette, vfx_spawn_x((x - 13 + shake).to_double(), sw, sh), vfx_spawn_y((y - 39).to_double(), ground, sw, sh), 3, stop, if stop == 4 { 40 } else { 0 })
      }
    }
    if time >= crack {
      let k = vfx_clamp((time - crack) / 0.25, 0.0, 1.0)
      for path in 0..<7 {
        let mut x = 12.0
        let mut y = 16.0
        let mut a = path.to_double() / 7.0 * vfx_spawn_tau + (vfx_hash(path, seed + 20) - 0.5) * 0.6
        let n = (20.0 * k).floor().to_int()
        for s in 0..<n { a += (vfx_hash(path * 31 + s, seed + 21) - 0.5); x += @math.cos(a) * (1.4 + vfx_hash(path * 31 + s, seed + 22)); y += @math.sin(a) * (1.4 + vfx_hash(path * 31 + s, seed + 23)); let px = x.floor().to_int(); let py = y.floor().to_int(); if at(px, py) { vfx_paint(field, palette, vfx_spawn_x((px - 13 + shake).to_double(), sw, sh), vfx_spawn_y((py - 39).to_double(), ground, sw, sh), if s > n - 3 { 5 } else { 3 }, 4, if s > n - 3 { 80 } else { 0 }) } }
      }
    }
    for i in 0..<7 { let g = vfx_spawn_out_back((time - lock - vfx_hash(i, seed + 30) * 0.1) / 0.12, 2.4); if g > 0.0 { let x = vfx_spawn_x((vfx_hash(i, seed + 31) - 0.5) * 20.0, sw, sh); let y = vfx_spawn_y(-(8.0 + vfx_hash(i, seed + 32) * 22.0), ground, sw, sh); vfx_crystal(field, palette, x, y, ((3.0 + vfx_hash(i, seed + 33) * 3.0) * g).round().to_int(), 3, 1.0, seed + i) } }
  } else {
    let age = time - burst
    for i in 0..<groups.length() {
      let cells = groups[i]
      if cells.length() == 0 { continue }
      let mut cx = 0.0
      let mut cy = 0.0
      for c in cells { cx += c.0.to_double() + 0.5; cy += c.1.to_double() + 0.5 }
      cx /= cells.length().to_double()
      cy /= cells.length().to_double()
      let life = 1.3 + vfx_hash(i, seed + 40) * 0.55
      if age > life { continue }
      let dx = cx - 12.0
      let dy = cy - 16.0
      let d = (dx * dx + dy * dy).sqrt().max(1.0)
      let sp = 55.0 + vfx_hash(i, seed + 41) * 60.0
      let px = dx / d * sp * age + (vfx_hash(i, seed + 42) - 0.5) * 36.0 * age
      let py = dy / d * sp * 0.6 * age - (110.0 + vfx_hash(i, seed + 43) * 110.0) * age + 450.0 * age * age
      if py > 1.0 { continue }
      let a = age * (vfx_hash(i, seed + 44) - 0.5) * 18.0
      let ca = @math.cos(a)
      let sa = @math.sin(a)
      let fade = (1.0 - age / life).min(1.0)
      for c in cells { let rx = (c.0.to_double() + 0.5 - cx).round().to_int(); let ry = (c.1.to_double() + 0.5 - cy).round().to_int(); let ux = (rx.to_double() * ca + ry.to_double() * sa).round().to_int(); let uy = (-rx.to_double() * sa + ry.to_double() * ca).round().to_int(); if vfx_hash(ux, uy * 31 + i) > fade { continue }; vfx_paint(field, palette, vfx_spawn_x(px + ux.to_double(), sw, sh), vfx_spawn_y(py + uy.to_double(), ground, sw, sh), 3, c.2, if age < 0.05 { 90 } else { 0 }) }
    }
  }
  let frost = vfx_spawn_smooth(0.1, lock, time) * (1.0 - vfx_spawn_smooth(burst + 0.6, burst + 1.6, time))
  let reach = 6.0 + 12.0 * vfx_spawn_smooth(0.0, lock + 0.3, time)
  if frost > 0.0 { for x in -reach.floor().to_int()..=reach.ceil().to_int() { let hh = vfx_hash(x, seed + 17); let e = 1.0 - x.to_double().abs() / (reach + 1.0); vfx_spawn_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, frost * (e * 2.0).min(1.0), seed + x, if hh < 0.3 { 5 } else { 4 }, 4, 0); if hh < 0.5 { vfx_spawn_blend(field, palette, x.to_double(), 1.0, sw, ground, sh, frost * e, seed + x + 1, 3, 3, 0) } }; vfx_spawn_glow(field, 0.0, -2.0, 26.0, sw, ground, sh, (0.25 * frost * 255.0).to_int()) }
  for i in 0..<64 { let age = time - burst; let life = 0.9 + vfx_hash(i, seed + 50) * 0.7; if age < 0.0 || age > life { continue }; let a = -1.5707963267948966 + (vfx_hash(i, seed + 51) - 0.5) * 2.9; let sp = 60.0 + vfx_hash(i, seed + 52) * 120.0; let x = (vfx_hash(i, seed + 53) - 0.5) * 12.0 + @math.cos(a) * sp * age; let y = -16.0 + (vfx_hash(i, seed + 54) - 0.5) * 16.0 + @math.sin(a) * sp * age + 380.0 * age * age; if y < 0.0 { vfx_spawn_line(field, palette, x, y, x - @math.cos(a) * 2.0, y - @math.sin(a) * 2.0, sw, ground, sh, 4, 4, 50) } }
  if time >= burst && time < burst + 0.08 { vfx_spawn_disc(field, palette, 0.0, -16.0, 10.0 * (1.0 - (time - burst) / 0.08) + 3.0, 10.0 * (1.0 - (time - burst) / 0.08) + 3.0, sw, ground, sh, 1.0, seed, 5, 4) }
  vfx_spawn_glow(field, 0.0, -18.0, 30.0, sw, ground, sh, if time < burst { (0.18 * vfx_spawn_smooth(0.0, lock, time) * 255.0).to_int() } else if time < burst + 0.5 { ((1.0 - (time - burst) / 0.5) * 170.0).to_int() } else { 0 })}
