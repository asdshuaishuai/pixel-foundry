///|
/// 08 Blackhole — pixel Schwarzschild vignette: a lensed starfield (screen-space
/// deflection beta = r - rE^2/r around a compact source), an animated accretion
/// disk with Kepler-style streaks and Doppler beaming (left side hot/white-blue,
/// right side dim red-orange), the black shadow + photon ring and a lensed top
/// arc. Pure per-pixel math on the software framebuffer.
const BH_CX : Double = 160.0

///|
const BH_CY : Double = 88.0

///|
const BH_EINSTEIN : Double = 32.0

///|
const BH_SHADOW : Double = 15.6

///|
fn build_blackhole_sky() -> Surface {
  let s = Surface::new(320, 180)
  fill_vgrad(s, 0, 0, 320, 180, rgb(5, 6, 14), mix(c_ink, c_plum, 0.45))
  draw_pixel_glow(s, 70, 48, 84.0, 54.0, c_plum, 58)
  draw_pixel_glow(s, 256, 128, 92.0, 58.0, c_teal, 40)
  draw_pixel_glow(s, 160, 88, 64.0, 48.0, c_navy, 70)
  // compact star cluster near the optical centre: each star becomes a lensed
  // arc segment around the Einstein ring instead of a solid neon halo
  for i in 0..<18 {
    let a = showcase_hash(i, 21, 4) * 6.283185307179586
    let rr = 3.0 + showcase_hash(i, 23, 5) * 22.0
    let sx = round_int(160.0 + @math.cos(a) * rr)
    let sy = round_int(88.0 + @math.sin(a) * rr * 0.55)
    let col = if i % 3 == 0 {
      c_white
    } else if i % 3 == 1 {
      c_ice
    } else {
      c_yellow
    }
    s.set_pixel(sx, sy, col)
    if showcase_hash(i, 25, 7) > 0.64 {
      s.set_pixel(sx + 1, sy, with_alpha(col, 160))
    }
  }
  // a faint dusty lane through the centre
  draw_ellipse(s, 160, 88, 22, 3, with_alpha(c_plum, 60), true)
  // galaxy specks and a rich star field
  let mut i = 0
  while i < 230 {
    let x = (i * 67 + 23) % 320
    let y = (i * 43 + 11) % 180
    let hsh = showcase_hash(i, 17, 5)
    if hsh > 0.3 {
      let col = if hsh > 0.9 {
        c_white
      } else if hsh > 0.72 {
        c_ice
      } else if hsh > 0.55 {
        c_yellow
      } else if hsh > 0.4 {
        c_steel
      } else {
        c_slate
      }
      s.set_pixel(
        x,
        y,
        with_alpha(col, round_int(110.0 + 140.0 * showcase_hash(i, 3, 8))),
      )
      if hsh > 0.92 {
        s.set_pixel(x + 1, y, with_alpha(col, 120))
        s.set_pixel(x, y + 1, with_alpha(col, 90))
      }
    }
    i += 1
  }
  s
}

///|
let g_blackhole_sky : Surface = build_blackhole_sky()

///|
let g_blackhole_surface : Surface = Surface::new(320, 180)

///|
fn bh_clamp(v : Double, lo : Double, hi : Double) -> Double {
  if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
/// Lensed starfield: every output pixel samples the sky at deflection
/// beta = r - rE^2 / r (Einstein radius rE = 32 px), flipping through the
/// centre inside the ring.
fn bh_draw_lensed_sky(surface : Surface) -> Unit {
  let src = g_blackhole_sky
  let rE2 = BH_EINSTEIN * BH_EINSTEIN
  for py in 0..<180 {
    let dy = py.to_double() - BH_CY
    for px in 0..<320 {
      let dx = px.to_double() - BH_CX
      let r2 = dx * dx + dy * dy
      let color = if r2 < 1.0 {
        c_ink
      } else {
        let r = r2.sqrt()
        let beta = r - rE2 / r
        let ux = dx / r
        let uy = dy / r
        let sx = round_int(BH_CX + ux * beta)
        let sy = round_int(BH_CY + uy * beta)
        if sx >= 0 && sx < 320 && sy >= 0 && sy < 180 {
          src.get_pixel(sx, sy)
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
fn bh_draw_disk(surface : Surface, t : Double, front : Bool) -> Unit {
  let inner = 21.0
  let outer = 70.0
  let squash = 0.3
  for py in 62..<114 {
    let dy = py.to_double() - BH_CY
    if front {
      if dy < 0.0 {
        continue
      }
    } else if dy >= 0.0 {
      continue
    }
    let yq = dy / squash
    for px in 86..<235 {
      let dx = px.to_double() - BH_CX
      let dq = (dx * dx + yq * yq).sqrt()
      if dq >= inner && dq <= outer {
        let tR = bh_clamp((dq - inner) / (outer - inner), 0.0, 1.0)
        let ang = @math.atan2(yq, dx)
        // swirling streaks: differential rotation by radius + animated phase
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
        // relativistic-looking Doppler beaming: left (approaching) brighter
        let facing = -dx / (dq + 0.001)
        let doppler = bh_clamp(0.78 + 0.55 * facing, 0.32, 1.3)
        let density = bh_clamp(edge * doppler * streak, 0.0, 1.0)
        if density > 0.03 {
          let mut col = mix(c_red, c_orange, bh_clamp(tR * 1.15, 0.0, 1.0))
          col = mix(col, c_yellow, bh_clamp(density * 0.9, 0.0, 1.0))
          if facing > 0.12 {
            col = mix(col, c_ice, bh_clamp((facing - 0.12) * 0.55, 0.0, 0.55))
            col = mix(col, c_white, bh_clamp(facing * density * 0.45, 0.0, 0.6))
          } else if facing < -0.15 {
            col = mix(
              col,
              mix(c_red, c_plum, 0.35),
              bh_clamp(-facing * 0.45, 0.0, 0.5),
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
fn bh_draw_shadow(surface : Surface, t : Double) -> Unit {
  let black = rgb(4, 5, 10)
  for py in 66..<111 {
    let dy = py.to_double() - BH_CY
    for px in 138..<183 {
      let dx = px.to_double() - BH_CX
      let r = (dx * dx + dy * dy).sqrt()
      if r <= BH_SHADOW {
        let mut col = black
        if r > BH_SHADOW - 1.2 {
          col = mix(hsv_ring_tint(dx, dy, t), black, 0.12)
        }
        surface.set_pixel(px, py, col)
      } else if r <= 20.0 {
        // photon ring (thickest around 17.2px), with angular flicker
        let ang = @math.atan2(dy, dx)
        let peak = if r < 17.4 {
          1.0 - (17.0 - r) * 0.12
        } else {
          (20.0 - r) / 2.6
        }
        let flick = 0.72 + 0.28 * @math.sin(ang * 3.0 + t * 2.1)
        let k = bh_clamp(peak * flick, 0.0, 1.0)
        let col = mix(c_orange, c_white, bh_clamp(k * 0.95, 0.0, 1.0))
        let a = round_int(70.0 + 185.0 * k)
        let dst = surface.get_pixel(px, py)
        surface.set_pixel(px, py, blend(with_alpha(col, a), dst))
      } else if r <= 25.0 {
        // warm lensed halo hugging the ring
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
fn hsv_ring_tint(dx : Double, dy : Double, t : Double) -> Int32 {
  let ang = @math.atan2(dy, dx)
  let k = 0.5 + 0.5 * @math.sin(ang * 4.0 + t * 1.8)
  mix(c_cyan, c_yellow, k)
}

///|
/// Lensed upper arc: the far side of the disk bent over the shadow.
fn bh_draw_lensed_arc(surface : Surface, t : Double) -> Unit {
  for py in 56..<90 {
    let dy = py.to_double() - BH_CY
    if dy >= 0.0 {
      continue
    }
    for px in 128..<193 {
      let dx = px.to_double() - BH_CX
      let r = (dx * dx + dy * dy).sqrt()
      if r >= 19.5 && r <= 29.0 {
        let radial = 1.0 - (r - 24.0).abs() / 5.0
        if radial > 0.0 {
          let sinp = -dy / r
          let topw = 0.35 + 0.65 * @math.pow(bh_clamp(sinp, 0.0, 1.0), 1.4)
          let streak = 0.62 +
            0.25 * @math.sin(dx * 0.31 + t * 2.2) +
            0.13 * @math.sin(dx * 0.67 - t * 1.7 + 1.0)
          let a = round_int(
            bh_clamp(radial * topw * streak * 1.25, 0.0, 1.0) * 215.0,
          )
          if a > 3 {
            let col = mix(c_orange, c_white, bh_clamp(radial * 0.6, 0.0, 0.65))
            let dst = surface.get_pixel(px, py)
            surface.set_pixel(px, py, blend(with_alpha(col, a), dst))
          }
        }
      }
    }
  }
}

///|
fn render_showcase_blackhole(t : Double) -> Unit {
  bh_draw_lensed_sky(g_blackhole_surface)
  // secondary star twinkles visible through the lens (subtle moving glints)
  for s in 0..<10 {
    let fs = s.to_double()
    let raw = t * (0.12 + fs * 0.013) + fs * 0.37
    let ang = raw - @math.floor(raw / 6.283185307179586) * 6.283185307179586
    let r = 36.0 + (s % 3).to_double() * 9.0
    let x = round_int(BH_CX + @math.cos(ang) * r)
    let y = round_int(BH_CY + @math.sin(ang) * r * 0.85)
    let a = round_int(80.0 + 150.0 * (0.5 + 0.5 * @math.sin(t * 2.3 + fs)))
    g_blackhole_surface.set_pixel(x, y, with_alpha(c_white, a))
  }
  // back half disk -> shadow + photon ring -> front half disk -> lensed arc
  bh_draw_disk(g_blackhole_surface, t, false)
  bh_draw_shadow(g_blackhole_surface, t)
  bh_draw_disk(g_blackhole_surface, t, true)
  bh_draw_lensed_arc(g_blackhole_surface, t)
  // orbiting hot spots on the disk
  for k in 0..<6 {
    let fk = k.to_double()
    let ang = t * (0.9 + fk * 0.16) + fk * 1.1
    let rr = 30.0 + (k % 4).to_double() * 9.0 + @math.sin(t * 1.7 + fk) * 3.0
    let x = round_int(BH_CX + @math.cos(ang) * rr)
    let y = round_int(BH_CY + @math.sin(ang) * rr * 0.235)
    let is_front = @math.sin(ang) >= 0.0
    if is_front || k % 2 == 0 {
      let col = if k % 2 == 0 { c_white } else { c_yellow }
      let a = if is_front { 235 } else { 95 }
      let dst = g_blackhole_surface.get_pixel(x, y)
      g_blackhole_surface.set_pixel(x, y, blend(with_alpha(col, a), dst))
    }
  }
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(g_blackhole_surface, 8, 168, "08 SCHWARZSCHILD", label, 1))
}
