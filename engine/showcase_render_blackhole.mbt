///|
/// Reusable full-screen procedural Schwarzschild vignette parameters.
pub struct BlackholeParams {
  center_x : Double
  center_y : Double
  einstein_radius : Double
  shadow_radius : Double
  disk_inner : Double
  disk_outer : Double
  disk_squash : Double
  show_label : Bool
}

///|
pub fn BlackholeParams::default() -> BlackholeParams {
  {
    center_x: 160.0,
    center_y: 88.0,
    einstein_radius: 32.0,
    shadow_radius: 15.6,
    disk_inner: 21.0,
    disk_outer: 70.0,
    disk_squash: 0.3,
    show_label: true,
  }
}

///|
pub fn BlackholeParams::new(
  center_x : Double,
  center_y : Double,
  einstein_radius : Double,
  shadow_radius : Double,
  disk_inner : Double,
  disk_outer : Double,
  disk_squash : Double,
  show_label : Bool,
) -> BlackholeParams {
  {
    center_x,
    center_y,
    einstein_radius,
    shadow_radius,
    disk_inner,
    disk_outer,
    disk_squash,
    show_label,
  }
}

///|
fn blackhole_clamp(v : Double, lo : Double, hi : Double) -> Double {
  if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
/// Every output pixel samples the supplied sky through the lens mapping.
fn blackhole_draw_lensed_sky(
  surface : Surface,
  sky : Surface,
  params : BlackholeParams,
) -> Unit {
  let rE2 = params.einstein_radius * params.einstein_radius
  for py in 0..<surface.height {
    let dy = py.to_double() - params.center_y
    for px in 0..<surface.width {
      let dx = px.to_double() - params.center_x
      let r2 = dx * dx + dy * dy
      let color = if r2 < 1.0 {
        c_ink
      } else {
        let r = r2.sqrt()
        let beta = r - rE2 / r
        let ux = dx / r
        let uy = dy / r
        let sx = round_int(params.center_x + ux * beta)
        let sy = round_int(params.center_y + uy * beta)
        if sx >= 0 && sx < sky.width && sy >= 0 && sy < sky.height {
          sky.get_pixel(sx, sy)
        } else {
          rgb(5, 6, 14)
        }
      }
      surface.set_pixel(px, py, color)
    }
  }
}

///|
/// One half (back = dy<0, front = dy>=0) of the accretion disk ellipse.
fn blackhole_draw_disk(
  surface : Surface,
  t : Double,
  front : Bool,
  params : BlackholeParams,
) -> Unit {
  let inner = params.disk_inner
  let outer = params.disk_outer
  let squash = params.disk_squash
  for py in 0..<surface.height {
    let dy = py.to_double() - params.center_y
    if front {
      if dy < 0.0 {
        continue
      }
    } else if dy >= 0.0 {
      continue
    }
    let yq = dy / squash
    for px in 0..<surface.width {
      let dx = px.to_double() - params.center_x
      let dq = (dx * dx + yq * yq).sqrt()
      if dq >= inner && dq <= outer {
        let tR = blackhole_clamp((dq - inner) / (outer - inner), 0.0, 1.0)
        let ang = @math.atan2(yq, dx)
        let streak = 0.7 +
          0.22 * @math.sin(ang * 4.0 + t * 2.4 - dq * 0.19) +
          0.12 * @math.sin(ang * 9.0 - t * 1.3 + dq * 0.37)
        let edge = if dq < inner + 4.0 {
          (dq - inner) / 4.0
        } else if dq > outer - 6.0 {
          (outer - dq) / 6.0
        } else {
          1.0
        }
        let facing = -dx / (dq + 0.001)
        let doppler = blackhole_clamp(0.78 + 0.55 * facing, 0.32, 1.3)
        let density = blackhole_clamp(edge * doppler * streak, 0.0, 1.0)
        if density > 0.03 {
          let mut col = mix(
            c_red,
            c_orange,
            blackhole_clamp(tR * 1.15, 0.0, 1.0),
          )
          col = mix(col, c_yellow, blackhole_clamp(density * 0.9, 0.0, 1.0))
          if facing > 0.12 {
            col = mix(
              col,
              c_ice,
              blackhole_clamp((facing - 0.12) * 0.55, 0.0, 0.55),
            )
            col = mix(
              col,
              c_white,
              blackhole_clamp(facing * density * 0.45, 0.0, 0.6),
            )
          } else if facing < -0.15 {
            col = mix(
              col,
              mix(c_red, c_plum, 0.35),
              blackhole_clamp(-facing * 0.45, 0.0, 0.5),
            )
          }
          let a = round_int(density * 248.0)
          if a > 4 {
            let dst = surface.get_pixel(px, py)
            surface.set_pixel(px, py, blend(with_alpha(col, a), dst))
          }
        }
      }
    }
  }
}

///|
/// Black shadow, photon ring and warm outer halo.
fn blackhole_draw_shadow(
  surface : Surface,
  t : Double,
  params : BlackholeParams,
) -> Unit {
  let black = rgb(4, 5, 10)
  let center_x = round_int(params.center_x)
  let center_y = round_int(params.center_y)
  for py in (center_y - 22)..<(center_y + 23) {
    let dy = py.to_double() - params.center_y
    for px in (center_x - 22)..<(center_x + 23) {
      let dx = px.to_double() - params.center_x
      let r = (dx * dx + dy * dy).sqrt()
      if r <= params.shadow_radius {
        let mut col = black
        if r > params.shadow_radius - 1.2 {
          col = mix(blackhole_ring_tint(dx, dy, t), black, 0.12)
        }
        surface.set_pixel(px, py, col)
      } else if r <= 20.0 {
        let ang = @math.atan2(dy, dx)
        let peak = if r < 17.4 {
          1.0 - (17.0 - r) * 0.12
        } else {
          (20.0 - r) / 2.6
        }
        let flick = 0.72 + 0.28 * @math.sin(ang * 3.0 + t * 2.1)
        let k = blackhole_clamp(peak * flick, 0.0, 1.0)
        let col = mix(c_orange, c_white, blackhole_clamp(k * 0.95, 0.0, 1.0))
        let a = round_int(70.0 + 185.0 * k)
        let dst = surface.get_pixel(px, py)
        surface.set_pixel(px, py, blend(with_alpha(col, a), dst))
      } else if r <= 25.0 {
        let ang = @math.atan2(dy, dx)
        let topness = if dy < 0.0 { 1.0 } else { 0.55 }
        let fade = (25.0 - r) / 5.0
        let flick = 0.65 + 0.35 * @math.sin(ang * 2.0 + t * 1.6)
        let col = if dy < 0.0 { mix(c_orange, c_yellow, 0.4) } else { c_orange }
        let a = round_int(95.0 * fade * fade * topness * flick)
        if a > 2 {
          let dst = surface.get_pixel(px, py)
          surface.set_pixel(px, py, blend(with_alpha(col, a), dst))
        }
      }
    }
  }
}

///|
fn blackhole_ring_tint(dx : Double, dy : Double, t : Double) -> Int32 {
  let ang = @math.atan2(dy, dx)
  let k = 0.5 + 0.5 * @math.sin(ang * 4.0 + t * 1.8)
  mix(c_cyan, c_yellow, k)
}

///|
/// Lensed upper arc: the far side of the disk bent over the shadow.
fn blackhole_draw_lensed_arc(
  surface : Surface,
  t : Double,
  params : BlackholeParams,
) -> Unit {
  for py in 0..<surface.height {
    let dy = py.to_double() - params.center_y
    if dy >= 0.0 {
      continue
    }
    for px in 0..<surface.width {
      let dx = px.to_double() - params.center_x
      let r = (dx * dx + dy * dy).sqrt()
      if r >= 19.5 && r <= 29.0 {
        let radial = 1.0 - (r - 24.0).abs() / 5.0
        if radial > 0.0 {
          let sinp = -dy / r
          let topw = 0.35 +
            0.65 * @math.pow(blackhole_clamp(sinp, 0.0, 1.0), 1.4)
          let streak = 0.62 +
            0.25 * @math.sin(dx * 0.31 + t * 2.2) +
            0.13 * @math.sin(dx * 0.67 - t * 1.7 + 1.0)
          let a = round_int(
            blackhole_clamp(radial * topw * streak * 1.25, 0.0, 1.0) * 215.0,
          )
          if a > 3 {
            let col = mix(
              c_orange,
              c_white,
              blackhole_clamp(radial * 0.6, 0.0, 0.65),
            )
            let dst = surface.get_pixel(px, py)
            surface.set_pixel(px, py, blend(with_alpha(col, a), dst))
          }
        }
      }
    }
  }
}

///|
/// Pure procedural draw with an explicit sky asset and output surface.
pub fn blackhole_draw_with_sky(
  surface : Surface,
  sky : Surface,
  params : BlackholeParams,
  time : Double,
) -> Unit {
  let t = time
  blackhole_draw_lensed_sky(surface, sky, params)
  for s in 0..<10 {
    let fs = s.to_double()
    let raw = t * (0.12 + fs * 0.013) + fs * 0.37
    let ang = raw - @math.floor(raw / 6.283185307179586) * 6.283185307179586
    let r = params.einstein_radius + 4.0 + (s % 3).to_double() * 9.0
    let x = round_int(params.center_x + @math.cos(ang) * r)
    let y = round_int(params.center_y + @math.sin(ang) * r * 0.85)
    let a = round_int(80.0 + 150.0 * (0.5 + 0.5 * @math.sin(t * 2.3 + fs)))
    surface.set_pixel(x, y, with_alpha(c_white, a))
  }
  blackhole_draw_disk(surface, t, false, params)
  blackhole_draw_shadow(surface, t, params)
  blackhole_draw_disk(surface, t, true, params)
  blackhole_draw_lensed_arc(surface, t, params)
  for k in 0..<6 {
    let fk = k.to_double()
    let ang = t * (0.9 + fk * 0.16) + fk * 1.1
    let rr = params.einstein_radius -
      2.0 +
      (k % 4).to_double() * 9.0 +
      @math.sin(t * 1.7 + fk) * 3.0
    let x = round_int(params.center_x + @math.cos(ang) * rr)
    let y = round_int(params.center_y + @math.sin(ang) * rr * 0.235)
    let is_front = @math.sin(ang) >= 0.0
    if is_front || k % 2 == 0 {
      let col = if k % 2 == 0 { c_white } else { c_yellow }
      let a = if is_front { 235 } else { 95 }
      let dst = surface.get_pixel(x, y)
      surface.set_pixel(x, y, blend(with_alpha(col, a), dst))
    }
  }
  if params.show_label {
    let label = mix(c_steel, c_slate, 0.35)
    ignore(
      draw_text(surface, 8, surface.height - 12, "08 SCHWARZSCHILD", label, 1),
    )
  }
}

///|
/// Convenience entry using the native immutable sky asset.
pub fn blackhole_draw(
  surface : Surface,
  params : BlackholeParams,
  time : Double,
) -> Unit {
  blackhole_draw_with_sky(surface, g_blackhole_sky, params, time)
}

///|
/// Showcase dispatch adapter with generator-facing time controls.
pub fn showcase_draw_blackhole(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
) -> Unit {
  blackhole_draw(surface, BlackholeParams::default(), params.time(time))
}
