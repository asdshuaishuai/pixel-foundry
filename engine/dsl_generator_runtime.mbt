///|
fn dsl_generator_eval(
  expr : DslExpr,
  time : Double,
  scene : DslScene,
) -> Double {
  dsl_eval_tick(expr, time, scene)
}

///|
fn dsl_generator_int(
  expr : DslExpr,
  time : Double,
  scene : DslScene,
) -> Int32 {
  @math.floor(dsl_generator_eval(expr, time, scene) + 0.5).to_int()
}

///|
fn dsl_generator_enum_index(
  value : DslCompiledEnumExpr,
  time : Double,
  scene : DslScene,
) -> Int32 {
  let index = dsl_generator_int(value.expr, time, scene)
  if index < 0 {
    0
  } else if index >= value.names.length() {
    value.names.length() - 1
  } else {
    index
  }
}

///|
fn dsl_generator_enum_name(
  value : DslCompiledEnumExpr,
  time : Double,
  scene : DslScene,
) -> String {
  value.names[dsl_generator_enum_index(value, time, scene)]
}

///|
fn dsl_generator_milliseconds(time : Double) -> Double {
  if !time.is_finite() {
    return 0.0
  }
  let milliseconds = time * 1000.0
  let nearest = @math.floor(milliseconds + 0.5)
  if (milliseconds - nearest).abs() < 0.000000001 {
    nearest
  } else {
    milliseconds
  }
}

///|
fn dsl_generator_prepare_surface(scene : DslScene, time : Double) -> Unit {
  match scene.generator {
    Some(DslCompiledGeneratorVfxGallery(generator)) => {
      let clarity = dsl_generator_int(generator.clarity, time, scene)
      let height = if clarity != 0 { 840 } else { 540 }
      if scene.height != height {
        scene.height = height
        scene.surface = Surface::new(scene.width, height)
      }
    }
    _ => ()
  }
}

///|
fn dsl_generator_render(
  scene : DslScene,
  generator : DslCompiledGenerator,
  time : Double,
) -> Unit {
  match generator {
    DslCompiledGeneratorLabs(value) =>
      dsl_generator_render_labs(scene, value, time)
    DslCompiledGeneratorBlackhole(value) =>
      dsl_generator_render_blackhole(scene, value, time)
    DslCompiledGeneratorCreature(value) =>
      dsl_generator_render_creature(scene, value, time)
    DslCompiledGeneratorVfxGallery(value) =>
      dsl_generator_render_vfx_gallery(scene, value, time)
    DslCompiledGeneratorVfxInspector(value) =>
      dsl_generator_render_vfx_inspector(scene, value, time)
    DslCompiledGeneratorShowcase(value) =>
      dsl_generator_render_showcase(scene, value, time)
  }
}
