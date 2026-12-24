fn compiler_compile_generator(
  scene : DslSceneDef,
  generator : DslGeneratorDef,
) -> Result[DslCompiledGenerator, DslError] {
  let mut view = -1
  if generator.kind.code() == DslGeneratorCreature.code() {
    let view_field = match compiler_generator_required(generator, "view") {
      Ok(field) => field
      Err(error) => return Err(error)
    }
    view = match compiler_generator_literal_enum(
      view_field,
      dsl_generator_enum_values(generator.kind, "view"),
    ) {
      Ok(index) => index
      Err(error) => return Err(error)
    }
  }
  match compiler_validate_generator_shape(generator, view) {
    Ok(_) => ()
    Err(error) => return Err(error)
  }
  match generator.kind {
    DslGeneratorLabs => {
      let seed = match compiler_generator_required(generator, "seed") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let speed = match compiler_generator_required(generator, "speed") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let seed_expr = match compiler_generator_number(scene, seed) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let speed_expr = match compiler_generator_number(scene, speed) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      Ok(
        DslCompiledGeneratorLabs({
          kind: compiler_lab_kind(generator.op),
          seed: seed_expr,
          speed: speed_expr,
          context: None,
          last_time: 0.0,
          initialized: false,
        }),
      )
    }
    DslGeneratorBlackhole => {
      let mass = match compiler_generator_required(generator, "mass") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let spin = match compiler_generator_required(generator, "spin") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let seed = match compiler_generator_required(generator, "seed") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let mass_expr = match compiler_generator_number(scene, mass) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let spin_expr = match compiler_generator_number(scene, spin) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let seed_expr = match compiler_generator_number(scene, seed) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      Ok(
        DslCompiledGeneratorBlackhole({
          mass: mass_expr,
          spin: spin_expr,
          seed: seed_expr,
        }),
      )
    }
    DslGeneratorCreature => {
      let creature_expr = match compiler_generator_optional_enum(
        scene,
        generator,
        "creature",
        dsl_generator_enum_values(generator.kind, "creature"),
        "traveler",
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let clip = match compiler_generator_optional_enum(
        scene,
        generator,
        "clip",
        dsl_generator_enum_values(generator.kind, "clip"),
        "walk",
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let action = match compiler_generator_optional_enum(
        scene,
        generator,
        "action",
        dsl_generator_enum_values(generator.kind, "action"),
        "strike",
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let effect = match compiler_generator_optional_enum(
        scene,
        generator,
        "effect",
        dsl_generator_enum_values(generator.kind, "effect"),
        "hit_spark",
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let yaw = match compiler_generator_optional_number(scene, generator, "yaw", 0.0) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let style = match compiler_generator_optional_number(scene, generator, "style", 5.0) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let tones = match compiler_generator_optional_number(scene, generator, "tones", 5.0) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let status = match compiler_generator_optional_number(scene, generator, "status", 0.0) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let status_intensity = match compiler_generator_optional_number(
        scene,
        generator,
        "status_intensity",
        1.0,
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let seed = match compiler_generator_optional_number(scene, generator, "seed", 17.0) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      Ok(
        DslCompiledGeneratorCreature({
          view,
          creature: creature_expr,
          clip,
          action,
          effect,
          yaw,
          style,
          tones,
          status,
          status_intensity,
          seed,
        }),
      )
    }
    DslGeneratorVfxGallery => {
      let category = match compiler_generator_required(generator, "category") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let page = match compiler_generator_required(generator, "page") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let selected = match compiler_generator_required(generator, "selected") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let seed = match compiler_generator_required(generator, "seed") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let clarity = match compiler_generator_required(generator, "clarity") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let category_expr = match compiler_generator_enum(
        scene,
        category,
        dsl_generator_enum_values(generator.kind, "category"),
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let page_expr = match compiler_generator_number(scene, page) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let selected_expr = match compiler_generator_number(scene, selected) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let seed_expr = match compiler_generator_number(scene, seed) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let clarity_expr = match compiler_generator_number(scene, clarity) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      Ok(
        DslCompiledGeneratorVfxGallery({
          category: category_expr,
          page: page_expr,
          selected: selected_expr,
          seed: seed_expr,
          clarity: clarity_expr,
        }),
      )
    }
    DslGeneratorVfxInspector => {
      let effect = match compiler_generator_required(generator, "effect") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let seed = match compiler_generator_required(generator, "seed") {
        Ok(field) => field
        Err(error) => return Err(error)
      }
      let effect_expr = match compiler_generator_number(scene, effect) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      let seed_expr = match compiler_generator_number(scene, seed) {
        Ok(expr) => expr
        Err(error) => return Err(error)
      }
      Ok(
        DslCompiledGeneratorVfxInspector({
          effect: effect_expr,
          seed: seed_expr,
        }),
      )
    }
    DslGeneratorShowcase => {
      let kind = match compiler_showcase_kind(generator.op) {
        Some(value) => value
        None =>
          return Err(
            DslError::new(
              generator.line,
              generator.col,
              "unknown showcase generator '" + generator.op + "'",
            ),
          )
      }
      let speed = match compiler_generator_optional_number(
        scene,
        generator,
        "speed",
        1.0,
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      let phase = match compiler_generator_optional_number(
        scene,
        generator,
        "phase",
        0.0,
      ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      Ok(
        DslCompiledGeneratorShowcase({
          kind,
          speed,
          phase,
          context: None,
        }),
      )
    }
  }
}
