///|
/// Compile fresh scenes/libraries from cached immutable parse documents. This
/// mirrors the compiler pipeline without re-parsing source and never reuses a
/// compiled scene, Stage, physics world, or framebuffer.

///|
fn dsl_compile_cached_scene(
  doc : DslDocument,
  libraries : FixedArray[DslLibrary],
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslDiagnostics] {
  match compiler_scene_index_error(doc, scene_index) {
    Some(error) => Err(DslDiagnostics::single(error))
    None => {
      let c : Compiler = {
        doc,
        colors: [],
        palettes: [],
        sprites: [],
        arts: [],
        materials: [],
        models: [],
        rigs: [],
        clips: [],
        names: [],
        name_origins: [],
        name_kinds: [],
        errors: [],
        err: None,
        alloc_bytes: 0L,
        generation_bytes: 0L,
        alloc_peak_bytes: 0L,
      }
      ignore(compiler_import_requested(c, libraries))
      compiler_build_assets(c)
      let scene_def = doc.scenes[scene_index.to_int()]
      compiler_validate_scene(c, scene_def)
      if compiler_has_err(c) {
        Err(compiler_diagnostics(c))
      } else {
        match dsl_compile_scene(c, scene_index, override_w, override_h) {
          Ok(scene) => Ok(scene)
          Err(error) =>
            if compiler_has_err(c) {
              Err(compiler_diagnostics(c))
            } else {
              Err(DslDiagnostics::single(error))
            }
        }
      }
    }
  }
}

///|
fn dsl_compile_cached_library(
  doc : DslDocument,
  libraries : FixedArray[DslLibrary],
) -> Result[DslLibrary, DslDiagnostics] {
  let c : Compiler = {
    doc,
    colors: [],
    palettes: [],
    sprites: [],
    arts: [],
    materials: [],
    models: [],
    rigs: [],
    clips: [],
    names: [],
    name_origins: [],
    name_kinds: [],
    errors: [],
    err: None,
    alloc_bytes: 0L,
    generation_bytes: 0L,
    alloc_peak_bytes: 0L,
  }
  if doc.library_name == "" {
    compiler_fail(c, 1, 1, "library source missing 'library <name>'")
  }
  if doc.scenes.length() > 0 {
    compiler_fail(c, 1, 1, "library source cannot declare scenes")
  }
  for import_def in doc.imports {
    if import_def.name == doc.library_name {
      compiler_fail(
        c,
        import_def.line,
        import_def.col,
        "library '" + import_def.name + "' cannot import itself",
      )
    } else {
      match compiler_find_library(libraries, import_def.name) {
        Some(library) => compiler_import_library(c, library)
        None =>
          compiler_fail(
            c,
            import_def.line,
            import_def.col,
            "unknown library '" + import_def.name + "'",
          )
      }
    }
  }
  compiler_build_assets(c)
  if compiler_has_err(c) {
    Err(compiler_diagnostics(c))
  } else {
    Ok({
      name: doc.library_name,
      names: compiler_name_entries(c),
      colors: c.palettes,
      sprites: c.sprites,
      arts: c.arts,
      materials: c.materials,
      models: c.models,
      rigs: c.rigs,
      clips: c.clips,
    })
  }
}

///|
fn dsl_compile_source_cached(
  source : String,
  byte_len : Int32,
  libraries : FixedArray[DslLibrary],
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslDiagnostics] {
  match dsl_parse_cached(source, byte_len) {
    Err(error) => Err(DslDiagnostics::single(error))
    Ok(doc) =>
      dsl_compile_cached_scene(
        doc, libraries, scene_index, override_w, override_h,
      )
  }
}

///|
fn dsl_compile_library_cached(
  source : String,
  byte_len : Int32,
  libraries : FixedArray[DslLibrary],
) -> Result[DslLibrary, DslDiagnostics] {
  match dsl_parse_cached(source, byte_len) {
    Err(error) => Err(DslDiagnostics::single(error))
    Ok(doc) => dsl_compile_cached_library(doc, libraries)
  }
}
