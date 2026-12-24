///|
fn dsl_generator_render_showcase(
  scene : DslScene,
  generator : DslCompiledGeneratorShowcase,
  time : Double,
) -> Unit {
  let context = match generator.context {
    Some(value) => value
    None => {
      let value = ShowcaseRenderContext::new()
      generator.context = Some(value)
      value
    }
  }
  let params = ShowcaseParams::new(
    dsl_generator_eval(generator.speed, time, scene),
    dsl_generator_eval(generator.phase, time, scene),
  )
  showcase_render(scene.surface, generator.kind, params, time, context)
}
