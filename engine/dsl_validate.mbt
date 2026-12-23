///|
fn compiler_claim_name(
  c : Compiler,
  names : Array[String],
  name : String,
  line : Int32,
  col : Int32,
  kind : String,
) -> Bool {
  for existing in names {
    if existing == name {
      compiler_fail(c, line, col, "duplicate " + kind + " '" + name + "'")
      return false
    }
  }
  names.push(name)
  true
}

///|
fn compiler_validate_scene_names(c : Compiler, scene : DslSceneDef) -> Bool {
  let names : Array[String] = []
  let mut valid = true
  for entity in scene.entities {
    if !compiler_claim_name(
        c,
        names,
        entity.name,
        entity.line,
        entity.col,
        "entity",
      ) {
      valid = false
    }
  }
  valid
}
