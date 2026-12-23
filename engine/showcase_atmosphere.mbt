///|
/// 05 Atmosphere — a sunset above a rolling pixel cloud sea: three pre-built
/// scrolling cloud layers (warm far puffs -> violet mid -> indigo near), a
/// low sun with layered pixel glow and translucent rays, drifting sprite-slice
/// floating islands (one carrying a carved tree), a pixel waterfall and
/// flapping birds, rendered entirely on the software framebuffer.
fn build_cloud_layer(
  w : Int32,
  h : Int32,
  seed : Int32,
  base_frac : Double,
  amp : Double,
  cycles : Int32,
  dark : Int32,
  mid : Int32,
  light : Int32,
  bright : Int32,
) -> Surface {
  let s = Surface::new(w, h)
  let wf = w.to_double()
  let hf = h.to_double()
  let tau = 6.283185307179586
  for x in 0..<w {
    let u = x.to_double() / wf * tau
    let c = cycles.to_double()
    let sd = seed.to_double()
    let wave = 0.58 * @math.sin(u * c + sd * 0.7) +
      0.28 * @math.sin(u * (c * 2.0 + 1.0) + sd * 1.9) +
      0.14 * @math.sin(u * (c * 4.0 + 3.0) + sd * 2.7)
    // keep lobes above their troughs so the band reads as rolling clouds
    let n = (wave + 1.0) * 0.5
    let base_y = base_frac * hf
    let top = round_int(base_y - amp * n + (base_frac - 0.5) * hf * 0.4)
    let top_c = if top < 0 { 0 } else if top >= h { h } else { top }
    for y in top_c..<h {
      let depth = (y - top_c).to_double() / (hf - top_c.to_double() + 0.001)
      let hsh = showcase_hash(x * 3 + seed, y * 5, seed * 7)
      let wobble = (hsh - 0.5) * 0.12
      let d = depth + wobble
      let mut col = if d < 0.1 {
        bright
      } else if d < 0.3 {
        light
      } else if d < 0.58 {
        mid
      } else {
        dark
      }
      // dither the band boundaries a little for pixel-art softness
      if d >= 0.09 && d < 0.13 && ((x + y) & 1) == 0 {
        col = light
      } else if d >= 0.29 && d < 0.34 && ((x + y) & 1) == 0 {
        col = light
      } else if d >= 0.57 && d < 0.62 && ((x + y) & 1) == 0 {
        col = mid
      }
      if depth > 0.82 && (x * 2 + y * 3 + seed) % 5 != 0 {
        // leave sparse gaps near the bottom so lower layers peek through
        if hsh > 0.25 {
          s.set_pixel(x, y, col)
        }
      } else {
        s.set_pixel(x, y, col)
      }
    }
  }
  s
}

///|

///|
/// Blit a pre-built cloud layer (wrapping horizontally) at a scrolling offset.
fn draw_scrolled_layer(
  dst : Surface,
  src : Surface,
  offset_x : Int32,
  dst_y : Int32,
) -> Unit {
  let lw = src.width
  let lh = src.height
  let mut off = offset_x % lw
  if off < 0 {
    off += lw
  }
  for y in 0..<lh {
    let dy = y + dst_y
    if dy >= 0 && dy < dst.height {
      for x in 0..<dst.width {
        let sx = (x + off) % lw
        let c = src.pixels[y * lw + sx]
        if alpha_of(c) != 0 {
          dst.set_pixel(x, dy, c)
        }
      }
    }
  }
}

///|
let g_atm_cloud_far : Surface = build_cloud_layer(
  384, 48, 3, 0.58, 12.0, 3, c_plum, c_red, c_orange, c_yellow,
)

///|
let g_atm_cloud_mid : Surface = build_cloud_layer(
  384,
  60,
  11,
  0.58,
  15.0,
  4,
  mix(c_plum, c_navy, 0.35),
  mix(c_red, c_plum, 0.45),
  c_orange,
  c_yellow,
)

///|
let g_atm_cloud_near : Surface = build_cloud_layer(
  384,
  76,
  23,
  0.55,
  18.0,
  5,
  c_ink,
  mix(c_ink, c_plum, 0.45),
  mix(c_plum, c_blue, 0.28),
  mix(c_orange, c_plum, 0.55),
)

///|
fn build_atmosphere_bg() -> Surface {
  let s = Surface::new(320, 180)
  let stops_y = FixedArray::from_array([0.0, 0.22, 0.4, 0.52, 0.62, 0.72])
  let stops_c = FixedArray::from_array([
    c_ink,
    mix(c_ink, c_navy, 0.55),
    mix(c_plum, c_navy, 0.3),
    c_plum,
    c_red,
    c_orange,
  ])
  fill_multistop_vgrad(s, 0, 0, 320, 180, stops_y, stops_c)
  // below the horizon: a deep cloud-sea underlay
  for y in 118..<180 {
    let t = (y - 118).to_double() / 61.0
    s.fill_rect(
      0,
      y,
      320,
      1,
      mix(mix(c_plum, c_red, 0.3), c_ink, 0.45 + t * 0.55),
    )
  }
  s
}

///|
let g_atmosphere_bg : Surface = build_atmosphere_bg()

///|
let g_atmosphere_surface : Surface = Surface::new(320, 180)

///|
let g_atmosphere_scratch : Surface = Surface::new(320, 180)

///|
let g_atmosphere_light : StackLight = {
  x: 0.55,
  y: 0.25,
  z: 0.6,
  ambient: 0.42,
}

///|
let g_atmosphere_camera : OrbitCamera = OrbitCamera::new(
  160.0, 110.0, 0.0, 0.58, 1.0,
)

///|
fn build_showcase_island() -> SliceStack {
  let w = 27
  let h = 23
  let n = 10
  let layers : Array[Sprite2D] = []
  let c = w / 2
  let cf = c.to_double()
  for z in 0..<n {
    let s = Surface::new(w, h)
    let t = z.to_double() / (n - 1).to_double()
    let rr = if z < 6 {
      2.2 + z.to_double() * 0.95
    } else if z == 6 {
      8.4
    } else {
      8.7 - (z - 6).to_double() * 0.15
    }
    for y in 0..<h {
      let dyf = y.to_double() - cf
      for x in 0..<w {
        let dxf = x.to_double() - cf
        let d = (dxf * dxf + dyf * dyf).sqrt()
        let edge = (showcase_hash(x, y, z) - 0.5) * 0.9
        if d <= rr + edge {
          let hsh = showcase_hash(x * 3, y * 5, z * 7)
          let mut col = mix(c_dark, c_slate, 0.35 + 0.4 * t)
          if z == 6 {
            col = if hsh > 0.4 {
              mix(c_green, c_lime, 0.25)
            } else {
              mix(c_teal, c_slate, 0.35)
            }
          } else if z > 6 {
            col = if d > rr - 1.1 {
              mix(c_teal, c_green, 0.35)
            } else if hsh > 0.82 {
              c_yellow
            } else if hsh > 0.55 {
              mix(c_green, c_lime, 0.45)
            } else if hsh > 0.25 {
              mix(c_lime, c_green, 0.35)
            } else {
              c_green
            }
          } else {
            let strata = (z * 2 + y / 3) % 4
            if strata == 0 {
              col = mix(c_ink, c_dark, 0.45)
            } else if strata == 1 {
              col = mix(c_slate, c_dark, 0.25)
            } else if hsh > 0.82 {
              col = mix(c_slate, c_steel, 0.35)
            } else {
              col = mix(c_dark, c_slate, 0.35)
            }
          }
          if z < 6 && d > rr - 1.0 {
            col = mix(col, c_ink, 0.35)
          }
          s.set_pixel(x, y, col)
        }
      }
    }
    layers.push(Sprite2D::from_surface(s))
  }
  let st = stack_from_slice_sprites(FixedArray::from_array(layers))
  st.build_normals()
  st
}

///|
let g_atm_island : SliceStack = build_showcase_island()

///|
fn build_atmosphere_stage() -> Stage {
  let st = Stage::new(g_atmosphere_light)
  let isl_a = StageEntity::new(g_atm_island)
  isl_a.set_scale(2, 0.8)
  isl_a.set_material(StackMaterial::new(0.12, 7.0, 0.25, 3))
  isl_a.set_shadow(0.0, 0)
  ignore(st.add(isl_a))
  let tree = StageEntity::new(g_tree)
  tree.set_scale(1, 0.72)
  tree.set_material(StackMaterial::new(0.08, 6.0, 0.18, 0))
  tree.set_shadow(0.0, 0)
  ignore(st.add(tree))
  let isl_b = StageEntity::new(g_atm_island)
  isl_b.set_scale(1, 0.72)
  isl_b.set_material(StackMaterial::new(0.1, 6.0, 0.22, 3))
  isl_b.set_shadow(0.0, 0)
  ignore(st.add(isl_b))
  st
}

///|
let g_atmosphere_stage : Stage = build_atmosphere_stage()

///|
fn draw_pixel_bird(
  surface : Surface,
  x : Int32,
  y : Int32,
  phase : Double,
  color : Int32,
) -> Unit {
  let flap = round_int(@math.sin(phase) * 2.5)
  draw_line(surface, x - 4, y - flap, x, y, color)
  draw_line(surface, x, y, x + 4, y - flap, color)
  draw_line(surface, x - 1, y + 1, x, y, color)
  draw_line(surface, x, y, x + 1, y + 1, color)
}

///|
fn render_showcase_atmosphere(t : Double) -> Unit {
  copy_surface(g_atmosphere_bg, g_atmosphere_surface)
  // stars twinkling in the upper indigo band
  let mut i = 0
  while i < 54 {
    let x = (i * 61 + 13) % 320
    let y = (i * 37 + 5) % 68
    let hsh = showcase_hash(i, 5, 2)
    if hsh > 0.35 {
      let tw = 0.35 + 0.65 * (0.5 + 0.5 * @math.sin(t * 2.3 + i.to_double()))
      let col = if hsh > 0.82 { c_white } else { c_steel }
      g_atmosphere_surface.set_pixel(
        x,
        y,
        with_alpha(col, round_int(120.0 + 130.0 * tw)),
      )
    }
    i += 1
  }
  // low sun + layered glow
  draw_pixel_glow(g_atmosphere_surface, 242, 58, 74.0, 58.0, c_orange, 58)
  draw_pixel_glow(g_atmosphere_surface, 242, 58, 48.0, 40.0, c_yellow, 74)
  draw_pixel_glow(g_atmosphere_surface, 242, 58, 26.0, 24.0, c_white, 72)
  draw_circle(g_atmosphere_surface, 242, 58, 11, c_yellow, true)
  draw_circle(
    g_atmosphere_surface,
    242,
    58,
    8,
    mix(c_yellow, c_white, 0.55),
    true,
  )
  draw_circle(g_atmosphere_surface, 242, 58, 4, c_white, true)
  // god rays fanning down from the sun
  let ray_a = with_alpha(c_yellow, 20)
  let ray_b = with_alpha(c_orange, 18)
  let rays = FixedArray::from_array([
    242, 58, 88, 152, 120, 170, 242, 72, 242, 58, 158, 160, 196, 180, 242, 72, 242,
    58, 12, 96, 6, 132, 220, 72,
  ])
  for r in 0..<3 {
    let base = r * 8
    let pts = FixedArray::from_array([
      rays[base],
      rays[base + 1],
      rays[base + 2],
      rays[base + 3],
      rays[base + 4],
      rays[base + 5],
      rays[base + 6],
      rays[base + 7],
    ])
    draw_polygon(
      g_atmosphere_surface,
      pts,
      if r == 1 {
        ray_b
      } else {
        ray_a
      },
      true,
    )
  }
  // distant / middle cloud layers scroll at slow parallax speeds
  draw_scrolled_layer(
    g_atmosphere_surface,
    g_atm_cloud_far,
    round_int(t * 5.0),
    46,
  )
  draw_scrolled_layer(
    g_atmosphere_surface,
    g_atm_cloud_mid,
    round_int(t * 9.0),
    64,
  )
  // floating islands (bobbing gently, tree follows the main island)
  let bob_a = @math.sin(t * 0.8) * 2.2
  let bob_b = @math.sin(t * 0.6 + 1.4) * 1.6
  let ix_a = -58.0 + @math.sin(t * 0.15) * 4.0
  let iy_a = -20.0 + @math.cos(t * 0.21) * 2.0
  g_atmosphere_camera.set_orbit(0.0, 0.58)
  g_atmosphere_camera.set_target(0.0, 0.0)
  g_atmosphere_stage.set_pos(0, ix_a, iy_a, 26.0 + bob_a)
  g_atmosphere_stage.set_yaw(0, @math.sin(t * 0.3) * 0.12)
  g_atmosphere_stage.set_pos(1, ix_a - 2.0, iy_a + 2.0, 40.0 + bob_a)
  g_atmosphere_stage.set_yaw(1, t * 0.25 + 0.8)
  g_atmosphere_stage.set_pos(
    2,
    72.0 + @math.sin(t * 0.12 + 1.0) * 3.0,
    -24.0,
    30.0 + bob_b,
  )
  g_atmosphere_stage.set_yaw(2, t * 0.18)
  // waterfall attached to the main island's cliff edge
  let edge = g_atmosphere_camera.project(ix_a + 17.0, iy_a - 5.0, 26.0 + bob_a)
  let wx = round_int(edge.x)
  let wy = round_int(edge.y)
  for k in 0..<4 {
    let x = wx + k * 2
    let mut yy = wy - 2
    let mut seg = 0
    while yy < 120 && yy < 128 {
      let raw = t * 26.0 + seg.to_double() * 3.0 + k.to_double() * 1.7
      let phase = raw - @math.floor(raw / 6.0) * 6.0
      if phase < 3.0 {
        let col = if phase < 1.2 { c_ice } else { c_cyan }
        g_atmosphere_surface.set_pixel(x, yy, with_alpha(col, 185))
        g_atmosphere_surface.set_pixel(x + 1, yy, with_alpha(c_cyan, 120))
      }
      yy += 2
      seg += 1
    }
  }
  draw_pixel_glow(g_atmosphere_surface, wx + 3, wy + 14, 13.0, 20.0, c_cyan, 46)
  render_stage(
    g_atmosphere_surface, g_atmosphere_scratch, g_atmosphere_stage, g_atmosphere_camera,
    0.0, c_ink,
  )
  // near cloud bank in front, lower in the frame
  draw_scrolled_layer(
    g_atmosphere_surface,
    g_atm_cloud_near,
    round_int(t * 14.0),
    90,
  )
  // birds gliding across the sky
  for b in 0..<4 {
    let bt = b.to_double()
    let bx = round_int((t * (10.0 + bt * 3.0) + bt * 76.0) % 360.0 - 20.0)
    let by = round_int(30.0 + bt * 9.0 + @math.sin(t * 1.2 + bt * 2.0) * 3.0)
    draw_pixel_bird(
      g_atmosphere_surface,
      bx,
      by,
      t * 6.5 + bt * 1.7,
      if b % 2 == 0 {
        c_ink
      } else {
        mix(c_plum, c_ink, 0.35)
      },
    )
  }
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(g_atmosphere_surface, 8, 168, "05 ATMOSPHERE", label, 1))
}
