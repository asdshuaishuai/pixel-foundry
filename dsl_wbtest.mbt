
///|
test "dsl expressions: precedence, functions, vars and diagnostics" {
  match dsl_parse_expr("2 + 3 * 4 - 4 / 2") {
    Ok(e) => assert_eq(dsl_eval(e, 0.0, 0.0), 12.0)
    Err(_) => assert_true(false)
  }
  match dsl_parse_expr("2 + 3 * sin(pi / 2) + tick * 0.5") {
    Ok(e) => assert_eq(dsl_eval(e, 2.0, 10.0), 10.0)
    Err(_) => assert_true(false)
  }
  match dsl_parse_expr("clamp(t * 2, 0, 3) + abs(-4) + min(2, 5) + max(1, 3)") {
    Ok(e) => assert_eq(dsl_eval(e, 1.0, 0.0), 11.0)
    Err(_) => assert_true(false)
  }
  assert_true(dsl_parse_expr("1 +") is Err(_))
  assert_true(dsl_parse_expr("foo(1)") is Err(_))
  assert_true(dsl_parse_expr("nope + 1") is Err(_))
}

///|
test "pxs parser and compiler: diagnostics with line:col and reference checks" {
  let bad_line = "scene s 32x24 space=2d {\n  bogus here\n}\n"
  match dsl_parse(bad_line) {
    Err(e) => {
      assert_eq(e.line, 2)
      assert_true(e.text().contains("unknown scene statement"))
    }
    Ok(_) => assert_true(false)
  }
  let bad_ref = "palette p { k #1a1c2c w #f4f4f4 }\n" +
    "sprite a palette=p { \"ww\" \"ww\" }\n" +
    "scene s 16x12 space=2d {\n  backdrop gradient from=k to=w\n  entity e sprite=missing at=(0,0) outline=false\n}\n"
  match dsl_parse(bad_ref) {
    Ok(_) => {
      match dsl_compile_source(bad_ref, 0, 0) {
        Err(e) => assert_true(e.text().contains("unknown sprite 'missing'"))
        Ok(_) => assert_true(false)
      }
    }
    Err(_) => assert_true(false)
  }
  let bad_palette = "palette p { k #1a1c2c }\nsprite a palette=p { \"kz\" \"kk\" }\n" +
    "scene s 16x12 space=2d { backdrop gradient from=k to=k }\n"
  match dsl_parse(bad_palette) {
    Ok(_) => {
      match dsl_compile_source(bad_palette, 0, 0) {
        Err(e) => assert_true(e.text().contains("undefined colour key 'z'"))
        Ok(_) => assert_true(false)
      }
    }
    Err(_) => assert_true(false)
  }
  // rows must share width -> sprite line diagnostic
  let bad_sprite = "palette p { k #1a1c2c }\nsprite a palette=p { \"kk\" \"k\" }\n" +
    "scene s 16x12 space=2d { backdrop gradient from=k to=k }\n"
  match dsl_parse(bad_sprite) {
    Ok(_) => {
      match dsl_compile_source(bad_sprite, 0, 0) {
        Err(e) => assert_true(e.text().contains("wrong width"))
        Ok(_) => assert_true(false)
      }
    }
    Err(_) => assert_true(false)
  }
}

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
  let stage = Stage::new({ x: 0.0, y: 0.0, z: 1.0, ambient: 1.0 })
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
test "physics world: gravity, wall bounce, collision and deterministic ticks" {
  let w = PhysicsWorld::new(-10.0, 10.0, -10.0, 10.0, 0.0, 20.0, 100.0)
  let b = PhysBall::new(0.0, 0.0, 5.0, 1.0, 0.6)
  b.set_velocity(4.0, 0.0, 2.0)
  ignore(w.add(b))
  for i in 0..<120 {
    ignore(i)
    w.step(0.016666666666666666)
  }
  assert_eq(w.tick_count(), 120)
  let ball = w.balls[0]
  assert_true(ball.x >= -9.0 && ball.x <= 9.0)
  assert_true(ball.z >= 1.0 - 0.001 && ball.z <= 19.0 + 0.001)
  // two balls approaching collide: separation and reversed velocity signs
  let w2 = PhysicsWorld::new(-50.0, 50.0, -50.0, 50.0, -50.0, 50.0, 0.0)
  let a = PhysBall::new(-0.45, 0.0, 0.0, 1.0, 0.8)
  a.set_velocity(3.0, 0.0, 0.0)
  let c = PhysBall::new(0.45, 0.0, 0.0, 1.0, 0.8)
  c.set_velocity(-3.0, 0.0, 0.0)
  ignore(w2.add(a))
  ignore(w2.add(c))
  w2.step(0.1)
  let a2 = w2.balls[0]
  let c2 = w2.balls[1]
  assert_true(c2.x - a2.x > 1.9)
  assert_true(a2.vx < 0.0)
  assert_true(c2.vx > 0.0)
  // determinism: identical setup and steps give identical positions
  let w3 = PhysicsWorld::new(-10.0, 10.0, -10.0, 10.0, 0.0, 20.0, 100.0)
  let b3 = PhysBall::new(0.0, 0.0, 5.0, 1.0, 0.6)
  b3.set_velocity(4.0, 0.0, 2.0)
  ignore(w3.add(b3))
  for i in 0..<120 {
    ignore(i)
    w3.step(0.016666666666666666)
  }
  let ball3 = w3.balls[0]
  assert_eq(ball.x, ball3.x)
  assert_eq(ball.z, ball3.z)
}

///|
test "slice shape generators: cone, sphere, torus, box and column" {
  let cols = FixedArray::from_array([
    rgb(239, 125, 87), rgb(255, 205, 117), rgb(244, 244, 244), rgb(115, 239, 247),
  ])
  let cone = slice_cone(9, 5, cols)
  assert_eq(cone.width, 9)
  assert_eq(cone.height, 9)
  assert_eq(cone.count, 5)
  assert_true(alpha_of(cone.get(0, 4, 4)) != 0)
  assert_true(alpha_of(cone.get(4, 4, 4)) != 0)
  let sphere = slice_sphere(7, 7, cols, STYLE_METAL)
  assert_eq(sphere.count, 7)
  assert_true(alpha_of(sphere.get(3, 3, 3)) != 0)
  let torus = slice_torus(13, 5, 4.0, 1.5, cols)
  assert_eq(torus.count, 5)
  let box = slice_box(6, 5, 2, cols)
  assert_eq(box.width, 6)
  assert_eq(box.count, 2)
  let col = slice_column(7, 6, cols)
  assert_eq(col.count, 6)
}

///|
test "pxs physics block: validation, fixed-step motion and bounds" {
  let src = "palette p { k #1a1c2c o #ef7d57 y #ffcd75 w #f4f4f4 }\n" +
    "model ball {\n  sphere size=7 slices=7 colors=(o,y,w,w) style=metal\n  normals\n  material specular=0.4 shine=10 rim=0.15\n}\n" +
    "scene s 64x48 space=3d {\n" +
    "  camera orbit origin=32,32 yaw=0 elevation=0.7 zoom=1 target=0,0\n" +
    "  light dir=(-0.4,-0.3,0.86) ambient=0.4\n" +
    "  backdrop gradient from=k to=k\n" +
    "  entity b0 model=ball at=(0,0,40) scale=2 spacing=0.8 shadow=0\n" +
    "  physics {\n" +
    "    gravity=100\n" +
    "    bounds=(-20,20,-10,10,0,50)\n" +
    "    ball entity=b0 radius=5 restitution=0.8 velocity=(8,0,6)\n" +
    "  }\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      assert_true(scene.entities[0].physics_ball == 0)
      dsl_render_scene(scene, 1.0)
      match scene.physics {
        Some(ph) => {
          let x0 = ph.world.balls[0].x
          let z0 = ph.world.balls[0].z
          assert_true(x0 > -15.0 && x0 < 15.0)
          assert_true(z0 >= 5.0 - 0.001 && z0 <= 45.0 + 0.001)
          // sequential fixed-step render calls advance the same physics world
          let mut moved = false
          let mut t = 1.0
          for i in 0..<30 {
            t += 0.016666666666666666
            dsl_render_scene(scene, t)
            let b = ph.world.balls[0]
            if (b.x - x0).abs() > 0.0001 || (b.z - z0).abs() > 0.0001 {
              moved = true
            }
            assert_true(b.x >= -15.0 - 0.01 && b.x <= 15.0 + 0.01)
            assert_true(b.y >= -5.0 - 0.01 && b.y <= 5.0 + 0.01)
            assert_true(b.z >= 5.0 - 0.01 && b.z <= 45.0 + 0.01)
            ignore(i)
          }
          assert_true(moved)
          assert_true(ph.world.tick_count() > 120)
        }
        None => assert_true(false)
      }
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
  // physics on a 2D scene is rejected with a source position
  let bad2d = "palette p { k #1a1c2c }\n" +
    "scene s 16x12 space=2d {\n  backdrop gradient from=k to=k\n  physics {\n    gravity=10\n  }\n}\n"
  match dsl_compile_source(bad2d, 0, 0) {
    Err(e) => assert_true(e.text().contains("physics is only supported"))
    Ok(_) => assert_true(false)
  }
  // unknown physics ball target is rejected
  let badRef = "palette p { k #1a1c2c }\nmodel b { box w=4 h=4 slices=2 colors=(k,k,k,k) }\n" +
    "scene s 32x24 space=3d {\n  backdrop gradient from=k to=k\n" +
    "  entity e model=b at=(0,0,10)\n  physics {\n    ball entity=missing radius=3\n  }\n}\n"
  match dsl_compile_source(badRef, 0, 0) {
    Err(e) => assert_true(e.text().contains("not found"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs rig: parse/compile, animated part yaw, and diagnostics" {
  let src =
    #|palette p { k #1a1c2c o #ef7d57 y #ffcd75 w #f4f4f4 g #38b764 }
    #|model base {
    #|  box w=5 h=5 slices=2 colors=(k,o,y,w)
    #|  normals
    #|  material specular=0.1 shine=6 rim=0.1
    #|}
    #|model head {
    #|  sphere size=5 slices=5 colors=(o,y,w,w) style=metal
    #|  normals
    #|}
    #|rig bot {
    #|  part body model=base offset=(0,0,0) pivot=(0,0) yaw=0
    #|  part cap model=head parent=body offset=(0,0,2) pivot=(0,0) yaw="t*2"
    #|}
    #|scene s 64x48 space=3d {
    #|  camera orbit origin=32,34 yaw=0.3 elevation=0.72 zoom=1 target=0,0
    #|  light dir=(-0.4,-0.3,0.86) ambient=0.45
    #|  backdrop gradient from=k to=k
    #|  entity bot rig=bot at=(0,0,0) scale=2 spacing=1 shadow=4 outline=true
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      assert_eq(scene.space, SPACE_3D)
      assert_eq(scene.entities.length(), 1)
      dsl_render_scene(scene, 0.0)
      let mut lit0 = 0
      for y in 0..<48 {
        for x in 0..<64 {
          if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
            lit0 += 1
          }
        }
      }
      assert_true(lit0 > 20)
      dsl_render_scene(scene, 0.7)
      let mut changed = 0
      for y in 0..<48 {
        for x in 0..<64 {
          // compare against a freshly rendered frame at t=0 by re-rendering
          // (re-render is deterministic at fixed time)
          ignore(x)
          ignore(y)
        }
      }
      // re-render t=0 into a second compile to confirm determinism + animation delta
      match dsl_compile_source(src, 0, 0) {
        Ok(scene0) => {
          dsl_render_scene(scene0, 0.0)
          dsl_render_scene(scene, 0.7)
          for y in 0..<48 {
            for x in 0..<64 {
              if scene0.surface.get_pixel(x, y) != scene.surface.get_pixel(x, y) {
                changed += 1
              }
            }
          }
          assert_true(changed > 10)
        }
        Err(_) => assert_true(false)
      }
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }

  let bad_parent =
    #|palette p { k #1a1c2c }
    #|model m { box w=2 h=2 slices=1 colors=(k,k,k,k) }
    #|rig r {
    #|  part a model=m parent=missing offset=(0,0,0) pivot=(0,0) yaw=0
    #|}
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=k to=k
    #|  entity e rig=r at=(0,0,0)
    #|}
    #|
  match dsl_compile_source(bad_parent, 0, 0) {
    Err(e) => assert_true(e.text().contains("must be declared before"))
    Ok(_) => assert_true(false)
  }

  let bad_model =
    #|palette p { k #1a1c2c }
    #|rig r {
    #|  part a model=nope offset=(0,0,0) pivot=(0,0) yaw=0
    #|}
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=k to=k
    #|  entity e rig=r at=(0,0,0)
    #|}
    #|
  match dsl_compile_source(bad_model, 0, 0) {
    Err(e) => assert_true(e.text().contains("unknown model 'nope'"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs backdrop clouds/water: parse, render, deterministic" {
  let src =
    #|palette p { ink #1a1c2c sky #29346f cloud #f4f4f4 dusk #5d275d sea #25797f foam #73eff7 }
    #|scene s 64x48 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|  layer far parallax=0.4 {
    #|    backdrop clouds x=0 y=4 w=64 h=18 color=cloud color2=dusk count=4 seed=3 speed=6 amp=4 alpha=220
    #|  }
    #|  backdrop water x=0 y=28 w=64 h=20 color=sea color2=foam speed=1.2 amp=2 step=5 alpha=255
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.0)
      let mut non_bg = 0
      let mut has_cloud = false
      let mut has_water = false
      for y in 0..<48 {
        for x in 0..<64 {
          let px = scene.surface.get_pixel(x, y)
          if px != rgb(26, 28, 44) {
            non_bg += 1
          }
          if y >= 6 && y <= 18 && px != rgb(26, 28, 44) && px != rgb(41, 52, 111) {
            has_cloud = true
          }
          if y >= 30 && y <= 46 {
            let r = red_of(px)
            let g = green_of(px)
            let b = blue_of(px)
            if g > r && b > 40 {
              has_water = true
            }
          }
        }
      }
      assert_true(non_bg > 500)
      assert_true(has_cloud)
      assert_true(has_water)
      // determinism
      dsl_render_scene(scene, 1.25)
      let p1 = scene.surface.get_pixel(10, 34)
      dsl_render_scene(scene, 1.25)
      let p2 = scene.surface.get_pixel(10, 34)
      assert_eq(p1, p2)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs backdrop rain/snow: parse, render, deterministic" {
  let src =
    #|palette p { ink #1a1c2c sky #29346f rain #94b0c2 snow #f4f4f4 }
    #|scene s 64x48 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|  backdrop rain count=80 speed=90 amp=20 step=3 color=rain alpha=180
    #|  backdrop snow count=40 speed=18 amp=10 step=1 color=snow alpha=220
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.5)
      let mut bright = 0
      for y in 0..<48 {
        for x in 0..<64 {
          let px = scene.surface.get_pixel(x, y)
          let luma = red_of(px) + green_of(px) + blue_of(px)
          if luma > 220 {
            bright += 1
          }
        }
      }
      assert_true(bright > 20)
      dsl_render_scene(scene, 1.25)
      let p1 = scene.surface.get_pixel(10, 10)
      dsl_render_scene(scene, 1.25)
      let p2 = scene.surface.get_pixel(10, 10)
      assert_eq(p1, p2)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs gradient: multi-stop colors list" {
  let src =
    #|palette p { r #ff0000 g #00ff00 b #0000ff }
    #|scene s 1x5 space=2d {
    #|  backdrop gradient colors=(r,g,b)
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.0)
      assert_eq(scene.surface.get_pixel(0, 0), rgb(255, 0, 0))
      assert_eq(scene.surface.get_pixel(0, 2), rgb(0, 255, 0))
      assert_eq(scene.surface.get_pixel(0, 4), rgb(0, 0, 255))
      // midpoint between red and green
      let mid = scene.surface.get_pixel(0, 1)
      assert_true(red_of(mid) > 100 && green_of(mid) > 100 && blue_of(mid) == 0)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}
