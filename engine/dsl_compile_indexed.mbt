///|
fn compiler_output_palette(
  c : Compiler,
  scene : DslSceneDef,
) -> IndexedPalette? {
  let quantization = compiler_effective_quantization(scene)
  if quantization != DSL_QUANT_PALETTE &&
    quantization != DSL_QUANT_PALETTE_BAYER4 {
    return None
  }
  if scene.palette == "" {
    return None
  }
  match compiler_find_palette(c, scene.palette) {
    Some(palette) => {
      let colors : Array[Int32] = []
      for entry in palette.colors {
        if dsl_palette_ramp_is_marker(entry.key) ||
          dsl_palette_ramp_is_stop(entry.key) {
          continue
        }
        let mut found = false
        for known in colors {
          if known == entry.color {
            found = true
          }
        }
        if !found {
          colors.push(entry.color)
        }
      }
      if colors.length() == 0 {
        return None
      }
      let mut has_transparent = false
      for color in colors {
        if alpha_of(color) == 0 {
          has_transparent = true
        }
      }
      if !has_transparent &&
        colors.length() < scene.color_budget &&
        colors.length() < 256 {
        colors.push(TRANSPARENT)
      }
      Some(IndexedPalette::new(FixedArray::from_array(colors)))
    }
    None => None
  }
}

///|
fn compiler_output_transparent_index(palette : IndexedPalette) -> Int32 {
  for i in 0..<palette.length() {
    if alpha_of(palette.color(i)) == 0 {
      return i
    }
  }
  0
}

///|
fn compiler_output_bpp(palette_length : Int32) -> Int32 {
  if palette_length <= 16 {
    4
  } else {
    8
  }
}

///|
fn compiler_indexed_retained_bytes(
  width : Int32,
  height : Int32,
  palette_length : Int32,
) -> Int64 {
  let bpp = compiler_output_bpp(palette_length).to_int64()
  let row_bytes = (width.to_int64() * bpp + 7L) / 8L
  row_bytes * height.to_int64() + palette_length.to_int64() * 4L + 24L
}

///|
fn compiler_effective_quantization(scene : DslSceneDef) -> Int32 {
  if scene.quantization_explicit {
    scene.quantization
  } else if scene.profile == DSL_PROFILE_INDEXED {
    DSL_QUANT_PALETTE
  } else if scene.profile == DSL_PROFILE_INDEXED_DITHER {
    DSL_QUANT_PALETTE
  } else if scene.profile == DSL_PROFILE_RGB565 {
    DSL_QUANT_RGB565
  } else {
    DSL_QUANT_NONE
  }
}

///|
fn compiler_palette_unique_colors(palette : DslPaletteSnapshot) -> Int32 {
  let colors : Array[Int32] = []
  for entry in palette.colors {
    if dsl_palette_ramp_is_marker(entry.key) ||
      dsl_palette_ramp_is_stop(entry.key) {
      continue
    }
    colors.push(entry.color)
  }
  dsl_unique_rgba_colors(colors)
}

///|
fn compiler_validate_indexed_profile(c : Compiler, scene : DslSceneDef) -> Unit {
  if scene.profile < DSL_PROFILE_LEGACY || scene.profile > DSL_PROFILE_RGB565 {
    compiler_fail(c, scene.line, scene.col, "unknown profile")
  }
  if scene.color_budget < 1 || scene.color_budget > 256 {
    compiler_fail(c, scene.line, scene.col, "color_budget must be 1..256")
  }
  let quantization = compiler_effective_quantization(scene)
  if quantization < DSL_QUANT_NONE || quantization > DSL_QUANT_RGB565 {
    compiler_fail(c, scene.line, scene.col, "unknown quantization")
  }
  if quantization == DSL_QUANT_RGB565 {
    if scene.rgb_bits.length() == 0 {
      ()
    } else if scene.rgb_bits.length() != 3 {
      compiler_fail(
        c,
        scene.line,
        scene.col,
        "rgb quantization needs 3 bit depths",
      )
    } else {
      for bits in scene.rgb_bits {
        if bits < 1 || bits > 8 {
          compiler_fail(
            c,
            scene.line,
            scene.col,
            "rgb quantization bits must be 1..8",
          )
        }
      }
    }
  } else if scene.rgb_bits.length() > 0 {
    compiler_fail(
      c,
      scene.line,
      scene.col,
      "rgb bit depths require rgb(...) quantization",
    )
  }
  let needs_palette = scene.profile == DSL_PROFILE_INDEXED ||
    scene.profile == DSL_PROFILE_INDEXED_DITHER ||
    quantization == DSL_QUANT_PALETTE ||
    quantization == DSL_QUANT_PALETTE_BAYER4
  let art_supplies_palette = compiler_scene_has_art(scene)
  if needs_palette && scene.palette == "" && !art_supplies_palette {
    compiler_fail(
      c,
      scene.line,
      scene.col,
      "indexed profile requires a palette",
    )
  }
  if scene.palette != "" {
    match compiler_find_palette(c, scene.palette) {
      Some(palette) =>
        if palette.colors.length() == 0 {
          compiler_fail(
            c,
            scene.line,
            scene.col,
            "palette '" + scene.palette + "' must contain at least one colour",
          )
        } else if needs_palette &&
          compiler_palette_unique_colors(palette) > scene.color_budget {
          compiler_fail(
            c,
            scene.line,
            scene.col,
            "palette '" +
            scene.palette +
            "' unique colours exceed color_budget " +
            scene.color_budget.to_string(),
          )
        }
      None => ()
    }
  }
}
