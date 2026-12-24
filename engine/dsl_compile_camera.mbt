///|
fn compiler_compile_camera(
  scene : DslSceneDef,
  param_env : DslParamEnv,
) -> OrbitCamera {
  let cam = scene.camera
  let camera = OrbitCamera::new(
    dsl_eval_with_env(cam.origin_x, 0.0, 0.0, param_env),
    dsl_eval_with_env(cam.origin_y, 0.0, 0.0, param_env),
    dsl_eval_with_env(cam.yaw, 0.0, 0.0, param_env),
    dsl_eval_with_env(cam.elevation, 0.0, 0.0, param_env),
    dsl_eval_with_env(cam.zoom, 0.0, 0.0, param_env),
  )
  camera.set_target(
    dsl_eval_with_env(cam.target_x, 0.0, 0.0, param_env),
    dsl_eval_with_env(cam.target_y, 0.0, 0.0, param_env),
  )
  camera
}
