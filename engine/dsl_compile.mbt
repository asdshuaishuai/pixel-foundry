///|
fn compiler_build_materials(c : Compiler) -> Unit {
  for material in c.doc.materials {
    c.materials.push(material)
  }
}

///|
fn compiler_build_assets(c : Compiler) -> Unit {
  ignore(compiler_validate_document_names_origin_aware(c))
  compiler_build_colors(c)
  compiler_build_materials(c)
  compiler_build_sprites(c)
  compiler_build_arts(c)
  compiler_build_models(c)
  compiler_build_rigs(c)
  compiler_build_clips(c)
}

///|
fn compiler_import_key(
  imported : Array[String],
  kind : String,
  name : String,
) -> Bool {
  let key = compiler_name_key(kind, name)
  for candidate in imported {
    if candidate == key {
      return true
    }
  }
  false
}

///|
fn compiler_import_asset(
  c : Compiler,
  imported : Array[String],
  kind : String,
  name : String,
  origin : String,
) -> Bool {
  if !compiler_import_key(imported, kind, name) {
    return false
  }
  for i in 0..<c.names.length() {
    if c.names[i] == name && c.name_kinds[i] == kind {
      return c.name_origins[i] == origin
    }
  }
  false
}

///|
fn compiler_import_library(c : Compiler, library : DslLibrary) -> Unit {
  let imported : Array[String] = []
  for entry in library.names {
    if compiler_claim_origin_name(
        c,
        entry.name,
        entry.origin,
        entry.kind,
        1,
        1,
        true,
      ) {
      imported.push(compiler_name_key(entry.kind, entry.name))
    }
  }
  for palette in library.colors {
    if compiler_import_asset(
        c,
        imported,
        "palette",
        palette.name,
        palette.origin,
      ) {
      c.palettes.push({
        name: palette.name,
        colors: palette.colors,
        origin: palette.origin,
        is_local: false,
      })
      for color in palette.colors {
        c.colors.push(color)
      }
    }
  }
  for sprite in library.sprites {
    if compiler_import_asset(c, imported, "sprite", sprite.name, sprite.origin) {
      ignore(
        compiler_charge_retained_alloc(
          c,
          sprite.alloc_bytes,
          1,
          1,
          "imported sprite '" + sprite.name + "'",
        ),
      )
      c.sprites.push(sprite)
    }
  }
  for art in library.arts {
    if compiler_import_asset(c, imported, "art", art.name, art.origin) {
      c.arts.push(art)
    }
  }
  for material in library.materials {
    if compiler_import_key(imported, "material", material.name) {
      c.materials.push(material)
    }
  }
  for model in library.models {
    if compiler_import_asset(c, imported, "model", model.name, model.origin) {
      ignore(
        compiler_charge_retained_alloc(
          c,
          model.alloc_bytes,
          1,
          1,
          "imported model '" + model.name + "'",
        ),
      )
      c.models.push(model)
    }
  }
  for rig in library.rigs {
    if compiler_import_asset(c, imported, "rig", rig.name, rig.origin) {
      ignore(
        compiler_charge_retained_alloc(
          c,
          rig.alloc_bytes,
          1,
          1,
          "imported rig '" + rig.name + "'",
        ),
      )
      c.rigs.push(rig)
    }
  }
  for clip in library.clips {
    if compiler_import_asset(c, imported, "clip", clip.name, clip.origin) {
      ignore(
        compiler_charge_retained_alloc(
          c,
          clip.alloc_bytes,
          1,
          1,
          "imported clip '" + clip.name + "'",
        ),
      )
      c.clips.push(clip)
    }
  }
}

///|
fn compiler_find_library(
  libraries : FixedArray[DslLibrary],
  name : String,
) -> DslLibrary? {
  for library in libraries {
    if library.name == name {
      return Some(library)
    }
  }
  None
}

///|
fn compiler_validate_imports(
  c : Compiler,
  libraries : FixedArray[DslLibrary],
) -> Bool {
  let mut valid = true
  for import_def in c.doc.imports {
    match compiler_find_library(libraries, import_def.name) {
      None => {
        let message = if libraries.length() == 0 {
          "library '" + import_def.name + "' is not loaded"
        } else {
          "unknown library '" + import_def.name + "'"
        }
        compiler_fail(c, import_def.line, import_def.col, message)
        valid = false
      }
      Some(_) => ()
    }
  }
  valid
}

///|
fn compiler_import_requested(
  c : Compiler,
  libraries : FixedArray[DslLibrary],
) -> Bool {
  let valid = compiler_validate_imports(c, libraries)
  // Keep importing valid dependencies even when another import is invalid so
  // later independent asset and scene diagnostics are not hidden.
  for import_def in c.doc.imports {
    match compiler_find_library(libraries, import_def.name) {
      Some(library) => compiler_import_library(c, library)
      None => ()
    }
  }
  valid
}

///|
fn compiler_scene_index_error(
  doc : DslDocument,
  scene_index : Int32,
) -> DslError? {
  if doc.scenes.length() == 0 {
    return Some(
      DslError::new(1, 1, "no scene declaration found in .pxs source"),
    )
  }
  if scene_index < 0 || scene_index >= doc.scenes.length() {
    return Some(
      DslError::new(
        1,
        1,
        "scene index " +
        scene_index.to_string() +
        " out of range (" +
        doc.scenes.length().to_string() +
        " scene(s) in source)",
      ),
    )
  }
  None
}

///|
fn dsl_compile_document_with_libraries(
  source : String,
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
  libraries : FixedArray[DslLibrary],
) -> Result[DslScene, DslDiagnostics] {
  match dsl_parse(source) {
    Err(error) => Err(DslDiagnostics::single(error))
    Ok(doc) =>
      // Scene selection is structural: reject it before imports or any asset
      // allocation, so an old import error cannot mask an invalid index.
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
          let scene = doc.scenes[scene_index.to_int()]
          compiler_validate_scene_with_overrides(
            c, scene, override_w, override_h,
          )
          if compiler_has_err(c) {
            return Err(compiler_diagnostics(c))
          }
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
fn dsl_compile_document(
  source : String,
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
  library : DslLibrary?,
) -> Result[DslScene, DslDiagnostics] {
  match library {
    Some(lib) =>
      dsl_compile_document_with_libraries(
        source,
        scene_index,
        override_w,
        override_h,
        FixedArray::from_array([lib]),
      )
    None =>
      dsl_compile_document_with_libraries(
        source,
        scene_index,
        override_w,
        override_h,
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
}

///|
#warnings("-unused_value")
fn dsl_compile_source(
  source : String,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslDiagnostics] {
  dsl_compile_document(source, 0, override_w, override_h, None)
}

///|
/// Compile a specific `scene` block (0-based index) from a multi-scene .pxs
/// source. All palette / sprite / material / model / rig / clip definitions are
/// shared across the scenes in the document.
#warnings("-unused_value")
fn dsl_compile_source_at(
  source : String,
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslDiagnostics] {
  dsl_compile_document(source, scene_index, override_w, override_h, None)
}

///|
#warnings("-unused_value")
fn dsl_compile_source_with_library(
  source : String,
  library : DslLibrary,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslDiagnostics] {
  dsl_compile_document(source, 0, override_w, override_h, Some(library))
}

///|
#warnings("-unused_value")
fn dsl_compile_source_at_with_library(
  source : String,
  library : DslLibrary,
  scene_index : Int32,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslDiagnostics] {
  dsl_compile_document(
    source,
    scene_index,
    override_w,
    override_h,
    Some(library),
  )
}
