///|
let g_city_light : StackLight = { x: -0.42, y: -0.25, z: 0.85, ambient: 0.42, }

///|
/// helper: place a stage entity so its base lands at screen (sx, sy) for a
/// chosen world height z (camera fixed at origin 160,112, yaw 0, elev 0.62).
fn city_set_screen_pos(
  stage : Stage,
  idx : Int32,
  sx : Double,
  sy : Double,
  z : Double,
) -> Unit {
  let wx = sx - 160.0
  let wy = (sy - 112.0 + z) / 0.62
  stage.set_pos(idx, wx, wy, z)
}

///|
fn build_city_stage() -> Stage {
  let st = Stage::new(g_city_light)
  // static houses: models and per-house screen placement
  let models = FixedArray::from_array([
    g_city_castle, g_city_house_a, g_city_house_b, g_city_tower, g_city_house_c,
    g_city_house_a, g_city_house_b, g_city_house_c, g_city_house_b, g_city_house_a,
    g_city_house_c,
  ])
  let hx = FixedArray::from_array([
    88.0, 60.0, 108.0, 102.0, 36.0, 70.0, 90.0, 128.0, 20.0, 54.0, 122.0,
  ])
  let hy = FixedArray::from_array([
    73.0, 81.0, 82.0, 73.0, 94.0, 94.0, 95.0, 96.0, 106.0, 107.0, 108.0,
  ])
  let hr = FixedArray::from_array([
    10.0, 8.0, 8.0, 7.0, 7.0, 8.0, 8.0, 7.0, 8.0, 8.0, 7.0,
  ])
  for i in 0..<11 {
    let e = StageEntity::new(models[i])
    let wx = hx[i] - 160.0
    let wy = (hy[i] - 112.0) / 0.62
    e.set_pos(wx, wy, 0.0)
    e.set_scale(2, 0.92)
    e.set_material(StackMaterial::new(0.16, 7.0, 0.16, 3))
    e.set_shadow(hr[i], 96)
    ignore(st.add(e))
  }
  // lighthouse on the harbour mole (base around screen 286, 118)
  let lh = StageEntity::new(g_city_lighthouse)
  let lwx = 286.0 - 160.0
  let lwy = (118.0 - 112.0) / 0.62
  lh.set_pos(lwx, lwy, 0.0)
  lh.set_scale(2, 0.8)
  lh.set_material(StackMaterial::new(0.28, 9.0, 0.3, 0))
  lh.set_shadow(9.0, 80)
  ignore(st.add(lh))
  // boats
  let boat_a = StageEntity::new(g_city_boat_a)
  boat_a.set_scale(2, 0.95)
  boat_a.set_material(StackMaterial::new(0.22, 8.0, 0.18, 3))
  boat_a.set_shadow(0.0, 0)
  ignore(st.add(boat_a))
  let boat_b = StageEntity::new(g_city_boat_b)
  boat_b.set_scale(2, 0.95)
  boat_b.set_material(StackMaterial::new(0.22, 8.0, 0.18, 3))
  boat_b.set_shadow(0.0, 0)
  ignore(st.add(boat_b))
  // floating islands (reuse the carved island stack from Atmosphere)
  let isl_a = StageEntity::new(g_atm_island)
  isl_a.set_scale(2, 0.75)
  isl_a.set_material(StackMaterial::new(0.1, 6.0, 0.2, 3))
  isl_a.set_shadow(0.0, 0)
  ignore(st.add(isl_a))
  let isl_b = StageEntity::new(g_atm_island)
  isl_b.set_scale(1, 0.72)
  isl_b.set_material(StackMaterial::new(0.1, 6.0, 0.2, 3))
  isl_b.set_shadow(0.0, 0)
  ignore(st.add(isl_b))
  // indices: 0..10 houses/tower/castle, 11 lighthouse, 12 boat_a, 13 boat_b, 14 isl_a, 15 isl_b
  st
}

///|
fn render_showcase_city(t : Double) -> Unit {
  showcase_draw_city(
    g_city_surface,
    ShowcaseParams::default(),
    t,
    g_showcase_render_context,
  )
}
