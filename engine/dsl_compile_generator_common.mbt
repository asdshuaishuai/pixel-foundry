///|
fn compiler_generator_error(
  field : DslGeneratorField,
  message : String,
) -> DslError {
  DslError::new(field.line, field.col, "generator field '" + field.name + "' " + message)
}

///|
fn compiler_generator_required(
  generator : DslGeneratorDef,
  name : String,
) -> Result[DslGeneratorField, DslError] {
  match generator.field(name) {
    Some(field) => Ok(field)
    None =>
      Err(
        DslError::new(
          generator.line,
          generator.col,
          "generator '" + generator.op + "' requires field '" + name + "'",
        ),
      )
  }
}

///|
fn compiler_generator_literal_enum(
  field : DslGeneratorField,
  values : Array[String],
) -> Result[Int32, DslError] {
  match field.expr {
    DslVar(name) => {
      for i in 0..<values.length() {
        if values[i] == name {
          return Ok(i)
        }
      }
      Err(compiler_generator_error(field, "has unknown enum value '" + name + "'"))
    }
    DslNum(number) => {
      let index = @math.floor(number + 0.5).to_int()
      if index >= 0 && index < values.length() {
        Ok(index)
      } else {
        Err(compiler_generator_error(field, "enum index is out of range"))
      }
    }
    _ => Err(compiler_generator_error(field, "expects a literal enum value"))
  }
}

///|
fn compiler_generator_enum(
  scene : DslSceneDef,
  field : DslGeneratorField,
  values : Array[String],
) -> Result[DslCompiledEnumExpr, DslError] {
  match field.expr {
    DslVar(name) => {
      let mut literal_index = -1
      for i in 0..<values.length() {
        if values[i] == name {
          literal_index = i
          break
        }
      }
      if literal_index >= 0 {
        return Ok({
          expr: DslNum(literal_index.to_double()),
          names: FixedArray::from_array(values),
        })
      }
      for definition in scene.params {
        if definition.name == name {
          if definition.param_type.code() != DSL_PARAM_ENUM {
            return Err(
              compiler_generator_error(field, "must reference an enum parameter"),
            )
          }
          for value in definition.values {
            let mut allowed = false
            for candidate in values {
              if candidate == value {
                allowed = true
                break
              }
            }
            if !allowed {
              return Err(
                compiler_generator_error(
                  field,
                  "parameter has unsupported enum value '" + value + "'",
                ),
              )
            }
          }
          return Ok({
            expr: DslVar(name),
            names: definition.values,
          })
        }
      }
      Err(
        compiler_generator_error(
          field,
          "has unknown enum value or parameter '" + name + "'",
        ),
      )
    }
    DslNum(number) => {
      let index = @math.floor(number + 0.5).to_int()
      if index >= 0 && index < values.length() {
        Ok({
          expr: DslNum(index.to_double()),
          names: FixedArray::from_array(values),
        })
      } else {
        Err(compiler_generator_error(field, "enum index is out of range"))
      }
    }
    _ => Err(compiler_generator_error(field, "expects an enum name or parameter"))
  }
}

///|
fn compiler_generator_number(
  scene : DslSceneDef,
  field : DslGeneratorField,
) -> Result[DslExpr, DslError] {
  match dsl_expr_uses_unknown_param(field.expr, scene.params) {
    Some(name) =>
      Err(
        compiler_generator_error(
          field,
          "references unknown variable '" + name + "'",
        ),
      )
    None => Ok(field.expr)
  }
}

///|
fn compiler_generator_optional_enum(
  scene : DslSceneDef,
  generator : DslGeneratorDef,
  name : String,
  values : Array[String],
  fallback : String,
) -> Result[DslCompiledEnumExpr, DslError] {
  match generator.field(name) {
    Some(field) => compiler_generator_enum(scene, field, values)
    None => {
      for i in 0..<values.length() {
        if values[i] == fallback {
          return Ok({
            expr: DslNum(i.to_double()),
            names: FixedArray::from_array(values),
          })
        }
      }
      Err(
        DslError::new(
          generator.line,
          generator.col,
          "generator '" + generator.op + "' has invalid fallback '" + fallback + "'",
        ),
      )
    }
  }
}

///|
fn compiler_generator_optional_number(
  scene : DslSceneDef,
  generator : DslGeneratorDef,
  name : String,
  fallback : Double,
) -> Result[DslExpr, DslError] {
  match generator.field(name) {
    Some(field) => compiler_generator_number(scene, field)
    None => Ok(DslNum(fallback))
  }
}

///|
fn compiler_lab_kind(op : String) -> LabKind {
  if op == "turntable" {
    LabScene
  } else if op == "slice_lab" {
    LabSlice
  } else if op == "sprite_tokens" {
    LabTokens
  } else if op == "four_view_forge" {
    LabForge
  } else if op == "rig_lab" {
    LabRig
  } else if op == "palette_blend" {
    LabBlend
  } else if op == "pattern_lab" {
    LabPattern
  } else if op == "snapshot_lab" {
    LabSnapshot
  } else if op == "timeline_lab" {
    LabTimeline
  } else if op == "math_graphics" {
    LabMath
  } else if op == "field_kit" {
    LabField
  } else if op == "warp_graph" {
    LabWarp
  } else if op == "curve_core" {
    LabCurve
  } else if op == "sdf_atlas" {
    LabSdf
  } else if op == "slice_pbr" {
    LabPbr
  } else if op == "transmittance" {
    LabTransmittance
  } else if op == "fourier_contour" {
    LabFourier
  } else if op == "grammar_turtle" {
    LabGrammar
  } else if op == "grid_laplacian" {
    LabGrid
  } else if op == "projective_geometry" {
    LabGeometry
  } else if op == "fractal_flames" {
    LabFlame
  } else {
    LabHq
  }
}

///|
fn compiler_showcase_kind(op : String) -> ShowcaseKind? {
  if op == "showcase_studio" {
    Some(ShowcaseStudio)
  } else if op == "showcase_gallery" {
    Some(ShowcaseGallery)
  } else if op == "showcase_orrery" {
    Some(ShowcaseOrrery)
  } else if op == "showcase_physics" {
    Some(ShowcasePhysics)
  } else if op == "showcase_atmosphere" {
    Some(ShowcaseAtmosphere)
  } else if op == "showcase_solar" {
    Some(ShowcaseSolar)
  } else if op == "showcase_city" {
    Some(ShowcaseCity)
  } else {
    None
  }
}

///|
fn compiler_validate_generator_shape(
  generator : DslGeneratorDef,
  view : Int32,
) -> Result[Unit, DslError] {
  let allowed = if generator.kind.code() == DslGeneratorShowcase.code() {
    ["speed", "phase"]
  } else {
    dsl_generator_allowed_fields(generator.kind, view)
  }
  for field in generator.fields {
    let mut accepted = false
    for name in allowed {
      if field.name == name {
        accepted = true
        break
      }
    }
    if !accepted {
      return Err(
        compiler_generator_error(
          field,
          "is not valid for this generator view",
        ),
      )
    }
  }
  let required = dsl_generator_required_fields(generator.kind, view)
  for name in required {
    if generator.field(name) is None {
      return Err(
        DslError::new(
          generator.line,
          generator.col,
          "generator '" + generator.op + "' requires field '" + name + "'",
        ),
      )
    }
  }
  Ok(())
}

///|
