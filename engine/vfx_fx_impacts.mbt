///| Pixelfx impacts family. Geometry is sampled onto the indexed 160x120 field.
fn vfx_impact_plane(width : Int32, height : Int32, origin_x : Int32, ground : Bool) -> VfxMeleePlane {
  vfx_melee_plane(width, height, origin_x, ground)
}

fn vfx_impact_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_melee_dot(field, palette, plane, x, y, material, stop, alpha, seed, light)
}

fn vfx_impact_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_melee_line(field, palette, plane, x0, y0, x1, y1, material, stop, alpha, seed, light)
}

fn vfx_impact_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_melee_disc(field, palette, plane, x, y, radius, material, stop, alpha, seed, light)
}

fn vfx_impact_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, width : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, sy : Double) -> Unit {
  vfx_melee_ring(field, palette, plane, x, y, radius, width, material, stop, alpha, seed, sy)
}

fn vfx_impact_ellipse(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, rx : Double, ry : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32) -> Unit {
  vfx_melee_ellipse(field, palette, plane, x, y, rx, ry, material, stop, alpha, seed)
}

fn vfx_impact_glow(field : CreatureField, plane : VfxMeleePlane, x : Double, y : Double, radius : Double, power : Double) -> Unit {
  vfx_melee_glow(field, plane, x, y, radius, power)
}

fn vfx_impact_star(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, count : Int32, aim : Double, scale : Double, thin : Double, seed : Int32, len : Double, width : Double, rim : Int32, body : Int32, inner : Int32, core : Int32) -> Unit {
  vfx_melee_star(field, palette, plane, x, y, count, aim, scale, thin, seed, len, width, rim, body, inner, core)
}

fn vfx_impact_broken_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, thickness : Double, segments : Int32, brk : Double, outer : Int32, inner : Int32, alpha : Double, sy : Double, max_y : Double, seed : Int32) -> Unit {
  if radius <= 0.0 || alpha <= 0.0 { return }
  let full = 6.283185307179586 / segments.to_double()
  for i in (0)..<(segments){
    let centre = i.to_double() * full + vfx_melee_range(seed, i, 201, -0.1, 0.1)
    let gap = vfx_melee_range(seed, i, 202, 0.55, 0.85)
    let dr = vfx_melee_range(seed, i, 203, 0.08, 0.4)
    let span = full * (1.0 - gap * brk) + 0.02
    let rr = radius * (1.0 + dr * brk)
    let n = vfx_melee_imax(4, (rr * span * 1.8).ceil().to_int())
    for j in (0)..=(n){
      let u = j.to_double() / n.to_double()
      let a = centre + (u - 0.5) * span
      let w = vfx_melee_max(0.5, thickness * (1.0 - brk * @math.pow((2.0 * u - 1.0).abs(), 1.6)))
      let ca = @math.cos(a)
      let sa = @math.sin(a)
      let mut o = -w / 2.0
      while o <= w / 2.0 + 0.01 {
        let py = y + sa * (rr + o) * sy
        if py < max_y { vfx_impact_dot(field, palette, plane, x + ca * (rr + o), py, if o > -0.26 { outer } else { inner }, 4, alpha, seed + i * 31 + j, 0) }
        o += 0.5
      }
    }
  }
}

fn vfx_impact_front(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, dir : Double, height : Double, width : Double, edge : Int32, body : Int32, back : Int32, alpha : Double, seed : Int32) -> Unit {
  if height < 1.0 || width < 0.3 || alpha <= 0.0 { return }
  let ry = height * 0.8
  let cy = -height * 0.2
  let rx = vfx_melee_max(2.0, height * 0.55)
  let x0 = if dir > 0.0 { x - rx - width - 1.0 } else { x - 1.0 }
  let x1 = if dir > 0.0 { x + 1.0 } else { x + rx + width + 1.0 }
  for py in (-height - 1.0).floor().to_int()..=(0){
    for px in (x0.floor().to_int())..=(x1.ceil().to_int()){
      let ey = (py.to_double() + 0.5 - cy) / ry
      if ey <= -1.0 || ey >= 1.0 { continue }
      let e2 = 1.0 - ey * ey
      let lead = rx * (e2).sqrt() - rx
      let wt = width * @math.pow(e2, 0.45)
      let q = (lead - (px.to_double() + 0.5 - x) * dir) / vfx_melee_max(0.5, wt)
      if q < 0.0 || q > 1.0 { continue }
      let mat = if q < 0.28 { edge } else if q < 0.62 { body } else { back }
      vfx_impact_dot(field, palette, plane, px.to_double(), py.to_double(), mat, 4, alpha * (if ey < -0.8 { 0.7 } else { 1.0 }) * (if q > 0.7 { 1.25 - q * 0.8 } else { 1.0 }), seed + px * 31 + py, 0)
    }
  }
}

fn vfx_impact_dust_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, cx : Double, cy : Double, radius : Double, width : Double, alpha : Double, material : Int32, sy : Double, phase : Double, brk : Double, half : Int32, max_y : Double, seed : Int32) -> Unit {
  if alpha <= 0.01 || radius <= 0.0 { return }
  let w = width * 1.6
  for y in (cy - (radius + w) * sy).floor().to_int()..=(vfx_melee_min(max_y - 1.0, cy + (radius + w) * sy).ceil().to_int()){
    for x in (cx - radius - w).floor().to_int()..=(cx + radius + w).ceil().to_int(){
      let dx = x.to_double() + 0.5 - cx
      let dy = (y.to_double() + 0.5 - cy) / sy
      if (half < 0 && dy >= 0.0) || (half > 0 && dy < 0.0) { continue }
      let d = (dx * dx + dy * dy).sqrt()
      let g = @math.atan2(dy, dx)
      let lumpy = 0.6 + 0.3 * @math.sin(5.0 * g + phase) + 0.18 * @math.sin(11.0 * g + phase * 2.1) + 0.12 * @math.sin(17.0 * g + phase * 0.7)
      let wt = width * lumpy
      let off = (d - radius - width * 0.25 * @math.sin(7.0 * g + phase)).abs()
      if off >= wt { continue }
      let tear = if brk > 0.0 { vfx_melee_clamp((0.55 + 0.45 * @math.sin(6.0 * g + phase * 1.7) - brk) / 0.25, 0.0, 1.0) } else { 1.0 }
      let a = alpha * (1.0 - (off / wt) * (off / wt)) * tear
      if a > 0.01 { vfx_impact_dot(field, palette, plane, x.to_double(), y.to_double(), material, if dy < 0.0 { 4 } else { 2 }, a, seed + x * 43 + y, 0) }
    }
  }
}

fn vfx_impact_rock(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, size : Double, angle : Double, alpha : Double, seed : Int32) -> Unit {
  let r = 0.6 + size * 0.75
  let lx = @math.cos(angle) * r * 0.4
  let ly = @math.sin(angle) * r * 0.4
  for py in (y - r - 1.0).floor().to_int()..=(y + r + 1.0).ceil().to_int(){
    for px in (x - r - 1.0).floor().to_int()..=(x + r + 1.0).ceil().to_int(){
      let dx = px.to_double() + 0.5 - x
      let dy = py.to_double() + 0.5 - y
      let d = (dx * dx * 1.15 + dy * dy).sqrt()
      if d > r + 0.9 { continue }
      let lit = dx * lx + dy * ly
      let mat = if d > r { 4 } else if lit < -0.4 { 2 } else if lit > 0.6 { 1 } else { 2 }
      vfx_impact_dot(field, palette, plane, px.to_double(), py.to_double(), mat, if mat == 4 { 0 } else { 2 }, alpha, seed + px * 31 + py, 0)
    }
  }
}

fn vfx_impact_cracks(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, count : Int32, reach : Double, depth : Double, grow : Double, heat : Double, alpha : Double, seed : Int32) -> Unit {
  for i in (0)..<(count){
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let len = reach * vfx_melee_range(seed, i, 211, 0.45, 1.0) * (if i < 2 { 1.0 } else { 0.7 })
    let mut px = x + side * vfx_melee_range(seed, i, 212, 0.0, 1.5)
    let mut py = 0.0
    let mut d = 0.0
    let actual = len * vfx_melee_out_cubic(grow)
    while d < actual && py < depth {
      let step = vfx_melee_range(seed, i * 30 + d.to_int(), 213, 1.5, 3.5)
      let nx = px + side * step
      let ny = vfx_melee_min(depth, vfx_melee_max(0.0, py + vfx_melee_range(seed, i * 30 + d.to_int(), 214, -0.6, 1.6)))
      let h = heat * (1.0 - d / reach)
      let mat = if h > 0.75 { 5 } else if h > 0.5 { 0 } else if h > 0.3 { 1 } else if h > 0.12 { 2 } else { 4 }
      vfx_impact_line(field, palette, plane, px, py + 1.0, nx, ny + 1.0, 2, 0, alpha, seed + i, 0)
      vfx_impact_line(field, palette, plane, px, py, nx, ny, mat, if mat == 0 { vfx_melee_stop((h * 4.0).round().to_int(), 5) } else { 4 }, alpha, seed + i + 1, if h > 0.12 { 25 } else { 0 })
      px = nx
      py = ny
      d += step
    }
  }
}

///| One entry point for all eleven registered impact variants.
#warnings("-unused_value")
fn vfx_fx_impacts(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 11 }
  if v == 0 { vfx_impact_blunt(field, palette, time, phase, seed) }
  else if v == 1 { vfx_impact_bullet(field, palette, time, phase, seed) }
  else if v == 2 { vfx_impact_crit(field, palette, time, phase, seed) }
  else if v == 3 { vfx_impact_ground(field, palette, time, phase, seed) }
  else if v == 4 { vfx_impact_landing(field, palette, time, phase, seed) }
  else if v == 5 { vfx_impact_flash(field, palette, time, phase, seed) }
  else if v == 6 { vfx_impact_spark(field, palette, time, phase, seed) }
  else if v == 7 { vfx_impact_frame(field, palette, time, phase, seed) }
  else if v == 8 { vfx_impact_parry(field, palette, time, phase, seed) }
  else if v == 9 { vfx_impact_ricochet(field, palette, time, phase, seed) }
  else { vfx_impact_shield(field, palette, time, phase, seed) }
}
