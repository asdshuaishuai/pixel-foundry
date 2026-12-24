///|
fn physics_seek_test_source() -> String {
  "palette p { k #1a1c2c o #ef7d57 y #ffcd75 w #f4f4f4 }\n" +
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
}

///|
test "pxs physics backward seek resets and replays deterministically" {
  let scene = match dsl_compile_source(physics_seek_test_source(), 0, 0) {
    Ok(value) => value
    Err(errors) => raise Failure(errors.text())
  }
  dsl_render_scene(scene, 1.0)
  dsl_render_scene(scene, 2.0)
  dsl_render_scene(scene, 0.5)
  let physics = scene.physics.unwrap()
  let x = physics.world.balls[0].x
  let z = physics.world.balls[0].z
  let ticks = physics.world.tick_count()
  dsl_render_scene(scene, 3.0)
  dsl_render_scene(scene, 0.5)
  assert_eq(physics.world.balls[0].x, x)
  assert_eq(physics.world.balls[0].z, z)
  assert_eq(physics.world.tick_count(), ticks)
  assert_eq(ticks, 150)
}
