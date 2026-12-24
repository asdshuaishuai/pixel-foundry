///|
test "pxs 2D scene: sprite clips, baked background ops and track frame events" {
  let src = "palette p { k #1a1c2c w #f4f4f4 r #b13e53 }\n" +
    "sprite a palette=p { \"ww\" \"ww\" }\n" +
    "sprite b palette=p { \"rr\" \"rr\" }\n" +
    "clip c {\n  frames a b\n  durations 0.5 0.5\n  loop loop\n}\n" +
    "scene s 16x12 space=2d {\n" +
    "  backdrop gradient from=k to=k\n" +
    "  backdrop rect x=0 y=0 w=2 h=1 color=r alpha=255\n" +
    "  entity e clip=c at=(2,2) scale=1 outline=false\n" +
    "  entity fixed sprite=a at=(10,1) scale=1 outline=false\n" +
    "  track e events { 1 \"HIT\" 7 }\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      assert_eq(scene.width, 16)
      assert_eq(scene.height, 12)
      assert_eq(scene.space, SPACE_2D)
      assert_eq(scene.entities.length(), 2)
      assert_eq(dsl_scene_active_event(scene, 0.2), "")
      assert_eq(dsl_scene_active_event(scene, 0.7), "HIT")
      dsl_render_scene(scene, 0.2)
      assert_eq(scene.surface.get_pixel(2, 2), rgb(244, 244, 244))
      assert_eq(scene.surface.get_pixel(0, 0), rgb(177, 62, 83))
      assert_eq(scene.surface.get_pixel(10, 1), rgb(244, 244, 244))
      dsl_render_scene(scene, 0.7)
      assert_eq(scene.surface.get_pixel(2, 2), rgb(177, 62, 83))
      assert_eq(scene.surface.get_pixel(10, 1), rgb(244, 244, 244))
      assert_eq(scene.surface.get_pixel(15, 11), rgb(26, 28, 44))
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}
///|
test "stage billboard sprites: y-sort front wins, shadows and camera projection" {
  let cam = OrbitCamera::new(32.0, 32.0, 0.0, 1.0, 1.0)
  let p = cam.project(4.0, 6.0, 2.0)
  assert_eq(p.x, 36.0)
  assert_eq(p.y, 36.0)
  cam.set_origin(10.0, 20.0)
  cam.set_orbit(0.0, 0.5)
  cam.set_target(4.0, 6.0)
  let p2 = cam.project(4.0, 6.0, 0.0)
  assert_eq(p2.x, 10.0)
  assert_eq(p2.y, 20.0)
  let make = fn(color : Int32) -> Sprite2D {
    let s = Surface::new(4, 4)
    s.fill_rect(0, 0, 4, 4, color)
    Sprite2D::from_surface(s)
  }
  let green = make(rgb(0, 200, 0))
  let red = make(rgb(200, 0, 0))
  let stage = Stage::new({ x: 0.0, y: 0.0, z: 1.0, ambient: 1.0, })
  let far = StageEntity::from_sprite(green)
  far.set_pos(0.0, 0.0, 0.0)
  far.set_scale(2, 1.0)
  far.set_outlined(false)
  far.set_shadow(8.0, 120)
  ignore(stage.add(far))
  let near = StageEntity::from_sprite(red)
  near.set_pos(0.0, 4.0, 0.0)
  near.set_scale(2, 1.0)
  near.set_outlined(false)
  ignore(stage.add(near))
  let surf = Surface::new(64, 64)
  let scratch = Surface::new(64, 64)
  let cam2 = OrbitCamera::new(32.0, 32.0, 0.0, 1.0, 1.0)
  render_stage(surf, scratch, stage, cam2, 0.0, rgb(26, 28, 44))
  // red billboard is nearer (larger y) and must win the overlap
  assert_eq(surf.get_pixel(32, 30), rgb(200, 0, 0))
  // shadow footprint (alpha-blended ink) exists beside the sprite silhouette
  assert_true(alpha_of(surf.get_pixel(25, 32)) > 0)
  // setter smoke: scale/sway/shadow/sort_bias mutate StageEntity through Stage
  stage.set_scale(1, 3, 0.8)
  stage.set_sway(0, 1.0, 0.5)
  stage.set_shadow(0, 6.0, 90)
  stage.set_sort_bias(0, -20000.0)
  stage.set_material(0, StackMaterial::new(0.2, 8.0, 0.1, 2))
}

///|
test "pxs 2.5D and 3D scenes: slice/carve models, shapes, materials and rendering" {
  let src2 = "palette p { k #1a1c2c w #f4f4f4 r #b13e53 c #41a6f6 }\n" +
    "sprite s0 palette=p { \"ww\" \"ww\" }\n" +
    "sprite s1 palette=p { \"rr\" \"rr\" }\n" +
    "sprite hero palette=p { \"ww\" \"rr\" }\n" +
    "clip walk {\n  frames hero\n  durations 0.2\n  loop loop\n}\n" +
    "model crate {\n  slices s0 s1\n  normals\n  material specular=0.2 shine=8 rim=0.1 bands=2\n}\n" +
    "model boxy {\n  box w=6 h=6 slices=3 colors=(k,w,r,c)\n  normals\n}\n" +
    "scene s 64x48 space=2.5d {\n" +
    "  camera oblique origin=32,32 elevation=0.62 zoom=1 target=0,0\n" +
    "  light dir=(-0.4,-0.3,0.85) ambient=0.5\n" +
    "  backdrop gradient from=k to=k\n" +
    "  entity crate model=crate at=(0,0,0) scale=2 spacing=0.9 shadow=5 outline=false\n" +
    "  entity box model=boxy at=(-14,0,0) scale=2 spacing=0.9 shadow=5 outline=false\n" +
    "  entity hero clip=walk at=(14,10,0) scale=2 shadow=4 outline=true lit=false\n" +
    "  track hero events { 0 \"WALK\" 1 }\n" +
    "}\n"
  match dsl_compile_source(src2, 0, 0) {
    Ok(scene) => {
      assert_eq(scene.space, SPACE_25D)
      assert_eq(scene.entities.length(), 3)
      match scene.entities[0].model_frames {
        Some(frames) => {
          assert_eq(frames.length(), 1)
          assert_eq(frames[0].count, 2)
        }
        None => assert_true(false)
      }
      assert_eq(dsl_scene_active_event(scene, 0.1), "WALK")
      dsl_render_scene(scene, 0.1)
      let mut non_bg = 0
      for y in 0..<48 {
        for x in 0..<64 {
          let c = scene.surface.get_pixel(x, y)
          if c != rgb(26, 28, 44) && alpha_of(c) != 0 {
            non_bg += 1
          }
        }
      }
      assert_true(non_bg > 30)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
  // 3D: slices + carve (four views) + shape generator, material/emissive
  let src3 = "palette p { k #1a1c2c w #f4f4f4 r #b13e53 c #41a6f6 o #ef7d57 y #ffcd75 }\n" +
    "sprite top palette=p { \"kwwk\" \"wyyw\" \"wyyw\" \"kwwk\" }\n" +
    "sprite side palette=p { \"kwwk\" \"oyyo\" \"kwwk\" }\n" +
    "sprite front palette=p { \"kwwk\" \"oyyo\" \"kwwk\" }\n" +
    "sprite back palette=p { \"kwwk\" \"oyyo\" \"kwwk\" }\n" +
    "sprite lay0 palette=p { \"kwwk\" \"wrrw\" \"wrrw\" \"kwwk\" }\n" +
    "sprite lay1 palette=p { \"kwwk\" \"wccw\" \"wccw\" \"kwwk\" }\n" +
    "model carved {\n  carve top=top side=side front=front back=back\n  normals\n  emissive y 200\n  material specular=0.2 shine=8 rim=0.1 bands=2\n}\n" +
    "model layered {\n  slices lay0 lay1\n  normals\n}\n" +
    "model orb {\n  sphere size=7 slices=7 colors=(o,y,w,w) style=metal\n  material specular=0.5 shine=10 rim=0.2\n}\n" +
    "scene s 64x48 space=3d {\n" +
    "  camera orbit origin=32,32 yaw=\"0.2+t*0.5\" elevation=0.72 zoom=1 target=0,0\n" +
    "  light dir=(-0.4,-0.3,0.86) ambient=0.4\n" +
    "  backdrop gradient from=k to=k\n" +
    "  entity carved model=carved at=(-8,0,0) scale=2 spacing=0.9 shadow=6\n" +
    "  entity layered model=layered at=(0,0,0) scale=2 spacing=0.9 shadow=6\n" +
    "  entity orb model=orb at=(8,0,0) scale=2 spacing=0.85 shadow=6\n" +
    "}\n"
  match dsl_compile_source(src3, 0, 0) {
    Ok(scene) => {
      assert_eq(scene.space, SPACE_3D)
      assert_eq(scene.entities.length(), 3)
      match scene.entities[0].model_frames {
        Some(frames) => assert_eq(frames[0].count, 3)
        None => assert_true(false)
      }
      match scene.entities[1].model_frames {
        Some(frames) => assert_eq(frames[0].count, 2)
        None => assert_true(false)
      }
      dsl_render_scene(scene, 0.3)
      let mut lit = 0
      for y in 0..<48 {
        for x in 0..<64 {
          if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
            lit += 1
          }
        }
      }
      assert_true(lit > 40)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
fn stage_test_solid_stack(
  w : Int32,
  h : Int32,
  count : Int32,
  color : Int32,
) -> SliceStack {
  let stack = SliceStack::new(w, h, count)
  for z in 0..<count {
    for y in 0..<h {
      for x in 0..<w {
        stack.set(z, x, y, color)
      }
    }
  }
  stack
}

///|
test "stage depth: ry primary key orders z-lifted stacks at 0.62 and 0.72" {
  let red = rgb(220, 0, 0)
  let green = rgb(0, 200, 0)
  let elevations : Array[Double] = [0.62, 0.72]
  for elev in elevations {
    let stage = Stage::new({ x: 0.0, y: 0.0, z: 1.0, ambient: 1.0, })
    let a = StageEntity::new(stage_test_solid_stack(5, 5, 20, red))
    a.set_pos(0.0, 0.0, 10.0)
    a.set_scale(1, 1.0)
    a.set_outlined(false)
    ignore(stage.add(a))
    let b = StageEntity::new(stage_test_solid_stack(5, 5, 20, green))
    b.set_pos(0.0, 1.0, 0.0)
    b.set_scale(1, 1.0)
    b.set_outlined(false)
    ignore(stage.add(b))
    let surf = Surface::new(64, 68)
    let scratch = Surface::new(64, 68)
    let cam = OrbitCamera::new(32.0, 32.0, 0.0, elev, 1.0)
    render_stage(surf, scratch, stage, cam, 0.0, rgb(26, 28, 44))
    // Larger ry (green) paints over the overlap; red stays visible above.
    assert_eq(surf.get_pixel(32, 10), red)
    assert_eq(surf.get_pixel(32, 14), green)
    assert_eq(surf.get_pixel(32, 20), green)
    assert_eq(surf.get_pixel(32, 30), green)
    assert_eq(surf.get_pixel(32, 0), TRANSPARENT)
  }
}

///|
test "rig painter order: wy primary, wz tie-break" {
  let red = rgb(220, 0, 0)
  let green = rgb(0, 200, 0)
  let part_a = RigPart::new(
    stage_test_solid_stack(1, 1, 20, red),
    -1,
    0.0,
    0.0,
    10.0,
    0.0,
    0.0,
    0.0,
  )
  let part_b = RigPart::new(
    stage_test_solid_stack(1, 1, 20, green),
    -1,
    0.0,
    1.0,
    0.0,
    0.0,
    0.0,
    0.0,
  )
  let rig = Rig::new(FixedArray::from_array([part_a, part_b]))
  let surf = Surface::new(64, 68)
  draw_rig(surf, rig, 32.0, 32.0, 0.0, 1.0, 0.5, 2)
  assert_eq(surf.get_pixel(32, 10), red)
  assert_eq(surf.get_pixel(32, 18), green)
  assert_eq(surf.get_pixel(32, 30), green)
}

///|
test "camera zoom keeps z and slice lift in pixel units" {
  let red = rgb(220, 0, 0)
  let green = rgb(0, 200, 0)
  let zooms : Array[Double] = [0.72, 1.0, 2.0]
  for zoom in zooms {
    let stage = Stage::new({ x: 0.0, y: 0.0, z: 1.0, ambient: 1.0, })
    let base = StageEntity::new(stage_test_solid_stack(1, 1, 4, red))
    base.set_pos(0.0, 0.0, 0.0)
    base.set_scale(3, 0.85)
    base.set_outlined(false)
    ignore(stage.add(base))
    // 4-layer stack top lift = round(3 * 0.85 * 3) = 8 px.
    let roof = StageEntity::new(stage_test_solid_stack(1, 1, 1, green))
    roof.set_pos(0.0, 0.0, 8.0)
    roof.set_scale(3, 0.85)
    roof.set_outlined(false)
    ignore(stage.add(roof))
    let surf = Surface::new(64, 64)
    let scratch = Surface::new(64, 64)
    let cam = OrbitCamera::new(32.0, 32.0, 0.0, 0.7, zoom)
    render_stage(surf, scratch, stage, cam, 0.0, rgb(26, 28, 44))
    assert_eq(surf.get_pixel(32, 24), green)
    assert_eq(surf.get_pixel(32, 29), red)
    assert_eq(surf.get_pixel(32, 32), red)
  }
}

///|
test "pxs scene zoom expression keeps roof aligned with stack top" {
  let src = "palette p { k #101020 r #d00000 g #00c800 }\n" +
    "model base {\n  box w=3 h=3 slices=4 colors=(r,r,r,r)\n}\n" +
    "model cap {\n  box w=3 h=3 slices=1 colors=(g,g,g,g)\n}\n" +
    "scene s 64x48 space=3d {\n" +
    "  camera orbit origin=32,32 yaw=0 elevation=0.7 zoom=\"1.5+0.5*sin(t*2)\" target=0,0\n" +
    "  backdrop gradient from=k to=k\n" +
    "  entity base model=base at=(0,0,0) scale=1 spacing=2 outline=false lit=false\n" +
    "  entity cap model=cap at=(0,0,6) scale=1 spacing=2 outline=false lit=false\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      let times : Array[Double] = [0.0, 0.35, 0.8, 1.6]
      for t in times {
        dsl_render_scene(scene, t)
        assert_eq(scene.surface.get_pixel(32, 26), rgb(0, 200, 0))
        assert_eq(scene.surface.get_pixel(32, 32), rgb(208, 0, 0))
      }
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
fn stage_test_light_surface(lx : Double, ly : Double, lz : Double) -> Surface {
  let stage = Stage::new({ x: lx, y: ly, z: lz, ambient: 0.35, })
  let lit_stack = stage_test_solid_stack(5, 5, 4, rgb(130, 80, 60))
  lit_stack.build_normals()
  let e1 = StageEntity::new(lit_stack)
  e1.set_pos(-10.0, 0.0, 3.0)
  e1.set_scale(2, 0.9)
  e1.set_material(StackMaterial::new(0.25, 8.0, 0.15, 2))
  e1.set_outlined(false)
  e1.set_shadow(8.0, 130)
  ignore(stage.add(e1))
  let tx_stack = stage_test_solid_stack(5, 5, 4, rgb(80, 140, 180))
  tx_stack.build_normals()
  let e2 = StageEntity::new(tx_stack)
  e2.set_pos(10.0, 2.0, 3.0)
  e2.set_scale(2, 0.9)
  e2.set_pbr(Some(StackPbrMaterial::new(0.2, 0.35, 0.15, 0.1)))
  e2.set_transmittance(Some(StackTransmittanceSettings::new(32, 4, 0.2, 0.25)))
  e2.set_outlined(false)
  e2.set_shadow(8.0, 130)
  ignore(stage.add(e2))
  let surf = Surface::new(96, 72)
  let scratch = Surface::new(96, 72)
  let cam = OrbitCamera::new(48.0, 44.0, 0.25, 0.72, 1.0)
  render_stage(surf, scratch, stage, cam, 0.0, rgb(20, 20, 24))
  surf
}

///|
test "stage light direction length does not change shadow, lighting or transmittance" {
  let a = stage_test_light_surface(-0.4, -0.3, 0.85)
  let b = stage_test_light_surface(-0.8, -0.6, 1.7)
  let mut visible_pixels = 0
  for i in 0..<a.pixels.length() {
    if a.pixels[i] != b.pixels[i] {
      assert_eq(a.pixels[i], b.pixels[i])
    }
    if alpha_of(a.pixels[i]) != 0 {
      visible_pixels += 1
    }
  }
  assert_true(visible_pixels > 100)
}

///|
test "pxs stage entity outline_color overrides ink for billboard, model and rig" {
  let src = "palette p { k #101020 w #ffffff r #ff0000 }\n" +
    "sprite spr palette=p { \"ww\" \"ww\" }\n" +
    "model box { box w=5 h=5 slices=2 colors=(w,w,w,w) }\n" +
    "rig bot {\n  part body model=box offset=(0,0,0) pivot=(0,0) yaw=0\n}\n" +
    "scene demo 96x64 space=3d {\n" +
    "  camera orbit origin=48,48 yaw=0 elevation=0.72 zoom=1 target=0,0\n" +
    "  light dir=(0,0,1) ambient=1\n" +
    "  backdrop gradient from=k to=k\n" +
    "  entity bill sprite=spr at=(-26,0,0) scale=2 outline=true outline_color=r\n" +
    "  entity boxy model=box at=(0,0,0) scale=2 outline=true outline_color=r\n" +
    "  entity bot rig=bot at=(26,0,2) scale=2 outline=true outline_color=r\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.0)
      let mut red = 0
      let mut ink = 0
      for i in 0..<scene.surface.pixels.length() {
        let c = scene.surface.pixels[i]
        if c == rgb(255, 0, 0) {
          red += 1
        }
        if c == rgb(26, 28, 44) {
          ink += 1
        }
      }
      assert_true(red > 30)
      assert_eq(ink, 0)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs 2d entity outline_color keeps per-entity colour" {
  let src = "palette p { k #101020 w #ffffff r #ff0000 }\n" +
    "sprite a palette=p { \"ww\" \"ww\" }\n" +
    "scene s 32x32 space=2d {\n" +
    "  backdrop rect x=0 y=0 w=32 h=32 color=k alpha=255\n" +
    "  entity e sprite=a at=(10,10) scale=2 outline=true outline_color=r\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.0)
      assert_eq(scene.surface.get_pixel(10, 10), rgb(255, 255, 255))
      assert_eq(scene.surface.get_pixel(9, 10), rgb(255, 0, 0))
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "stage outline fallback and per-entity override" {
  let sp = Surface::new(4, 4)
  sp.fill_rect(0, 0, 4, 4, rgb(255, 255, 255))
  let sprite = Sprite2D::from_surface(sp)
  let stage = Stage::new({ x: 0.0, y: 0.0, z: 1.0, ambient: 1.0, })
  let e = StageEntity::from_sprite(sprite)
  e.set_pos(0.0, 0.0, 0.0)
  e.set_scale(2, 1.0)
  ignore(stage.add(e))
  let cam = OrbitCamera::new(32.0, 32.0, 0.0, 0.72, 1.0)
  let surf = Surface::new(64, 64)
  let scratch = Surface::new(64, 64)
  render_stage(surf, scratch, stage, cam, 0.0, rgb(0, 255, 0))
  let mut green = 0
  for i in 0..<surf.pixels.length() {
    if surf.pixels[i] == rgb(0, 255, 0) {
      green += 1
    }
  }
  assert_true(green > 0)
  stage.set_outline_color(0, rgb(255, 0, 0))
  let surf2 = Surface::new(64, 64)
  render_stage(surf2, scratch, stage, cam, 0.0, rgb(0, 255, 0))
  let mut red2 = 0
  for i in 0..<surf2.pixels.length() {
    if surf2.pixels[i] == rgb(255, 0, 0) {
      red2 += 1
    }
  }
  assert_true(red2 > 0)
}
///|
fn dsl_budget_test_compiler() -> Compiler {
  {
    doc: DslDocument::new(),
    colors: [],
    palettes: [],
    sprites: [],
    arts: [],
    materials: [],
    models: [],
    rigs: [],
    clips: [],
    names: [],
    name_origins: [],
    name_kinds: [],
    errors: [],
    err: None,
    alloc_bytes: 0L,
    generation_bytes: 0L,
    alloc_peak_bytes: 0L,
  }
}

///|
test "pxs allocation budget: framebuffer accounting and Int64 guards" {
  match dsl_compile_source("scene s 16x12 space=2d {}\n", 0, 0) {
    Err(_) => assert_true(false)
    Ok(scene) => assert_eq(scene.alloc_bytes, 1536L)
  }
  let cumulative = dsl_budget_test_compiler()
  assert_true(
    compiler_charge_retained_alloc(
      cumulative,
      DSL_ALLOC_BUDGET_BYTES,
      1,
      1,
      "cumulative budget",
    ),
  )
  assert_true(
    !compiler_charge_retained_alloc(cumulative, 1L, 1, 1, "cumulative overflow"),
  )
  assert_true(cumulative.errors[0].message.contains("cumulative"))
  let peak = dsl_budget_test_compiler()
  assert_true(
    compiler_charge_alloc(peak, DSL_ALLOC_PEAK_BYTES, 1, 1, "peak budget"),
  )
  assert_true(!compiler_charge_alloc(peak, 1L, 1, 1, "peak overflow"))
  assert_true(peak.errors[0].message.contains("peak"))
}