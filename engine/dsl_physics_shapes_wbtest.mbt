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
    rgb(239, 125, 87),
    rgb(255, 205, 117),
    rgb(244, 244, 244),
    rgb(115, 239, 247),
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
test "pxs diagnostics: physics and particle errors aggregate in one stage" {
  let source =
    #|palette p { k #1a1c2c }
    #|model b { box w=3 h=3 slices=2 colors=(k,k,k,k) }
    #|scene s 32x24 space=3d {
    #|  entity e model=b at=(0,0,4) outline=false
    #|  physics {
    #|    gravity=-1
    #|    bounds=(0,0,0,4,0,4)
    #|    ball entity=e radius=0 restitution=0.5
    #|    ball entity=e radius=1 restitution=0.5
    #|  }
    #|  particle dust {
    #|    count=0
    #|    color=k
    #|  }
    #|}
    #|
  match dsl_compile_source(source, 0, 0) {
    Err(error) => {
      let text = error.text()
      assert_true(text.contains("physics gravity"))
      assert_true(text.contains("physics bounds"))
      assert_true(text.contains("physics ball radius"))
      assert_true(text.contains("already has a physics ball"))
      assert_true(text.contains("particle count"))
    }
    Ok(_) => assert_true(false)
  }
}

///|
