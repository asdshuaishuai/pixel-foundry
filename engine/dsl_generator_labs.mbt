///|
fn dsl_generator_render_labs(
  scene : DslScene,
  generator : DslCompiledGeneratorLabs,
  time : Double,
) -> Unit {
  let seed = dsl_generator_int(generator.seed, time, scene)
  let speed = dsl_generator_eval(generator.speed, time, scene)
  // Seed 17 is the native demo's fixed asset seed. Keeping it as the phase
  // origin preserves every existing canvas while still making the control
  // deterministic and useful for variant seeks.
  let phase = (seed.to_double() - 17.0) * 0.001
  let mut context = match generator.context {
    Some(value) => value
    None => {
      let value = LabRenderContext::new()
      generator.context = Some(value)
      value
    }
  }
  let stateful = match generator.kind {
    LabTimeline => true
    _ => false
  }
  if stateful && generator.initialized && time < generator.last_time {
    context = LabRenderContext::new()
    generator.context = Some(context)
  }
  labs_render(
    scene.surface,
    generator.kind,
    LabParams::new(speed, phase),
    time,
    context,
  )
  generator.last_time = time
  generator.initialized = true
}

///|
fn dsl_generator_render_blackhole(
  scene : DslScene,
  generator : DslCompiledGeneratorBlackhole,
  time : Double,
) -> Unit {
  let mass = dsl_generator_eval(generator.mass, time, scene)
  let spin = dsl_generator_eval(generator.spin, time, scene)
  let seed = dsl_generator_int(generator.seed, time, scene)
  let native = BlackholeParams::default()
  let params = BlackholeParams::new(
    native.center_x,
    native.center_y,
    native.einstein_radius * mass,
    native.shadow_radius * mass,
    native.disk_inner * mass,
    native.disk_outer * mass,
    native.disk_squash,
    native.show_label,
  )
  // The published scene defaults are the native reference point. Spin changes
  // the clock rate around 0.6 and seed shifts its phase around 17, so the
  // default generator remains pixel-identical to showcase_draw_blackhole.
  let effective_time = time * (1.0 + (spin - 0.6) * 0.15) +
    (seed.to_double() - 17.0) * 0.0001
  blackhole_draw_with_sky(
    scene.surface,
    g_blackhole_sky,
    params,
    effective_time,
  )
}
