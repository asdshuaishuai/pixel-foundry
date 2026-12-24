///|
/// 02 Gallery — a dark colonnade rotunda: four fluted slice-stack columns
/// frame a polished dais, a glowing glass orb floats over the pedestal, and
/// three emissive lantern orbs orbit with cyan / amber / lime halos while the
/// orbit camera sweeps through the hall: a native multi-light / glass / mirror-
/// floor pixel-3D sample.
fn build_gallery_bg() -> Surface {
  let s = Surface::new(320, 180)
  fill_vgrad(s, 0, 0, 320, 108, c_ink, mix(c_ink, c_navy, 0.55))
  fill_vgrad(s, 0, 108, 320, 72, mix(c_navy, c_ink, 0.35), c_ink)
  // tall luminous window slits on the back wall
  for side in 0..<2 {
    let x0 = if side == 0 { 24 } else { 272 }
    let warm = if side == 0 { c_cyan } else { c_orange }
    for y in 6..<104 {
      let t = (y - 6).to_double() / 97.0
      let fade = 0.25 + 0.45 * (1.0 - t)
      let col = mix(c_ink, mix(warm, c_white, 0.15), fade)
      s.fill_rect(x0, y, 24, 1, col)
      s.fill_rect(x0 + 1, y, 22, 1, mix(col, c_white, 0.1))
    }
    for y in 6..<104 {
      if (y - 6) % 18 < 2 {
        s.fill_rect(x0, y, 24, 1, mix(c_ink, c_navy, 0.5))
      }
    }
    stroke_rect(s, x0 - 1, 5, 26, 100, mix(c_slate, c_ink, 0.35), 1)
    // faint reflection streak on the floor
    let rx0 = x0 + 3
    for y in 112..<166 {
      let t = (y - 112).to_double() / 54.0
      if (y * 3 + side * 7) % 5 != 0 {
        let a = round_int(55.0 * (1.0 - t))
        s.fill_rect(rx0 + round_int(t * 4.0), y, 18, 1, with_alpha(warm, a))
      }
    }
  }
  // architecture seams + floor horizon
  draw_line(s, 0, 108, 319, 108, mix(c_navy, c_slate, 0.35))
  let mut x = 8
  while x < 320 {
    draw_line(s, x, 0, 160 + (x - 160) / 2, 108, with_alpha(c_navy, 38))
    x += 22
  }
  draw_ellipse(s, 160, 132, 128, 32, with_alpha(c_ink, 110), true)
  draw_pixel_glow(s, 160, 126, 92.0, 30.0, c_teal, 56)
  draw_pixel_glow(s, 160, 126, 58.0, 19.0, c_cyan, 52)
  s
}

///|
let g_gallery_bg : Surface = build_gallery_bg()

///|
let g_gallery_surface : Surface = Surface::new(320, 180)

///|
let g_gallery_light : StackLight = {
  x: 0.35,
  y: -0.35,
  z: 0.82,
  ambient: 0.28,
}

///|
let g_gallery_dais : SliceStack = build_sprite_box(
  54, 40, 2, c_ink, c_navy, c_slate, c_steel,
)

///|
let g_gallery_pedestal : SliceStack = build_sprite_box(
  26, 22, 3, c_ink, c_dark, c_slate, c_white,
)

///|
let g_gallery_column : SliceStack = build_sprite_column(
  11, 18, c_ink, c_dark, c_slate, c_steel,
)

///|
let g_gallery_glass : SliceStack = build_gallery_glass()

///|
fn build_gallery_glass() -> SliceStack {
  let st = build_sprite_sphere(15, 14, c_teal, c_cyan, c_ice, c_white, 2)
  showcase_emissive_all(st, 72)
  st
}

///|
let g_gallery_lantern_cyan : SliceStack = build_gallery_lantern(
  c_blue, c_cyan, c_ice, c_white,
)

///|
let g_gallery_lantern_amber : SliceStack = build_gallery_lantern(
  c_orange, c_yellow, c_white, c_white,
)

///|
let g_gallery_lantern_lime : SliceStack = build_gallery_lantern(
  c_green, c_lime, c_yellow, c_white,
)

///|
fn build_gallery_lantern(
  p0 : Int32,
  p1 : Int32,
  p2 : Int32,
  p3 : Int32,
) -> SliceStack {
  let st = build_sprite_sphere(7, 7, p0, p1, p2, p3, 0)
  showcase_emissive_all(st, 150)
  st
}

///|
fn build_gallery_stage() -> Stage {
  let st = Stage::new(g_gallery_light)
  // polished low dais and pedestal
  let dais = StageEntity::new(g_gallery_dais)
  dais.set_pos(0.0, 4.0, 0.0)
  dais.set_scale(2, 0.9)
  dais.set_material(StackMaterial::new(0.3, 18.0, 0.0, 2))
  dais.set_sort_bias(-9000.0)
  ignore(st.add(dais))
  let ped = StageEntity::new(g_gallery_pedestal)
  ped.set_pos(0.0, 4.0, 1.0)
  ped.set_scale(2, 0.9)
  ped.set_material(StackMaterial::new(0.2, 12.0, 0.0, 3))
  ped.set_shadow(16.0, 100)
  ignore(st.add(ped))
  // four columns around the rotunda
  let cols = FixedArray::from_array([
    -76.0, -30.0, 76.0, -30.0, -98.0, 46.0, 98.0, 46.0,
  ])
  let mut i = 0
  while i < 4 {
    let e = StageEntity::new(g_gallery_column)
    e.set_pos(cols[i * 2], cols[i * 2 + 1], 0.0)
    e.set_scale(2, 0.86)
    e.set_material(StackMaterial::new(0.14, 10.0, 0.12, 3))
    e.set_shadow(11.0, 96)
    ignore(st.add(e))
    i += 1
  }
  // central floating glass orb
  let orb = StageEntity::new(g_gallery_glass)
  orb.set_pos(0.0, 4.0, 10.0)
  orb.set_scale(2, 0.84)
  orb.set_material(StackMaterial::new(0.55, 18.0, 0.2, 4))
  orb.set_shadow(14.0, 110)
  ignore(st.add(orb))
  // three orbiting emissive lantern orbs
  let lant_a = StageEntity::new(g_gallery_lantern_cyan)
  lant_a.set_scale(2, 0.85)
  lant_a.set_material(StackMaterial::new(0.1, 4.0, 0.45, 3))
  ignore(st.add(lant_a))
  let lant_b = StageEntity::new(g_gallery_lantern_amber)
  lant_b.set_scale(2, 0.85)
  lant_b.set_material(StackMaterial::new(0.1, 4.0, 0.45, 3))
  ignore(st.add(lant_b))
  let lant_c = StageEntity::new(g_gallery_lantern_lime)
  lant_c.set_scale(2, 0.85)
  lant_c.set_material(StackMaterial::new(0.1, 4.0, 0.45, 3))
  ignore(st.add(lant_c))
  // indices: 0 dais, 1 pedestal, 2..5 columns, 6 glass, 7..9 lanterns
  st
}

///|
fn render_showcase_gallery(t : Double) -> Unit {
  showcase_draw_gallery(
    g_gallery_surface,
    ShowcaseParams::default(),
    t,
    g_showcase_render_context,
  )
}
