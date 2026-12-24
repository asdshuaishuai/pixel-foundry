///|
let g_dsl_param_empty_bytes : FixedArray[Byte] = FixedArray::make(
  0,
  (0).to_byte(),
)

///|
fn dsl_param_definition(handle : Int32, index : Int32) -> DslParamDef? {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.params.definition(index)
    None => None
  }
}

///|
fn dsl_param_optional_number(value : Double?) -> Double {
  match value {
    Some(number) => number
    None => 0.0 / 0.0
  }
}

///|
fn dsl_param_ffi_error(message : String) -> Int32 {
  dsl_store_error_text("1:1: " + message)
  0
}

///|
/// Number of scene-level parameters. Type codes are number=0, enum=1,
/// bool=2 and string=3.
#export_name("pf_dsl_param_count")
pub fn pf_dsl_param_count(handle : Int32) -> Int32 {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) => scene.params.count()
    None => 0
  }
}

///|
#export_name("pf_dsl_param_name_ptr")
pub fn pf_dsl_param_name_ptr(handle : Int32, index : Int32) -> FixedArray[Byte] {
  match dsl_param_definition(handle, index) {
    Some(def) => def.name_bytes
    None => g_dsl_param_empty_bytes
  }
}

///|
#export_name("pf_dsl_param_name_len")
pub fn pf_dsl_param_name_len(handle : Int32, index : Int32) -> Int32 {
  match dsl_param_definition(handle, index) {
    Some(def) => def.name_bytes.length()
    None => 0
  }
}

///|
#export_name("pf_dsl_param_type")
pub fn pf_dsl_param_type(handle : Int32, index : Int32) -> Int32 {
  match dsl_param_definition(handle, index) {
    Some(def) => def.param_type.code()
    None => -1
  }
}

///|
/// Float64 default encoding: number value, enum option index, bool 1/0.
/// Unspecified min/max/step use NaN; the reserved string type currently encodes as 0.
#export_name("pf_dsl_param_default")
pub fn pf_dsl_param_default(handle : Int32, index : Int32) -> Double {
  match dsl_param_definition(handle, index) {
    Some(def) => def.default_value.number()
    None => 0.0 / 0.0
  }
}

///|
#export_name("pf_dsl_param_min")
pub fn pf_dsl_param_min(handle : Int32, index : Int32) -> Double {
  match dsl_param_definition(handle, index) {
    Some(def) => dsl_param_optional_number(def.min)
    None => 0.0 / 0.0
  }
}

///|
#export_name("pf_dsl_param_max")
pub fn pf_dsl_param_max(handle : Int32, index : Int32) -> Double {
  match dsl_param_definition(handle, index) {
    Some(def) => dsl_param_optional_number(def.max)
    None => 0.0 / 0.0
  }
}

///|
#export_name("pf_dsl_param_step")
pub fn pf_dsl_param_step(handle : Int32, index : Int32) -> Double {
  match dsl_param_definition(handle, index) {
    Some(def) => dsl_param_optional_number(def.step)
    None => 0.0 / 0.0
  }
}

///|
/// Current value using the same Float64 encoding as `pf_dsl_param_default`.
#export_name("pf_dsl_param_value")
pub fn pf_dsl_param_value(handle : Int32, index : Int32) -> Double {
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.params.value(index) {
        Some(value) => value.number()
        None => 0.0 / 0.0
      }
    None => 0.0 / 0.0
  }
}

///|
#export_name("pf_dsl_param_enum_count")
pub fn pf_dsl_param_enum_count(handle : Int32, index : Int32) -> Int32 {
  match dsl_param_definition(handle, index) {
    Some(def) =>
      if def.param_type.code() == DSL_PARAM_ENUM {
        def.values.length()
      } else {
        0
      }
    None => 0
  }
}

///|
#export_name("pf_dsl_param_enum_name_ptr")
pub fn pf_dsl_param_enum_name_ptr(
  handle : Int32,
  index : Int32,
  value_index : Int32,
) -> FixedArray[Byte] {
  match dsl_param_definition(handle, index) {
    Some(def) =>
      if def.param_type.code() == DSL_PARAM_ENUM &&
        value_index >= 0 &&
        value_index < def.value_bytes.length() {
        def.value_bytes[value_index]
      } else {
        g_dsl_param_empty_bytes
      }
    None => g_dsl_param_empty_bytes
  }
}

///|
#export_name("pf_dsl_param_enum_name_len")
pub fn pf_dsl_param_enum_name_len(
  handle : Int32,
  index : Int32,
  value_index : Int32,
) -> Int32 {
  match dsl_param_definition(handle, index) {
    Some(def) =>
      if def.param_type.code() == DSL_PARAM_ENUM &&
        value_index >= 0 &&
        value_index < def.value_bytes.length() {
        def.value_bytes[value_index].length()
      } else {
        0
      }
    None => 0
  }
}

///|
/// Returns 1 on success, 0 on invalid handle/index/type/range. Failures are
/// reported through the existing `.pxs` error buffer and do not mutate values.
#export_name("pf_dsl_set_param_number")
pub fn pf_dsl_set_param_number(
  handle : Int32,
  index : Int32,
  value : Double,
) -> Int32 {
  dsl_clear_error()
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.set_param_number(index, value) {
        Ok(_) => 1
        Err(error) => {
          dsl_store_error_text(error.text())
          0
        }
      }
    None => dsl_param_ffi_error("invalid scene handle")
  }
}

///|
#export_name("pf_dsl_set_param_bool")
pub fn pf_dsl_set_param_bool(
  handle : Int32,
  index : Int32,
  value : Int32,
) -> Int32 {
  dsl_clear_error()
  if value != 0 && value != 1 {
    return dsl_param_ffi_error("bool parameter value must be 0 or 1")
  }
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.set_param_bool(index, value == 1) {
        Ok(_) => 1
        Err(error) => {
          dsl_store_error_text(error.text())
          0
        }
      }
    None => dsl_param_ffi_error("invalid scene handle")
  }
}

///|
#export_name("pf_dsl_set_param_enum")
pub fn pf_dsl_set_param_enum(
  handle : Int32,
  index : Int32,
  value_index : Int32,
) -> Int32 {
  dsl_clear_error()
  match g_dsl_scenes.lookup(handle) {
    Some(scene) =>
      match scene.set_param_enum(index, value_index) {
        Ok(_) => 1
        Err(error) => {
          dsl_store_error_text(error.text())
          0
        }
      }
    None => dsl_param_ffi_error("invalid scene handle")
  }
}
