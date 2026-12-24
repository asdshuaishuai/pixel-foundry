///|
/// 06 Palette & Blend Lab: palette remaps and four composite modes.
pub fn labs_draw_blend(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_blend_bg, surface)
  for i in 0..<4 {
    let bob = round_int(@math.sin(t * 1.8 + i.to_double()) * 2.0)
    draw_sprite(
      surface,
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
    draw_circle(surface, cx, 42, 11, base_col, true)
    draw_circle(surface, cx - 3, 39, 5, mix(base_col, c_white, 0.22), true)
    context.blend_layer.clear(TRANSPARENT)
    draw_circle(context.blend_layer, 10, 10, 9, over_col, true)
    draw_circle(
      context.blend_layer,
      8,
      8,
      4,
      mix(over_col, c_yellow, 0.35),
      true,
    )
    blit_surface_mode(surface, context.blend_layer, cx - 10, 32, modes[i])
  }
}

///|
/// 07 Pattern Lab: scrolling checker/brick tiles and a rotating sunburst.
pub fn labs_draw_pattern(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_pattern_bg, surface)
  let off_x = round_int(t * 6.0) % 8
  let off_y = round_int(t * 3.0) % 8
  fill_pattern(
    surface,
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
    surface,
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
      surface,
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
  draw_circle(surface, cx, cy, 3, c_orange, true)
  surface.set_pixel(cx, cy, c_white)
}

///|
fn labs_paint_snapshot_scene(surface : Surface, t : Double) -> Unit {
  surface.clear(mix(c_ink, c_navy, 0.55))
  surface.fill_rect(0, 7, 60, 7, mix(c_navy, c_plum, 0.45))
  surface.fill_rect(0, 14, 60, 6, mix(c_plum, c_red, 0.45))
  surface.fill_rect(0, 20, 60, 6, mix(c_red, c_orange, 0.55))
  let sx = 6 + round_int(t * 9.0) % 46
  draw_circle(surface, sx, 11, 7, with_alpha(c_orange, 55), true)
  draw_circle(surface, sx, 11, 4, c_yellow, true)
  draw_circle(surface, sx - 1, 10, 2, mix(c_yellow, c_white, 0.55), true)
  draw_polygon(
    surface,
    [0, 27, 12, 21, 24, 26, 36, 20, 48, 26, 60, 22, 60, 33, 0, 33],
    mix(c_teal, c_ink, 0.55),
    true,
  )
  surface.fill_rect(0, 30, 60, 10, mix(c_green, c_ink, 0.68))
  dither_rect(surface, 0, 30, 60, 2, mix(c_green, c_teal, 0.35), 0.5)
  let bx = 5 + round_int(t * 11.0) % 50
  let bob = @math.sin(t * 3.2)
  let up = if bob < 0.0 { -bob } else { bob }
  let by = 31 - round_int(up * 8.0)
  draw_ellipse(surface, bx, 36, 4, 1, with_alpha(c_ink, 110), true)
  draw_circle(surface, bx, by, 3, c_cyan, true)
  draw_circle(surface, bx - 1, by - 1, 1, c_ice, true)
  surface.set_pixel(bx + 1, by, c_ink)
  let mut k = 0
  while k < 4 {
    let fx = 6 + k * 13
    let fy = 34 + k % 2
    surface.set_pixel(fx, fy, if k % 2 == 0 { c_yellow } else { c_white })
    surface.set_pixel(fx, fy + 1, c_green)
    k += 1
  }
}

///|
/// 08 Snapshot Lab: quantized live capture and RLE round-trip restore.
pub fn labs_draw_snapshot(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_snapshot_bg, surface)
  let capture_time = @math.floor(t / 0.75) * 0.75
  labs_paint_snapshot_scene(context.snap_live, capture_time)
  let snap = snapshot_surface(context.snap_live)
  let tokens = encode_snapshot(snap)
  let round = match decode_snapshot(tokens) {
    Some(d) => d
    None => snap
  }
  let restored_ok = restore_snapshot(round, context.snap_restored)
  let match_ok = restored_ok &&
    snapshot_equal(snap, snapshot_surface(context.snap_restored))
  labs_paint_snapshot_scene(context.snap_live, t)
  let live_sprite = Sprite2D::from_surface(context.snap_live)
  let saved_sprite = Sprite2D::from_surface(context.snap_restored)
  draw_sprite(surface, live_sprite, 18, 34, 2, false, false)
  draw_sprite(surface, saved_sprite, 182, 34, 2, false, false)
  let label = mix(c_steel, c_slate, 0.25)
  let status = if match_ok { "MATCH" } else { "DIFF" }
  ignore(
    draw_text(
      surface,
      12,
      121,
      "RLE " + tokens.length().to_string() + " TOKENS  ROUNDTRIP " + status,
      label,
      1,
    ),
  )
}

///|
/// 15 PBR Lab: metallic, rough dielectric and coated slice stacks.
pub fn labs_draw_pbr(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_pbr_bg, surface)
  let light : StackLight = {
    x: -0.45 + @math.sin(t * 0.5) * 0.15,
    y: -0.25,
    z: 0.86,
    ambient: 0.22,
  }
  let metal = slice_sphere(
    11,
    11,
    FixedArray::from_array([c_orange, c_yellow, c_white, c_white]),
    STYLE_METAL,
  )
  let dielectric = slice_sphere(
    11,
    11,
    FixedArray::from_array([c_navy, c_blue, c_cyan, c_ice]),
    STYLE_DIELECTRIC,
  )
  let coated = slice_sphere(
    11,
    11,
    FixedArray::from_array([c_red, c_orange, c_yellow, c_white]),
    STYLE_SMOOTH,
  )
  metal.build_normals()
  dielectric.build_normals()
  coated.build_normals()
  draw_stack_pbr_outlined(
    surface,
    context.pbr_scratch,
    metal,
    56.0,
    104.0,
    t * 0.35,
    0.72,
    0.75,
    3,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.95, 0.18, 0.0, 0.1),
    c_ink,
  )
  draw_stack_pbr_outlined(
    surface,
    context.pbr_scratch,
    dielectric,
    160.0,
    104.0,
    -t * 0.28,
    0.72,
    0.75,
    3,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.0, 0.65, 0.0, 0.2),
    c_ink,
  )
  draw_stack_pbr_outlined(
    surface,
    context.pbr_scratch,
    coated,
    264.0,
    104.0,
    t * 0.22,
    0.72,
    0.75,
    3,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.05, 0.38, 0.85, 0.08).with_ibl(0.7),
    c_ink,
  )
}

///|
/// 16 Transmittance Lab: glass, dense volume and area-light soft shadows.
pub fn labs_draw_transmittance(
  surface : Surface,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_transmittance_bg, surface)
  let light : StackLight = {
    x: -0.5 + @math.sin(t * 0.45) * 0.2,
    y: -0.3 + @math.cos(t * 0.35) * 0.12,
    z: 0.82,
    ambient: 0.28,
  }
  let glass = StackTransmittanceSettings::new(48, 4, 0.28, 0.12)
  let dense = StackTransmittanceSettings::new(64, 4, 0.18, 0.55).with_soft_shadow(
    0.45,
  )
  let area = StackTransmittanceSettings::new(64, 8, 0.38, 0.2).with_soft_shadow(
    0.35,
  )
  draw_stack_transmittance_outlined(
    surface,
    context.transmittance_scratch,
    g_trans_glass,
    56.0,
    108.0,
    t * 0.25,
    0.72,
    0.72,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.05, 0.16, 0.9, 0.06).with_ibl(0.35),
    glass,
    c_ink,
  )
  draw_stack_transmittance_outlined(
    surface,
    context.transmittance_scratch,
    g_trans_dense,
    160.0,
    108.0,
    -t * 0.2,
    0.72,
    0.7,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.15, 0.32, 0.35, 0.12),
    dense,
    c_ink,
  )
  draw_stack_transmittance_outlined(
    surface,
    context.transmittance_scratch,
    g_trans_area,
    264.0,
    108.0,
    t * 0.18,
    0.72,
    0.72,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.25, 0.24, 0.55, 0.08).with_ibl(0.5),
    area,
    c_ink,
  )
}
