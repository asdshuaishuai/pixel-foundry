///|
fn compiler_shape_dimensions(
  c : Compiler,
  md : DslModelDef,
  w : Int32,
  h : Int32,
  count : Int32,
  label : String,
) -> Bool {
  if w <= 0 || h <= 0 || count <= 0 {
    compiler_fail(c, md.line, md.col, label + " needs positive dimensions")
    return false
  }
  if w > 256 || h > 256 || count > 64 {
    compiler_fail(
      c,
      md.line,
      md.col,
      label + " dimensions too large (max 256x256x64)",
    )
    return false
  }
  true
}

///|
fn compiler_charge_model_stack(
  c : Compiler,
  md : DslModelDef,
  w : Int32,
  h : Int32,
  count : Int32,
  generated : Bool,
) -> Bool {
  let stack_bytes = compiler_voxel_bytes(w, h, count)
  let label = "model '" + md.name + "'"
  if !compiler_charge_alloc(c, stack_bytes, md.line, md.col, label) {
    return false
  }
  if generated {
    // Shape generators keep one Surface+Sprite2D pair per slice before the
    // final stack is assembled.
    let slice_work = stack_bytes * 2L
    if !compiler_charge_alloc(
        c,
        slice_work,
        md.line,
        md.col,
        label + " slice generation",
      ) {
      return false
    }
    // Every built-in shape generator builds its normal map.
    if !compiler_charge_alloc(
        c,
        stack_bytes,
        md.line,
        md.col,
        label + " normals",
      ) {
      return false
    }
  } else if md.normals &&
    !compiler_charge_alloc(c, stack_bytes, md.line, md.col, label + " normals") {
    return false
  }
  let has_emissive = (md.emissive_mode == 1 && md.emissive_strength > 0) ||
    (md.emissive_mode == 2 && md.emissive_strength > 0)
  if has_emissive &&
    !compiler_charge_alloc(
      c,
      stack_bytes,
      md.line,
      md.col,
      label + " emissive map",
    ) {
    return false
  }
  true
}

///|
fn compiler_build_models(c : Compiler) -> Unit {
  let mut mi = 0
  while mi < c.doc.models.length() {
    let md = c.doc.models[mi]
    mi += 1
    compiler_generation_begin(c)
    let alloc_start = c.alloc_bytes
    let error_start = compiler_error_count(c)
    if !compiler_charge_alloc(c, 4L, md.line, md.col, "model workspace") {
      continue
    }
    let mut stack = SliceStack::new(1, 1, 1)
    let mut ok = true
    if md.kind == MODEL_SLICES {
      if md.slices.length() == 0 {
        compiler_fail(
          c,
          md.line,
          md.col,
          "model '" + md.name + "' slices list is empty",
        )
        ok = false
      } else {
        let layers : Array[Sprite2D] = []
        let first = compiler_try_get_sprite(c, md.slices[0], md.line, md.col)
        match first {
          None => ok = false
          Some(first_sprite) => {
            layers.push(first_sprite)
            for i in 1..<md.slices.length() {
              match compiler_try_get_sprite(c, md.slices[i], md.line, md.col) {
                Some(sp) => {
                  if sp.width != first_sprite.width ||
                    sp.height != first_sprite.height {
                    compiler_fail(
                      c,
                      md.line,
                      md.col,
                      "model '" +
                      md.name +
                      "' slice sprites must share dimensions",
                    )
                    ok = false
                    break
                  }
                  layers.push(sp)
                }
                None => {
                  ok = false
                  break
                }
              }
            }
            if ok {
              if compiler_shape_dimensions(
                  c,
                  md,
                  first_sprite.width,
                  first_sprite.height,
                  md.slices.length(),
                  "model '" + md.name + "' slices",
                ) {
                if compiler_charge_model_stack(
                    c,
                    md,
                    first_sprite.width,
                    first_sprite.height,
                    md.slices.length(),
                    false,
                  ) {
                  stack = stack_from_slice_sprites(
                    FixedArray::from_array(layers),
                  )
                } else {
                  ok = false
                }
              } else {
                ok = false
              }
            }
          }
        }
      }
    } else if md.kind == MODEL_CARVE {
      let top = compiler_try_get_sprite(c, md.carve_top, md.line, md.col)
      let side = compiler_try_get_sprite(c, md.carve_side, md.line, md.col)
      let front = compiler_try_get_sprite(c, md.carve_front, md.line, md.col)
      let back = compiler_try_get_sprite(c, md.carve_back, md.line, md.col)
      match (top, side, front, back) {
        (
          Some(top_sprite),
          Some(side_sprite),
          Some(front_sprite),
          Some(back_sprite),
        ) =>
          if !compiler_shape_dimensions(
              c,
              md,
              top_sprite.width,
              top_sprite.height,
              side_sprite.height,
              "model '" + md.name + "' carve",
            ) {
            ok = false
          } else if compiler_charge_model_stack(
              c,
              md,
              top_sprite.width,
              top_sprite.height,
              side_sprite.height,
              false,
            ) {
            stack = carve_four_views({
              top: top_sprite,
              side: side_sprite,
              front: front_sprite,
              back: back_sprite,
            })
            if stack.width <= 0 || stack.height <= 0 || stack.count <= 0 {
              compiler_fail(
                c,
                md.line,
                md.col,
                "model '" +
                md.name +
                "' carve views have incompatible dimensions",
              )
              ok = false
            }
          } else {
            ok = false
          }
        _ => ok = false
      }
    } else {
      // shape generator
      let cols : Array[Int32] = []
      for i in 0..<md.shape_colors.length() {
        cols.push(
          compiler_resolve_color(c, md.shape_colors[i], md.line, md.col),
        )
      }
      if cols.length() == 0 {
        compiler_fail(
          c,
          md.line,
          md.col,
          "model '" + md.name + "' shape needs colors=(...)",
        )
        ok = false
      }
      if compiler_failed_since(c, error_start) {
        ok = false
      }
      if ok {
        let cfix = FixedArray::from_array(cols)
        let mut dimensions_ok = true
        if md.kind == MODEL_SPHERE {
          dimensions_ok = compiler_shape_dimensions(
            c,
            md,
            md.shape_size,
            md.shape_size,
            md.shape_count,
            "sphere",
          )
        } else if md.kind == MODEL_TORUS {
          if md.shape_minor <= 0.0 {
            compiler_fail(
              c,
              md.line,
              md.col,
              "torus needs positive minor radius",
            )
            dimensions_ok = false
          } else {
            dimensions_ok = compiler_shape_dimensions(
              c,
              md,
              md.shape_size,
              md.shape_size,
              md.shape_count,
              "torus",
            )
          }
        } else if md.kind == MODEL_CYLINDER {
          dimensions_ok = compiler_shape_dimensions(
            c,
            md,
            md.shape_size,
            md.shape_size,
            md.shape_count,
            "cylinder",
          )
        } else if md.kind == MODEL_BOX {
          dimensions_ok = compiler_shape_dimensions(
            c,
            md,
            md.shape_w,
            md.shape_h,
            md.shape_count,
            "box",
          )
        } else {
          dimensions_ok = compiler_shape_dimensions(
            c,
            md,
            md.shape_size,
            md.shape_size,
            md.shape_count,
            "cone",
          )
        }
        if !dimensions_ok {
          ok = false
        } else if md.kind == MODEL_SPHERE {
          if compiler_charge_model_stack(
              c,
              md,
              md.shape_size,
              md.shape_size,
              md.shape_count,
              true,
            ) {
            stack = slice_sphere(
              md.shape_size,
              md.shape_count,
              cfix,
              md.shape_style,
            )
          } else {
            ok = false
          }
        } else if md.kind == MODEL_TORUS {
          if compiler_charge_model_stack(
              c,
              md,
              md.shape_size,
              md.shape_size,
              md.shape_count,
              true,
            ) {
            stack = slice_torus(
              md.shape_size,
              md.shape_count,
              md.shape_major,
              md.shape_minor,
              cfix,
            )
          } else {
            ok = false
          }
        } else if md.kind == MODEL_CYLINDER {
          if compiler_charge_model_stack(
              c,
              md,
              md.shape_size,
              md.shape_size,
              md.shape_count,
              true,
            ) {
            stack = slice_column(md.shape_size, md.shape_count, cfix)
          } else {
            ok = false
          }
        } else if md.kind == MODEL_BOX {
          if compiler_charge_model_stack(
              c,
              md,
              md.shape_w,
              md.shape_h,
              md.shape_count,
              true,
            ) {
            stack = slice_box(md.shape_w, md.shape_h, md.shape_count, cfix)
          } else {
            ok = false
          }
        } else if compiler_charge_model_stack(
            c,
            md,
            md.shape_size,
            md.shape_size,
            md.shape_count,
            true,
          ) {
          stack = slice_cone(md.shape_size, md.shape_count, cfix)
        } else {
          ok = false
        }
      }
    }
    if !ok {
      continue
    }
    if md.normals && stack.normals is None {
      stack.build_normals()
    }
    if md.emissive_mode == 1 && md.emissive_strength > 0 {
      showcase_emissive_all(stack, md.emissive_strength)
    } else if md.emissive_mode == 2 && md.emissive_strength > 0 {
      let ecol = compiler_resolve_color(c, md.emissive_color, md.line, md.col)
      if !compiler_failed_since(c, error_start) {
        showcase_emissive_color(stack, ecol, md.emissive_strength)
      }
    }
    if compiler_failed_since(c, error_start) {
      continue
    }
    let mat = if md.material_ref != "" {
      compiler_get_material(c, md.material_ref, md.line, md.col)
    } else {
      StackMaterial::new(
        md.material.specular,
        md.material.shine,
        md.material.rim,
        md.material.bands,
      )
    }
    if compiler_failed_since(c, error_start) {
      continue
    }
    c.models.push({
      name: md.name,
      origin: compiler_source_origin(c),
      stack,
      material: mat,
      alloc_bytes: c.alloc_bytes - alloc_start,
      alloc_peak_bytes: c.generation_bytes,
    })
  }
}
