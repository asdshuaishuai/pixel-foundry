///|
/// WASM-facing .pxs DSL registry: a UTF-8 source scratch buffer (JS writes
/// bytes at the exported pointer), compiled scene handles (owned framebuffers),
/// and a diagnostic byte buffer with `line:col: message` text.
const DSL_INPUT_CAP : Int32 = 65536

///|
const DSL_ERROR_CAP : Int32 = 4096

///|
const DSL_SCENE_CAP : Int32 = 32

///|
fn dsl_bytes_to_string(buf : FixedArray[Byte], len : Int32) -> String {
  let chars : Array[Char] = []
  let mut i = 0
  while i < len {
    let b = buf[i].to_int() & 255
    if b < 128 {
      chars.push(b.to_char().unwrap_or('?'))
      i += 1
    } else if (b & 0xE0) == 0xC0 && i + 1 < len {
      let b2 = buf[i + 1].to_int() & 255
      let cp = ((b & 0x1F) << 6) | (b2 & 0x3F)
      chars.push(cp.to_char().unwrap_or('?'))
      i += 2
    } else if (b & 0xF0) == 0xE0 && i + 2 < len {
      let b2 = buf[i + 1].to_int() & 255
      let b3 = buf[i + 2].to_int() & 255
      let cp = ((b & 0x0F) << 12) | ((b2 & 0x3F) << 6) | (b3 & 0x3F)
      chars.push(cp.to_char().unwrap_or('?'))
      i += 3
    } else if (b & 0xF8) == 0xF0 && i + 3 < len {
      let b2 = buf[i + 1].to_int() & 255
      let b3 = buf[i + 2].to_int() & 255
      let b4 = buf[i + 3].to_int() & 255
      let cp = ((b & 0x07) << 18) |
        ((b2 & 0x3F) << 12) |
        ((b3 & 0x3F) << 6) |
        (b4 & 0x3F)
      chars.push(cp.to_char().unwrap_or('?'))
      i += 4
    } else {
      chars.push('?')
      i += 1
    }
  }
  String::from_array(chars)
}

///|
fn dsl_store_error_text(text : String) -> Unit {
  let chars = text.to_array()
  let n = if chars.length() > DSL_ERROR_CAP {
    DSL_ERROR_CAP
  } else {
    chars.length()
  }
  for i in 0..<n {
    let code = chars[i].to_int()
    g_dsl_error_buf[i] = (if code >= 0 && code < 128 { code } else { 63 }).to_byte()
  }
  g_dsl_error_len[0] = n
}

///|
fn dsl_clear_error() -> Unit {
  g_dsl_error_len[0] = 0
}

///|
/// Pointer to the UTF-8 `.pxs` input scratch buffer. JS copies `source.length`
/// bytes into memory at this address, then calls `pf_dsl_load(len, w, h)`.
#export_name("pf_dsl_buffer")
pub fn pf_dsl_buffer() -> FixedArray[Byte] {
  g_dsl_input
}

///|
#export_name("pf_dsl_buffer_cap")
pub fn pf_dsl_buffer_cap() -> Int32 {
  DSL_INPUT_CAP
}

///|
/// Count `scene` blocks in the current scratch `.pxs` source. Returns 0 and
/// fills the error buffer on parse failure (or when there are no scenes).
#export_name("pf_dsl_scene_count")
pub fn pf_dsl_scene_count(len : Int32) -> Int32 {
  dsl_clear_error()
  if len <= 0 || len > DSL_INPUT_CAP {
    dsl_store_error_text("1:1: pxs source length out of range")
    return 0
  }
  let src = dsl_bytes_to_string(g_dsl_input, len)
  match dsl_parse_cached(src, len) {
    Err(e) => {
      dsl_store_error_text(e.text())
      0
    }
    Ok(doc) => doc.scenes.length()
  }
}

///|
fn dsl_register_scene(scene : DslScene) -> Int32 {
  if !dsl_resident_can_alloc(scene.alloc_bytes) {
    dsl_store_resident_budget_error()
    return 0
  }
  let handle = g_dsl_scenes.register(scene)
  if handle == 0 {
    dsl_store_error_text("1:1: too many .pxs scenes loaded (max 32)")
  } else {
    dsl_resident_charge(scene.alloc_bytes)
  }
  handle
}

///|
fn dsl_load_scene(
  len : Int32,
  scene_index : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  dsl_clear_error()
  if len <= 0 || len > DSL_INPUT_CAP {
    dsl_store_error_text("1:1: pxs source length out of range")
    return 0
  }
  let src = dsl_bytes_to_string(g_dsl_input, len)
  let empty = FixedArray::make(0, dsl_empty_library())
  let result = dsl_compile_source_cached(
    src, len, empty, scene_index, width, height,
  )
  match result {
    Err(e) => {
      dsl_store_error_text(e.text())
      0
    }
    Ok(scene) => dsl_register_scene(scene)
  }
}

///|
fn dsl_empty_library() -> DslLibrary {
  {
    name: "",
    names: [],
    colors: [],
    sprites: [],
    arts: [],
    materials: [],
    models: [],
    rigs: [],
    clips: [],
  }
}

///|
fn dsl_loaded_libraries() -> FixedArray[DslLibrary] {
  let libraries : Array[DslLibrary] = []
  for handle in 1..<=DSL_SCENE_CAP {
    match g_dsl_libraries.lookup(handle) {
      Some(library) => libraries.push(library)
      None => ()
    }
  }
  FixedArray::from_array(libraries)
}

///|
fn dsl_libraries_from_handles(count : Int32) -> FixedArray[DslLibrary]? {
  if count < 0 || count > DSL_SCENE_CAP {
    return None
  }
  let libraries = FixedArray::make(count, dsl_empty_library())
  for i in 0..<count {
    match g_dsl_libraries.lookup(g_dsl_library_handles[i]) {
      Some(library) => libraries[i] = library
      None => return None
    }
  }
  Some(libraries)
}

///|
fn dsl_library_name_exists(name : String) -> Bool {
  for library in dsl_loaded_libraries() {
    if library.name == name {
      return true
    }
  }
  false
}

///|
#export_name("pf_dsl_library_scratch")
pub fn pf_dsl_library_scratch() -> FixedArray[Int32] {
  g_dsl_library_handles
}

///|
fn dsl_register_library(library : DslLibrary) -> Int32 {
  if dsl_library_name_exists(library.name) {
    dsl_store_error_text(
      "1:1: library '" + library.name + "' is already loaded",
    )
    return 0
  }
  let bytes = library.alloc_bytes()
  if !dsl_resident_can_alloc(bytes) {
    dsl_store_resident_budget_error()
    return 0
  }
  let handle = g_dsl_libraries.register(library)
  if handle == 0 {
    dsl_store_error_text("1:1: too many .pxs libraries loaded (max 32)")
  } else {
    dsl_resident_charge(bytes)
  }
  handle
}

///|
fn dsl_load_library(len : Int32, libraries : FixedArray[DslLibrary]) -> Int32 {
  dsl_clear_error()
  if len <= 0 || len > DSL_INPUT_CAP {
    dsl_store_error_text("1:1: pxs source length out of range")
    return 0
  }
  let src = dsl_bytes_to_string(g_dsl_input, len)
  let result = dsl_compile_library_cached(src, len, libraries)
  match result {
    Err(error) => {
      dsl_store_error_text(error.text())
      0
    }
    Ok(library) => dsl_register_library(library)
  }
}

///|
/// Compile the current scratch source as a reusable `library <name>` asset
/// library. Already loaded libraries are available for nested imports.
#export_name("pf_dsl_library_load")
pub fn pf_dsl_library_load(len : Int32) -> Int32 {
  dsl_load_library(len, dsl_loaded_libraries())
}

///|
/// Compile a library with an explicit dependency handle list in
/// `pf_dsl_library_scratch()`.
#export_name("pf_dsl_library_load_with_libraries")
pub fn pf_dsl_library_load_with_libraries(len : Int32, count : Int32) -> Int32 {
  match dsl_libraries_from_handles(count) {
    Some(libraries) => dsl_load_library(len, libraries)
    None => {
      dsl_clear_error()
      dsl_store_error_text("1:1: invalid library dependency handle list")
      0
    }
  }
}

///|
#export_name("pf_dsl_library_destroy")
pub fn pf_dsl_library_destroy(handle : Int32) -> Int32 {
  match g_dsl_libraries.lookup(handle) {
    Some(library) => {
      dsl_resident_release(library.alloc_bytes())
      g_dsl_libraries.destroy(handle)
      1
    }
    None => 0
  }
}

///|
fn dsl_load_scene_with_libraries(
  len : Int32,
  libraries : FixedArray[DslLibrary],
  scene_index : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  dsl_clear_error()
  if len <= 0 || len > DSL_INPUT_CAP {
    dsl_store_error_text("1:1: pxs source length out of range")
    return 0
  }
  let src = dsl_bytes_to_string(g_dsl_input, len)
  match
    dsl_compile_source_cached(src, len, libraries, scene_index, width, height) {
    Err(error) => {
      dsl_store_error_text(error.text())
      0
    }
    Ok(scene) => dsl_register_scene(scene)
  }
}

///|
fn dsl_load_scene_with_library(
  len : Int32,
  library_handle : Int32,
  scene_index : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  match g_dsl_libraries.lookup(library_handle) {
    Some(library) => {
      dsl_clear_error()
      if len <= 0 || len > DSL_INPUT_CAP {
        dsl_store_error_text("1:1: pxs source length out of range")
        return 0
      }
      let src = dsl_bytes_to_string(g_dsl_input, len)
      let libraries = FixedArray::from_array([library])
      let result = dsl_compile_source_cached(
        src, len, libraries, scene_index, width, height,
      )
      match result {
        Err(error) => {
          dsl_store_error_text(error.text())
          0
        }
        Ok(scene) => dsl_register_scene(scene)
      }
    }
    None => {
      dsl_clear_error()
      dsl_store_error_text("1:1: invalid library handle")
      0
    }
  }
}

///|
/// Compile `.pxs` source from the scratch buffer into an owned scene handle
/// (1..32), or return 0 and fill the error buffer with `line:col: message`.
/// `width`/`height` > 0 override the scene's declared dimensions.
/// For multi-scene sources this loads scene index 0.
#export_name("pf_dsl_load")
pub fn pf_dsl_load(len : Int32, width : Int32, height : Int32) -> Int32 {
  dsl_load_scene(len, 0, width, height)
}

///|
/// Like `pf_dsl_load`, but select a 0-based `scene_index` from a multi-scene
/// source; all assets declared at the top of the document are shared.
#export_name("pf_dsl_load_at")
pub fn pf_dsl_load_at(
  len : Int32,
  scene_index : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  dsl_load_scene(len, scene_index, width, height)
}

///|
/// Compile a scene with a previously loaded asset library. The source must
/// declare `import <library-name>` for the supplied library handle.
#export_name("pf_dsl_load_with_library")
pub fn pf_dsl_load_with_library(
  len : Int32,
  library_handle : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  dsl_load_scene_with_library(len, library_handle, 0, width, height)
}

///|
#export_name("pf_dsl_load_at_with_library")
pub fn pf_dsl_load_at_with_library(
  len : Int32,
  library_handle : Int32,
  scene_index : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  dsl_load_scene_with_library(len, library_handle, scene_index, width, height)
}

///|
/// Compile a scene with multiple imported libraries. Handles are read from
/// `pf_dsl_library_scratch()`.
#export_name("pf_dsl_load_with_libraries")
pub fn pf_dsl_load_with_libraries(
  len : Int32,
  count : Int32,
  scene_index : Int32,
  width : Int32,
  height : Int32,
) -> Int32 {
  match dsl_libraries_from_handles(count) {
    Some(libraries) =>
      dsl_load_scene_with_libraries(len, libraries, scene_index, width, height)
    None => {
      dsl_clear_error()
      dsl_store_error_text("1:1: invalid library handle list")
      0
    }
  }
}

///|
/// Render scene handle at absolute timestamp `time_ms` milliseconds.
/// Returns 1 on success, 0 for an invalid handle.
#export_name("pf_dsl_render")
pub fn pf_dsl_render(handle : Int32, time_ms : Double) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.validate_params() {
        Err(error) => {
          dsl_store_error_text(error.text())
          0
        }
        Ok(_) => {
          dsl_render_scene(scene, time_ms / 1000.0)
          if scene.render_error != "" {
            dsl_store_error_text("1:1: " + scene.render_error)
            0
          } else {
            1
          }
        }
      }
    None => 0
  }
}

///|
#export_name("pf_dsl_pixels")
pub fn pf_dsl_pixels(handle : Int32) -> FixedArray[Int32] {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.surface.pixels
    None => g_dsl_empty.pixels
  }
}

///|
#export_name("pf_dsl_size")
pub fn pf_dsl_size(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.width
    None => 0
  }
}

///|
#export_name("pf_dsl_height")
pub fn pf_dsl_height(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.height
    None => 0
  }
}

///|
#export_name("pf_dsl_destroy")
pub fn pf_dsl_destroy(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => {
      dsl_resident_release(scene.alloc_bytes)
      g_dsl_scenes.destroy(handle)
      1
    }
    None => 0
  }
}

///|
#export_name("pf_dsl_error_ptr")
pub fn pf_dsl_error_ptr() -> FixedArray[Byte] {
  g_dsl_error_buf
}

///|
#export_name("pf_dsl_error_len")
pub fn pf_dsl_error_len() -> Int32 {
  g_dsl_error_len[0]
}
