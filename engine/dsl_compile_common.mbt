///|
/// Cumulative compiler allocation budget. The accounting covers RGBA pixel
/// payloads and the small fixed-array workspaces owned by the DSL compiler;
/// language-runtime heap overhead is intentionally not estimated.
const DSL_ALLOC_BUDGET_BYTES : Int64 = 268435456

///|
/// Maximum transient allocation charged while building one asset or scene.
/// A largest supported generated model (including slice sprites, stack and
/// normal/emissive maps) stays below this limit.
const DSL_ALLOC_PEAK_BYTES : Int64 = 134217728

///|
priv struct Compiler {
  doc : DslDocument
  colors : Array[DslColorPair]
  palettes : Array[DslPaletteSnapshot]
  sprites : Array[DslNamedSprite]
  arts : Array[DslNamedArt]
  materials : Array[DslNamedMaterial]
  models : Array[DslCompiledModel]
  rigs : Array[DslCompiledRig]
  clips : Array[DslCompiledClip]
  names : Array[String]
  name_origins : Array[String]
  name_kinds : Array[String]
  errors : Array[DslError]
  mut err : DslError?
  mut alloc_bytes : Int64
  mut generation_bytes : Int64
  mut alloc_peak_bytes : Int64
}

///|
fn compiler_has_err(c : Compiler) -> Bool {
  c.errors.length() > 0
}

///|
fn compiler_error_count(c : Compiler) -> Int32 {
  c.errors.length()
}

///|
fn compiler_failed_since(c : Compiler, start : Int32) -> Bool {
  c.errors.length() != start
}

///|
fn compiler_fail(c : Compiler, line : Int32, col : Int32, msg : String) -> Unit {
  let error = DslError::new(line, col, msg)
  c.errors.push(error)
  match c.err {
    Some(_) => ()
    None => c.err = Some(error)
  }
}

///|
fn compiler_diagnostics(c : Compiler) -> DslDiagnostics {
  let diagnostics = DslDiagnostics::new()
  for error in c.errors {
    diagnostics.push(error)
  }
  diagnostics
}

///|
fn compiler_source_origin(c : Compiler) -> String {
  if c.doc.library_name == "" {
    "<source>"
  } else {
    c.doc.library_name
  }
}

///|
fn compiler_generation_begin(c : Compiler) -> Unit {
  c.generation_bytes = 0L
}

///|
fn compiler_charge_alloc(
  c : Compiler,
  bytes : Int64,
  line : Int32,
  col : Int32,
  label : String,
) -> Bool {
  if bytes < 0L ||
    c.alloc_bytes > DSL_ALLOC_BUDGET_BYTES - bytes ||
    c.generation_bytes > DSL_ALLOC_PEAK_BYTES - bytes {
    compiler_fail(
      c,
      line,
      col,
      label +
      " exceeds compiler allocation budget (cumulative " +
      DSL_ALLOC_BUDGET_BYTES.to_string() +
      " bytes, peak " +
      DSL_ALLOC_PEAK_BYTES.to_string() +
      " bytes)",
    )
    return false
  }
  c.alloc_bytes += bytes
  c.generation_bytes += bytes
  if c.generation_bytes > c.alloc_peak_bytes {
    c.alloc_peak_bytes = c.generation_bytes
  }
  true
}

///|
fn compiler_charge_retained_alloc(
  c : Compiler,
  bytes : Int64,
  line : Int32,
  col : Int32,
  label : String,
) -> Bool {
  if bytes < 0L || c.alloc_bytes > DSL_ALLOC_BUDGET_BYTES - bytes {
    compiler_fail(
      c,
      line,
      col,
      label +
      " exceeds compiler allocation budget (cumulative " +
      DSL_ALLOC_BUDGET_BYTES.to_string() +
      " bytes)",
    )
    return false
  }
  c.alloc_bytes += bytes
  true
}

///|
fn compiler_pixel_bytes(width : Int32, height : Int32) -> Int64 {
  width.to_int64() * height.to_int64() * 4L
}

///|
fn compiler_voxel_bytes(width : Int32, height : Int32, count : Int32) -> Int64 {
  width.to_int64() * height.to_int64() * count.to_int64() * 4L
}

///|
fn compiler_name_key(kind : String, name : String) -> String {
  kind + "\u0000" + name
}

///|
/// Claim one name in the document-wide namespace. Imported dependencies may
/// repeat a name only when both its kind and origin match; that is the diamond
/// case. A same-named declaration from another origin remains an error.
fn compiler_claim_origin_name(
  c : Compiler,
  name : String,
  origin : String,
  kind : String,
  line : Int32,
  col : Int32,
  dedup_same_origin : Bool,
) -> Bool {
  for i in 0..<c.names.length() {
    if c.names[i] == name {
      let same_origin = c.name_origins[i] == origin && c.name_kinds[i] == kind
      if dedup_same_origin && same_origin {
        return false
      }
      compiler_fail(c, line, col, "duplicate " + kind + " '" + name + "'")
      return false
    }
  }
  c.names.push(name)
  c.name_origins.push(origin)
  c.name_kinds.push(kind)
  true
}

///|
fn compiler_name_entries(c : Compiler) -> Array[DslNameEntry] {
  let entries : Array[DslNameEntry] = []
  for i in 0..<c.names.length() {
    entries.push({
      name: c.names[i],
      origin: c.name_origins[i],
      kind: c.name_kinds[i],
    })
  }
  entries
}

///|
fn compiler_validate_document_names_origin_aware(c : Compiler) -> Bool {
  let origin = compiler_source_origin(c)
  let mut valid = true
  for palette in c.doc.palettes {
    if !compiler_claim_origin_name(
        c,
        palette.name,
        origin,
        "palette",
        1,
        1,
        false,
      ) {
      valid = false
    }
  }
  for sprite in c.doc.sprites {
    if !compiler_claim_origin_name(
        c,
        sprite.name,
        origin,
        "sprite",
        sprite.line,
        sprite.col,
        false,
      ) {
      valid = false
    }
  }
  for art in c.doc.arts {
    if !compiler_claim_origin_name(
        c,
        art.name,
        origin,
        "art",
        art.line,
        art.col,
        false,
      ) {
      valid = false
    }
  }
  for material in c.doc.materials {
    if !compiler_claim_origin_name(
        c,
        material.name,
        origin,
        "material",
        1,
        1,
        false,
      ) {
      valid = false
    }
  }
  for model in c.doc.models {
    if !compiler_claim_origin_name(
        c,
        model.name,
        origin,
        "model",
        model.line,
        model.col,
        false,
      ) {
      valid = false
    }
  }
  for rig in c.doc.rigs {
    if !compiler_claim_origin_name(
        c,
        rig.name,
        origin,
        "rig",
        rig.line,
        rig.col,
        false,
      ) {
      valid = false
    }
  }
  for clip in c.doc.clips {
    if !compiler_claim_origin_name(
        c,
        clip.name,
        origin,
        "clip",
        clip.line,
        clip.col,
        false,
      ) {
      valid = false
    }
  }
  for scene in c.doc.scenes {
    if !compiler_claim_origin_name(
        c,
        scene.name,
        origin,
        "scene",
        scene.line,
        scene.col,
        false,
      ) {
      valid = false
    }
  }
  valid
}
