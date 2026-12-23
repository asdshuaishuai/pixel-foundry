///|
fn indexed_output_test_compile(source : String) -> DslScene raise {
  match dsl_compile_source(source, 0, 0) {
    Ok(scene) => scene
    Err(error) => raise Failure(error.text())
  }
}

///|
fn indexed_output_test_has_output(scene : DslScene) -> Bool {
  match scene.indexed_output {
    Some(_) => true
    None => false
  }
}

///|
fn indexed_output_test_store_source(source : String) -> Int32 {
  let chars = source.to_array()
  for i in 0..<chars.length() {
    g_dsl_input[i] = chars[i].to_int().to_byte()
  }
  chars.length()
}

///|
fn indexed_output_test_error_text() -> String {
  dsl_bytes_to_string(g_dsl_error_buf, g_dsl_error_len[0])
}

///|
fn indexed_output_test_assert_palette_membership(
  scene : DslScene,
) -> Unit raise {
  match scene.indexed_output {
    Some(output) =>
      for i in 0..<scene.surface.pixels.length() {
        let color = scene.surface.pixels[i]
        let mut found = false
        for j in 0..<output.palette.length() {
          if output.palette.color(j) == color {
            found = true
          }
        }
        assert_true(found)
      }
    None => assert_true(false)
  }
}

///|
test "indexed DSL: legacy golden pixels and empty query ABI stay unchanged" {
  let source =
    #|palette p { k #1a1c2c w #f4f4f4 r #b13e53 }
    #|scene legacy 3x2 space=2d {
    #|  backdrop gradient from=k to=w
    #|  backdrop rect x=2 y=0 w=1 h=1 color=r alpha=255
    #|}
    #|
  let scene = indexed_output_test_compile(source)
  dsl_render_scene(scene, 0.0)
  assert_eq(scene.surface.get_pixel(0, 0), rgb(26, 28, 44))
  assert_eq(scene.surface.get_pixel(0, 1), rgb(244, 244, 244))
  assert_eq(scene.surface.get_pixel(2, 0), rgb(177, 62, 83))
  assert_true(!indexed_output_test_has_output(scene))

  let before = g_dsl_resident_bytes[0]
  let len = indexed_output_test_store_source(source)
  let handle = pf_dsl_load(len, 0, 0)
  assert_true(handle > 0)
  assert_eq(pf_dsl_render(handle, 0.0), 1)
  assert_eq(pf_dsl_indices(handle).length(), 0)
  assert_eq(pf_dsl_palette(handle).length(), 0)
  assert_eq(pf_dsl_palette_count(handle), 0)
  assert_eq(pf_dsl_unique_colors(handle), 0)
  assert_eq(pf_dsl_destroy(handle), 1)
  assert_eq(g_dsl_resident_bytes[0], before)
  assert_eq(pf_dsl_indices(handle).length(), 0)
  assert_eq(pf_dsl_palette_count(handle), 0)
  assert_eq(pf_dsl_unique_colors(handle), 0)
}

///|
test "indexed DSL: explicit scene palette scopes direct colours" {
  let source =
    #|palette global { ink #00ff00 }
    #|palette chosen { ink #ff0000 }
    #|scene scoped 2x1 space=2d palette=chosen {
    #|  backdrop rect x=0 y=0 w=2 h=1 color=ink alpha=255
    #|}
    #|
  let scene = indexed_output_test_compile(source)
  dsl_render_scene(scene, 0.0)
  assert_eq(scene.surface.get_pixel(0, 0), rgb(255, 0, 0))
  assert_eq(scene.surface.get_pixel(1, 0), rgb(255, 0, 0))

  let missing =
    #|palette global { ink #00ff00 }
    #|palette chosen { other #ff0000 }
    #|scene scoped 2x1 space=2d palette=chosen {
    #|  backdrop rect x=0 y=0 w=2 h=1 color=ink alpha=255
    #|}
    #|
  match dsl_compile_source(missing, 0, 0) {
    Err(error) => assert_true(error.text().contains("in palette 'chosen'"))
    Ok(_) => assert_true(false)
  }
}

///|
test "indexed DSL: named ramps, legacy ramp keys and imported ramps render ordered colours" {
  let source =
    #|palette p {
    #|  a #000000
    #|  b #ff0000
    #|  c #00ff00
    #|  ramp heat = (a,b,c)
    #|  ramp #123456
    #|}
    #|scene ramps 1x4 space=2d palette=p {
    #|  backdrop gradient y=0 h=3 ramp=heat
    #|  backdrop rect x=0 y=3 w=1 h=1 color=ramp alpha=255
    #|}
    #|
  let scene = indexed_output_test_compile(source)
  dsl_render_scene(scene, 0.0)
  assert_eq(scene.surface.get_pixel(0, 0), rgb(0, 0, 0))
  assert_eq(scene.surface.get_pixel(0, 1), rgb(255, 0, 0))
  assert_eq(scene.surface.get_pixel(0, 2), rgb(0, 255, 0))
  assert_eq(scene.surface.get_pixel(0, 3), rgb(18, 52, 86))

  let library_source =
    #|library ramp_assets
    #|palette imported {
    #|  a #010203
    #|  b #a0b0c0
    #|  ramp fade = (a,b)
    #|}
    #|
  let library = match dsl_compile_library(library_source) {
    Ok(value) => value
    Err(error) => raise Failure(error.text())
  }
  let import_source =
    #|import ramp_assets
    #|scene imported_ramp 1x2 space=2d palette=imported {
    #|  backdrop gradient ramp=fade
    #|}
    #|
  match dsl_compile_source_with_library(import_source, library, 0, 0) {
    Ok(imported_scene) => {
      dsl_render_scene(imported_scene, 0.0)
      assert_eq(imported_scene.surface.get_pixel(0, 0), rgb(1, 2, 3))
      assert_eq(imported_scene.surface.get_pixel(0, 1), rgb(160, 176, 192))
    }
    Err(error) => raise Failure(error.text())
  }
}

///|
test "indexed DSL: profile defaults and explicit quantization overrides" {
  let palette = "palette p { k #000000 w #ffffff }\n"
  let indexed_source = palette +
    "scene s 2x3 space=2d profile=indexed palette=p {\n" +
    "  backdrop gradient from=#808080 to=#808080\n}\n"
  let indexed = indexed_output_test_compile(indexed_source)
  dsl_render_scene(indexed, 0.0)
  assert_true(dsl_output_dither_mode(indexed) == DitherNone)
  indexed_output_test_assert_palette_membership(indexed)
  assert_true(unique_rgba_colors(indexed.surface) <= indexed.color_budget)

  let disabled_source = palette +
    "scene s 2x3 space=2d profile=indexed palette=p quantization=none {\n" +
    "  backdrop gradient from=#808080 to=#808080\n}\n"
  let disabled = indexed_output_test_compile(disabled_source)
  dsl_render_scene(disabled, 0.0)
  assert_eq(disabled.surface.get_pixel(0, 0), rgb(128, 128, 128))
  assert_true(!indexed_output_test_has_output(disabled))

  let legacy_source = palette +
    "scene s 2x3 space=2d profile=legacy palette=p quantization=palette {\n" +
    "  backdrop gradient from=#808080 to=#808080\n}\n"
  let legacy = indexed_output_test_compile(legacy_source)
  dsl_render_scene(legacy, 0.0)
  assert_true(indexed_output_test_has_output(legacy))
  indexed_output_test_assert_palette_membership(legacy)

  let dither_source = palette +
    "scene s 2x3 space=2d profile=indexed_dither palette=p {\n" +
    "  backdrop gradient from=#808080 to=#808080\n}\n"
  let dither = indexed_output_test_compile(dither_source)
  assert_true(dsl_output_dither_mode(dither) == DitherFloydSteinberg)
  let bayer_source = palette +
    "scene s 2x3 space=2d palette=p quantization=palette_bayer4 {\n" +
    "  backdrop gradient from=#808080 to=#808080\n}\n"
  let bayer = indexed_output_test_compile(bayer_source)
  assert_true(dsl_output_dither_mode(bayer) == DitherBayer4)
}

///|
test "indexed DSL: final quantization happens after effects" {
  let source =
    #|palette p { k #000000 w #ffffff }
    #|scene effect_first 3x2 space=2d profile=indexed palette=p {
    #|  backdrop gradient from=#808080 to=#808080
    #|  effect {
    #|    tint=w
    #|    tint_alpha=255
    #|  }
    #|}
    #|
  let scene = indexed_output_test_compile(source)
  dsl_render_scene(scene, 0.0)
  for i in 0..<scene.surface.pixels.length() {
    assert_eq(scene.surface.pixels[i], rgb(255, 255, 255))
  }
  match scene.indexed_output {
    Some(output) => {
      assert_eq(output.lint.unique_colors, 1)
      assert_eq(output.lint.off_palette_pixels, 0)
    }
    None => assert_true(false)
  }
}

///|
test "indexed DSL: palette and rgb outputs respect color budget" {
  let palette_source =
    #|palette p { a #000000 b #ff0000 c #00ff00 }
    #|scene budget 5x4 space=2d profile=indexed palette=p color_budget=3 {
    #|  backdrop gradient from=a to=c
    #|}
    #|
  let palette_scene = indexed_output_test_compile(palette_source)
  dsl_render_scene(palette_scene, 0.0)
  assert_true(unique_rgba_colors(palette_scene.surface) <= 3)
  indexed_output_test_assert_palette_membership(palette_scene)

  let rgb_source =
    #|scene rgb_budget 8x8 space=2d profile=rgb565 color_budget=2 {
    #|  backdrop gradient from=#123456 to=#fedcba
    #|}
    #|
  let rgb_scene = indexed_output_test_compile(rgb_source)
  dsl_render_scene(rgb_scene, 0.0)
  assert_true(unique_rgba_colors(rgb_scene.surface) <= 2)
  indexed_output_test_assert_palette_membership(rgb_scene)
  assert_eq(dsl_rgb_channel(255, 5), 255)
  assert_eq(dsl_rgb_channel(255, 6), 255)
  assert_eq(dsl_rgb_channel(0, 5), 0)
}

///|
test "indexed DSL: cached and uncached compilation produce identical output and lint" {
  g_dsl_parse_cache.clear()
  g_dsl_parse_cache_bytes[0] = 0L
  let source =
    #|palette p { a #102030 b #f0d0b0 ramp fade=(a,b) }
    #|scene cached 6x5 space=2d profile=indexed_dither palette=p {
    #|  backdrop gradient ramp=fade
    #|  effect {
    #|    vignette=40
    #|    scanlines=20
    #|  }
    #|}
    #|
  let uncached = indexed_output_test_compile(source)
  dsl_render_scene(uncached, 0.25)
  let len = indexed_output_test_store_source(source)
  let first = pf_dsl_load(len, 0, 0)
  let second = pf_dsl_load(len, 0, 0)
  assert_true(first > 0 && second > 0 && first != second)
  assert_eq(pf_dsl_render(first, 250.0), 1)
  assert_eq(pf_dsl_render(second, 250.0), 1)
  match (g_dsl_scenes.lookup(first), g_dsl_scenes.lookup(second)) {
    (Some(a), Some(b)) => {
      for i in 0..<uncached.surface.pixels.length() {
        assert_eq(a.surface.pixels[i], uncached.surface.pixels[i])
        assert_eq(b.surface.pixels[i], uncached.surface.pixels[i])
      }
      match (a.indexed_output, b.indexed_output, uncached.indexed_output) {
        (Some(ao), Some(bo), Some(uo)) => {
          assert_eq(ao.lint.unique_colors, uo.lint.unique_colors)
          assert_eq(ao.lint.off_palette_pixels, uo.lint.off_palette_pixels)
          assert_eq(ao.lint.max_error, uo.lint.max_error)
          assert_eq(bo.lint.unique_colors, uo.lint.unique_colors)
          assert_eq(bo.lint.off_palette_pixels, uo.lint.off_palette_pixels)
          assert_eq(bo.lint.max_error, uo.lint.max_error)
          for i in 0..<ao.frame.pixels.length() {
            assert_eq(ao.frame.pixels[i], bo.frame.pixels[i])
            assert_eq(ao.frame.pixels[i], uo.frame.pixels[i])
          }
        }
        _ => assert_true(false)
      }
    }
    _ => assert_true(false)
  }
  assert_eq(pf_dsl_destroy(first), 1)
  assert_eq(pf_dsl_destroy(second), 1)
  g_dsl_parse_cache.clear()
  g_dsl_parse_cache_bytes[0] = 0L
}

///|
test "indexed DSL: query ABI exposes packed indices, palette and unique count" {
  let source =
    #|palette p { a #000000 b #ffffff }
    #|scene abi 4x3 space=2d profile=indexed palette=p {
    #|  backdrop gradient from=a to=b
    #|}
    #|
  let len = indexed_output_test_store_source(source)
  let handle = pf_dsl_load(len, 0, 0)
  assert_true(handle > 0)
  assert_eq(pf_dsl_render(handle, 0.0), 1)
  let indices = pf_dsl_indices(handle)
  let palette = pf_dsl_palette(handle)
  assert_eq(indices.length(), 6)
  assert_eq(pf_dsl_palette_count(handle), palette.length())
  assert_true(palette.length() > 0)
  assert_true(pf_dsl_unique_colors(handle) <= palette.length())
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.indexed_output {
        Some(output) => {
          assert_eq(indices.length(), output.frame.byte_length())
          for y in 0..<scene.height {
            for x in 0..<scene.width {
              let packed = indices[y * output.frame.row_bytes + x / 2].to_int()
              let actual = if (x & 1) == 0 { packed >> 4 } else { packed & 15 }
              assert_eq(output.frame.get_index(x, y), actual)
            }
          }
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  assert_eq(pf_dsl_destroy(handle), 1)
}

///|
test "indexed DSL: profile, palette, budget, quantization and ramp diagnostics" {
  let unknown_profile =
    #|scene bad 2x2 space=2d profile=mystery {}
    #|
  match dsl_compile_source(unknown_profile, 0, 0) {
    Err(error) =>
      assert_true(error.text().contains("unknown profile 'mystery'"))
    Ok(_) => assert_true(false)
  }
  let unknown_palette =
    #|scene bad 2x2 space=2d profile=indexed palette=missing {}
    #|
  match dsl_compile_source(unknown_palette, 0, 0) {
    Err(error) =>
      assert_true(error.text().contains("unknown palette 'missing'"))
    Ok(_) => assert_true(false)
  }
  let missing_palette =
    #|scene bad 2x2 space=2d profile=indexed {}
    #|
  match dsl_compile_source(missing_palette, 0, 0) {
    Err(error) => assert_true(error.text().contains("requires a palette"))
    Ok(_) => assert_true(false)
  }
  let bad_budget =
    #|palette p { a #000000 }
    #|scene bad 2x2 space=2d profile=indexed palette=p color_budget=0 {}
    #|
  match dsl_compile_source(bad_budget, 0, 0) {
    Err(error) =>
      assert_true(error.text().contains("color_budget must be 1..256"))
    Ok(_) => assert_true(false)
  }
  let too_many_colors =
    #|palette p { a #000000 b #ffffff c #ff0000 }
    #|scene bad 2x2 space=2d profile=indexed palette=p color_budget=2 {}
    #|
  match dsl_compile_source(too_many_colors, 0, 0) {
    Err(error) =>
      assert_true(error.text().contains("unique colours exceed color_budget"))
    Ok(_) => assert_true(false)
  }
  let quantization_without_palette =
    #|scene bad 2x2 space=2d quantization=palette {}
    #|
  match dsl_compile_source(quantization_without_palette, 0, 0) {
    Err(error) => assert_true(error.text().contains("requires a palette"))
    Ok(_) => assert_true(false)
  }
  let bad_rgb_bits =
    #|scene bad 2x2 space=2d quantization=rgb(9,6,5) {}
    #|
  match dsl_compile_source(bad_rgb_bits, 0, 0) {
    Err(error) => assert_true(error.text().contains("bits must be 1..8"))
    Ok(_) => assert_true(false)
  }
  let missing_ramp =
    #|palette p { a #000000 b #ffffff }
    #|scene bad 2x2 space=2d palette=p { backdrop gradient ramp=nope }
    #|
  match dsl_compile_source(missing_ramp, 0, 0) {
    Err(error) => assert_true(error.text().contains("unknown ramp 'nope'"))
    Ok(_) => assert_true(false)
  }
  let short_ramp =
    #|palette p { a #000000 ramp short=(a) }
    #|scene bad 2x2 space=2d palette=p {}
    #|
  match dsl_compile_source(short_ramp, 0, 0) {
    Err(error) => assert_true(error.text().contains("needs at least 2 stops"))
    Ok(_) => assert_true(false)
  }
  let ramp_conflict =
    #|palette p { a #000000 b #ffffff ramp fade=(a,b) }
    #|scene bad 2x2 space=2d palette=p {
    #|  backdrop gradient ramp=fade colors=(a,b)
    #|}
    #|
  match dsl_compile_source(ramp_conflict, 0, 0) {
    Err(error) =>
      assert_true(error.text().contains("conflicts with colors/from/to"))
    Ok(_) => assert_true(false)
  }
  let unknown_stop =
    #|palette p { a #000000 ramp bad=(a,missing) }
    #|scene bad 2x2 space=2d palette=p {}
    #|
  match dsl_compile_source(unknown_stop, 0, 0) {
    Err(error) =>
      assert_true(
        error.text().contains("unknown colour 'missing' in ramp 'bad'"),
      )
    Ok(_) => assert_true(false)
  }

  let len = indexed_output_test_store_source(missing_palette)
  assert_eq(pf_dsl_scene_count(len), 1)
  let cached_first = indexed_output_test_store_source(missing_palette)
  assert_eq(pf_dsl_load(cached_first, 0, 0), 0)
  let cached_error = indexed_output_test_error_text()
  assert_eq(pf_dsl_load(cached_first, 0, 0), 0)
  assert_eq(indexed_output_test_error_text(), cached_error)
  assert_true(cached_error.contains("requires a palette"))
}
