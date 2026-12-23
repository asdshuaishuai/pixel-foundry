///|
fn compiler_get_model_index(c : Compiler, name : String) -> Int32 {
  for i in 0..<c.models.length() {
    if c.models[i].name == name {
      return i
    }
  }
  -1
}

///|
fn compiler_find_model(c : Compiler, name : String) -> DslCompiledModel? {
  let idx = compiler_get_model_index(c, name)
  if idx >= 0 {
    Some(c.models[idx])
  } else {
    None
  }
}

///|
fn compiler_declares_model(c : Compiler, name : String) -> Bool {
  for model in c.doc.models {
    if model.name == name {
      return true
    }
  }
  match compiler_find_model(c, name) {
    Some(_) => true
    None => false
  }
}

///|
fn compiler_try_get_model(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> DslCompiledModel? {
  match compiler_find_model(c, name) {
    Some(model) => Some(model)
    None => {
      if !compiler_declares_model(c, name) {
        compiler_fail(c, line, col, "unknown model '" + name + "'")
      }
      None
    }
  }
}

///|
fn compiler_get_model(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> DslCompiledModel {
  match compiler_try_get_model(c, name, line, col) {
    Some(model) => model
    None =>
      {
        name: "",
        origin: "",
        stack: SliceStack::new(1, 1, 1),
        material: StackMaterial::none(),
        alloc_bytes: 0L,
        alloc_peak_bytes: 0L,
      }
  }
}

///|
fn compiler_get_clip_index(c : Compiler, name : String) -> Int32 {
  for i in 0..<c.clips.length() {
    if c.clips[i].name == name {
      return i
    }
  }
  -1
}

///|
fn compiler_get_material(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> StackMaterial {
  for i in 0..<c.materials.length() {
    if c.materials[i].name == name {
      let m = c.materials[i].material
      return StackMaterial::new(m.specular, m.shine, m.rim, m.bands)
    }
  }
  compiler_fail(c, line, col, "unknown material '" + name + "'")
  StackMaterial::none()
}
