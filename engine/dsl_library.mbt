///|
/// Compile a reusable asset library from already-loaded dependencies. Import
/// edges are flattened at compile time, so cycles and forward references are
/// impossible by construction.
fn dsl_compile_library_with_libraries(
  source : String,
  libraries : FixedArray[DslLibrary],
) -> Result[DslLibrary, DslDiagnostics] {
  match dsl_parse(source) {
    Err(error) => Err(DslDiagnostics::single(error))
    Ok(doc) => {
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
      // Asset and declaration diagnostics are independent of import validity.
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
  }
}

///|
#warnings("-unused_value")
fn dsl_compile_library(source : String) -> Result[DslLibrary, DslDiagnostics] {
  dsl_compile_library_with_libraries(
    source,
    FixedArray::make(0, {
      name: "",
      names: [],
      colors: [],
      sprites: [],
      arts: [],
      materials: [],
      models: [],
      rigs: [],
      clips: [],
    }),
  )
}
