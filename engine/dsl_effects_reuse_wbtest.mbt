///|
test "pxs particles: deterministic motion, front/back layering, 3D projection and diagnostics" {
  let src = "palette p { k #1a1c2c w #f4f4f4 r #b13e53 y #ffcd75 o #ef7d57 }\n" +
    "sprite sq palette=p { \"wwww\" \"wwww\" \"wwww\" \"wwww\" }\n" +
    "scene s 32x24 space=2d {\n" +
    "  backdrop gradient from=k to=k\n" +
    "  particle dust {\n" +
    "    count=12\n" +
    "    seed=3\n" +
    "    life=1.0\n" +
    "    origin=(16,12)\n" +
    "    spawn=(10,6,0)\n" +
    "    velocity=(4,0,0)\n" +
    "    spread=(2,1,0)\n" +
    "    gravity=(0,0,0)\n" +
    "    size=1\n" +
    "    color=y\n" +
    "    color2=o\n" +
    "    alpha=255\n" +
    "    layer=front\n" +
    "  }\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      assert_eq(scene.particles.length(), 1)
      dsl_render_scene(scene, 0.37)
      let snap1 = snapshot_surface(scene.surface)
      let mut colored = 0
      for y in 0..<24 {
        for x in 0..<32 {
          if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
            colored += 1
          }
        }
      }
      assert_true(colored > 0)
      dsl_render_scene(scene, 0.37)
      assert_true(snapshot_equal(snap1, snapshot_surface(scene.surface)))
      dsl_render_scene(scene, 0.83)
      assert_true(!snapshot_equal(snap1, snapshot_surface(scene.surface)))
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
  // layer=front draws after entities; layer=back is covered by the entity
  let mkLayer = fn(layer : String) -> String {
    "palette p { k #1a1c2c w #f4f4f4 r #b13e53 }\n" +
    "sprite sq palette=p { \"wwww\" \"wwww\" \"wwww\" \"wwww\" }\n" +
    "scene s 16x12 space=2d {\n" +
    "  backdrop gradient from=k to=k\n" +
    "  particle p {\n" +
    "    count=16\n" +
    "    seed=1\n" +
    "    life=0.8\n" +
    "    origin=(1,1,0)\n" +
    "    size=4\n" +
    "    color=r\n" +
    "    color2=r\n" +
    "    alpha=255\n" +
    "    layer=" +
    layer +
    "\n" +
    "  }\n" +
    "  entity e sprite=sq at=(0,0) scale=1 outline=false\n" +
    "}\n"
  }
  match dsl_compile_source(mkLayer("front"), 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.4)
      assert_true(scene.surface.get_pixel(0, 0) != rgb(244, 244, 244))
    }
    Err(_) => assert_true(false)
  }
  match dsl_compile_source(mkLayer("back"), 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.4)
      assert_eq(scene.surface.get_pixel(0, 0), rgb(244, 244, 244))
    }
    Err(_) => assert_true(false)
  }
  // 3D particle projection through OrbitCamera
  let src3 = "palette p { k #1a1c2c y #ffcd75 o #ef7d57 }\n" +
    "scene s 64x48 space=3d {\n" +
    "  camera orbit origin=32,32 yaw=0.3 elevation=0.7 zoom=1 target=0,0\n" +
    "  backdrop gradient from=k to=k\n" +
    "  particle p {\n" +
    "    count=18\n" +
    "    seed=2\n" +
    "    life=1.2\n" +
    "    origin=(0,0,20)\n" +
    "    spawn=(8,8,4)\n" +
    "    velocity=(0,0,4)\n" +
    "    spread=(3,3,6)\n" +
    "    gravity=(0,0,-6)\n" +
    "    size=2\n" +
    "    color=y\n" +
    "    color2=o\n" +
    "    layer=front\n" +
    "  }\n" +
    "}\n"
  match dsl_compile_source(src3, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.5)
      let mut colored = 0
      for y in 0..<48 {
        for x in 0..<64 {
          if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
            colored += 1
          }
        }
      }
      assert_true(colored > 0)
    }
    Err(_) => assert_true(false)
  }
  // diagnostics: count=0 and invalid layer
  let badCount = "palette p { k #1a1c2c }\nscene s 16x12 space=2d {\n  backdrop gradient from=k to=k\n" +
    "  particle p {\n    count=0\n  }\n}\n"
  match dsl_compile_source(badCount, 0, 0) {
    Err(e) => assert_true(e.text().contains("particle count"))
    Ok(_) => assert_true(false)
  }
  let badLayer = "palette p { k #1a1c2c }\nscene s 16x12 space=2d {\n  backdrop gradient from=k to=k\n" +
    "  particle p {\n    layer=middle\n  }\n}\n"
  match dsl_parse(badLayer) {
    Err(e) => assert_true(e.text().contains("layer must be front or back"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs effect block: vignette, scanlines, tint and diagnostics" {
  let vig = "palette p { w #f4f4f4 r #b13e53 }\n" +
    "scene s 16x12 space=2d {\n" +
    "  backdrop gradient from=w to=w\n" +
    "  effect {\n    vignette=255\n    scanlines=0\n  }\n" +
    "}\n"
  match dsl_compile_source(vig, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.2)
      let center = scene.surface.get_pixel(8, 6)
      let corner = scene.surface.get_pixel(0, 0)
      assert_eq(center, rgb(244, 244, 244))
      assert_true(red_of(corner) < red_of(center))
      assert_true(alpha_of(corner) == 255)
    }
    Err(_) => assert_true(false)
  }
  let scan = "palette p { w #f4f4f4 }\n" +
    "scene s 16x12 space=2d {\n" +
    "  backdrop gradient from=w to=w\n" +
    "  effect {\n    vignette=0\n    scanlines=200\n  }\n" +
    "}\n"
  match dsl_compile_source(scan, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.2)
      assert_eq(scene.surface.get_pixel(8, 0), rgb(244, 244, 244))
      let odd = scene.surface.get_pixel(8, 1)
      assert_true(red_of(odd) < 244)
    }
    Err(_) => assert_true(false)
  }
  let tint = "palette p { w #f4f4f4 r #b13e53 }\n" +
    "scene s 16x12 space=2d {\n" +
    "  backdrop gradient from=w to=w\n" +
    "  effect {\n    tint=r\n    tint_alpha=255\n  }\n" +
    "}\n"
  match dsl_compile_source(tint, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.2)
      assert_eq(scene.surface.get_pixel(8, 6), rgb(177, 62, 83))
    }
    Err(_) => assert_true(false)
  }
  let bad = "palette p { w #f4f4f4 }\n" +
    "scene s 16x12 space=2d {\n  backdrop gradient from=w to=w\n" +
    "  effect {\n    bloom=1\n  }\n}\n"
  match dsl_parse(bad) {
    Err(e) => assert_true(e.text().contains("unknown effect field 'bloom'"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs multi-scene: shared assets, scene indexing and diagnostics" {
  let src = "palette p { k #1a1c2c w #f4f4f4 r #b13e53 o #ef7d57 }\n" +
    "sprite sq palette=p { \"ww\" \"ww\" }\n" +
    "model orb {\n  sphere size=5 slices=5 colors=(o,o,o,o) style=smooth\n  normals\n}\n" +
    "rig demo { part body model=orb offset=(0,0,0) pivot=(0,0) yaw=0 }\n" +
    "scene one 16x12 space=2d {\n  backdrop gradient from=k to=k\n  entity e sprite=sq at=(2,2) scale=1 outline=false\n}\n" +
    "scene two 32x24 space=3d {\n  camera orbit origin=16,12 yaw=0.2 elevation=0.7 zoom=1 target=0,0\n" +
    "  light dir=(-0.4,-0.3,0.86) ambient=0.4\n  backdrop gradient from=k to=k\n" +
    "  entity r rig=demo at=(0,0,4) scale=2 spacing=0.8 shadow=4\n}\n"
  match dsl_parse(src) {
    Ok(doc) => assert_eq(doc.scenes.length(), 2)
    Err(_) => assert_true(false)
  }
  match dsl_compile_source_at(src, 0, 0, 0) {
    Ok(s0) => {
      assert_eq(s0.width, 16)
      assert_eq(s0.space, SPACE_2D)
      dsl_render_scene(s0, 0.2)
      assert_eq(s0.surface.get_pixel(2, 2), rgb(244, 244, 244))
    }
    Err(_) => assert_true(false)
  }
  match dsl_compile_source_at(src, 1, 0, 0) {
    Ok(s1) => {
      assert_eq(s1.width, 32)
      assert_eq(s1.height, 24)
      assert_eq(s1.space, SPACE_3D)
      dsl_render_scene(s1, 0.2)
      let mut colored = 0
      for y in 0..<24 {
        for x in 0..<32 {
          if s1.surface.get_pixel(x, y) != rgb(26, 28, 44) {
            colored += 1
          }
        }
      }
      assert_true(colored > 10)
    }
    Err(_) => assert_true(false)
  }
  // default pf_dsl_load path remains scene 0
  match dsl_compile_source(src, 0, 0) {
    Ok(s0) => assert_eq(s0.width, 16)
    Err(_) => assert_true(false)
  }
  match dsl_compile_source_at(src, 2, 0, 0) {
    Err(e) => assert_true(e.text().contains("out of range"))
    Ok(_) => assert_true(false)
  }
  match
    dsl_compile_source_at(
      "scene x 16x12 space=2d {}\nscene y 16x12 space=2d {}\n", 5, 0, 0,
    ) {
    Err(e) => assert_true(e.text().contains("out of range"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs pattern backdrop defaults to scale 8 and preserves explicit scale 1" {
  let default_source =
    #|scene s 16x12 space=2d {
    #|  backdrop pattern x=0 y=0 w=16 h=12 color=k color2=w kind=checker
    #|}
    #|
  let explicit_source =
    #|scene s 16x12 space=2d {
    #|  backdrop pattern x=0 y=0 w=16 h=12 color=k color2=w kind=checker scale=1
    #|}
    #|
  match dsl_parse(default_source) {
    Err(_) => assert_true(false)
    Ok(doc) => assert_eq(doc.scenes[0].backdrops[0].scale, 8)
  }
  match dsl_parse(explicit_source) {
    Err(_) => assert_true(false)
    Ok(doc) => assert_eq(doc.scenes[0].backdrops[0].scale, 1)
  }
}

///|
test "pxs diagnostics: independent scene semantic errors aggregate" {
  let source =
    #|palette p { k #1a1c2c }
    #|scene s 16x12 space=2d {
    #|  backdrop gradient from=missing to=k
    #|  backdrop rect color=also_missing x=0 y=0 w=2 h=2
    #|  particle a {
    #|    count=0
    #|    color=k
    #|  }
    #|  particle b {
    #|    count=1
    #|    color=k
    #|    halo=65
    #|  }
    #|  effect {
    #|    tint=missing
    #|  }
    #|  track absent events { 0 "X" 1 }
    #|}
    #|
  match dsl_compile_source(source, 0, 0) {
    Err(error) => {
      let text = error.text()
      assert_true(text.contains("unknown colour 'missing'"))
      assert_true(text.contains("unknown colour 'also_missing'"))
      assert_true(text.contains("particle count"))
      assert_true(text.contains("particle halo"))
      assert_true(text.contains("track target entity 'absent' not found"))
    }
    Ok(_) => assert_true(false)
  }
}
