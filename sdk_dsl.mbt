///|
/// WASM-facing .pxs DSL registry: a UTF-8 source scratch buffer (JS writes
/// bytes at the exported pointer), compiled scene handles (owned framebuffers),
/// and a diagnostic byte buffer with `line:col: message` text.
const DSL_INPUT_CAP : Int32 = 65536

///|
const DSL_ERROR_CAP : Int32 = 4096

///|
const DSL_SCENE_CAP : Int32 = 16

///|
let g_dsl_input : FixedArray[Byte] = FixedArray::make(DSL_INPUT_CAP, (0).to_byte())

///|
let g_dsl_error_buf : FixedArray[Byte] = FixedArray::make(DSL_ERROR_CAP, (0).to_byte())

///|
let g_dsl_error_len : FixedArray[Int32] = FixedArray::make(1, 0)

///|
let g_dsl_scenes : FixedArray[DslScene?] = FixedArray::make(DSL_SCENE_CAP, None)

///|
let g_dsl_empty : Surface = Surface::new(1, 1)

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
      let cp = ((b & 0x07) << 18) | ((b2 & 0x3F) << 12) | ((b3 & 0x3F) << 6) |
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
fn dsl_scene_slot_free(i : Int32) -> Bool {
  match g_dsl_scenes[i] {
    None => true
    Some(_) => false
  }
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
/// Compile `.pxs` source from the scratch buffer into an owned scene handle
/// (1..16), or return 0 and fill the error buffer with `line:col: message`.
/// `width`/`height` > 0 override the scene's declared dimensions.
#export_name("pf_dsl_load")
pub fn pf_dsl_load(len : Int32, width : Int32, height : Int32) -> Int32 {
  dsl_clear_error()
  if len <= 0 || len > DSL_INPUT_CAP {
    dsl_store_error_text("1:1: pxs source length out of range")
    return 0
  }
  let src = dsl_bytes_to_string(g_dsl_input, len)
  match dsl_compile_source(src, width, height) {
    Err(e) => {
      dsl_store_error_text(e.text())
      0
    }
    Ok(scene) => {
      let mut slot = -1
      let mut i = 0
      while i < DSL_SCENE_CAP && slot < 0 {
        if dsl_scene_slot_free(i) {
          slot = i.to_int()
        }
        i += 1
      }
      if slot < 0 {
        dsl_store_error_text("1:1: too many .pxs scenes loaded (max 16)")
        0
      } else {
        g_dsl_scenes[slot] = Some(scene)
        slot + 1
      }
    }
  }
}

///|
/// Render scene handle at absolute timestamp `time_ms` milliseconds.
/// Returns 1 on success, 0 for an invalid handle.
#export_name("pf_dsl_render")
pub fn pf_dsl_render(handle : Int32, time_ms : Double) -> Int32 {
  let idx = handle - 1
  if idx < 0 || idx >= DSL_SCENE_CAP {
    return 0
  }
  match g_dsl_scenes[idx] {
    Some(scene) => {
      dsl_render_scene(scene, time_ms / 1000.0)
      1
    }
    None => 0
  }
}

///|
#export_name("pf_dsl_pixels")
pub fn pf_dsl_pixels(handle : Int32) -> FixedArray[Int32] {
  let idx = handle - 1
  if idx >= 0 && idx < DSL_SCENE_CAP {
    match g_dsl_scenes[idx] {
      Some(scene) => return scene.surface.pixels
      None => ()
    }
  }
  g_dsl_empty.pixels
}

///|
#export_name("pf_dsl_size")
pub fn pf_dsl_size(handle : Int32) -> Int32 {
  let idx = handle - 1
  if idx >= 0 && idx < DSL_SCENE_CAP {
    match g_dsl_scenes[idx] {
      Some(scene) => return scene.width
      None => ()
    }
  }
  0
}

///|
#export_name("pf_dsl_height")
pub fn pf_dsl_height(handle : Int32) -> Int32 {
  let idx = handle - 1
  if idx >= 0 && idx < DSL_SCENE_CAP {
    match g_dsl_scenes[idx] {
      Some(scene) => return scene.height
      None => ()
    }
  }
  0
}

///|
#export_name("pf_dsl_destroy")
pub fn pf_dsl_destroy(handle : Int32) -> Int32 {
  let idx = handle - 1
  if idx < 0 || idx >= DSL_SCENE_CAP {
    return 0
  }
  match g_dsl_scenes[idx] {
    Some(_) => {
      g_dsl_scenes[idx] = None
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
