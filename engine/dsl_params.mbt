///|
pub const DSL_PARAM_NUMBER : Int32 = 0

///|
pub const DSL_PARAM_ENUM : Int32 = 1

///|
pub const DSL_PARAM_BOOL : Int32 = 2

///|
pub const DSL_PARAM_STRING : Int32 = 3

///|
#warnings("-unused_constructor")
pub enum DslParamType {
  DslParamNumber
  DslParamEnum
  DslParamBool
  DslParamString
}

///|
pub fn DslParamType::code(self : DslParamType) -> Int32 {
  match self {
    DslParamNumber => DSL_PARAM_NUMBER
    DslParamEnum => DSL_PARAM_ENUM
    DslParamBool => DSL_PARAM_BOOL
    DslParamString => DSL_PARAM_STRING
  }
}

///|
#warnings("-unused_constructor")
pub enum DslParamValue {
  DslParamNumberValue(Double)
  DslParamEnumValue(Int32)
  DslParamBoolValue(Bool)
  DslParamStringValue(String)
}

///|
pub fn DslParamValue::number(self : DslParamValue) -> Double {
  match self {
    DslParamNumberValue(value) => value
    DslParamEnumValue(index) => index.to_double()
    DslParamBoolValue(value) => if value { 1.0 } else { 0.0 }
    DslParamStringValue(_) => 0.0
  }
}

///|
/// Scene-level parameter schema entry. `default_expr` is retained for number
/// parameters so the default remains inspectable and deterministically re-evaluable.
pub struct DslParamDef {
  name : String
  name_bytes : FixedArray[Byte]
  param_type : DslParamType
  default_value : DslParamValue
  default_expr : DslExpr?
  min : Double?
  max : Double?
  step : Double?
  values : FixedArray[String]
  value_bytes : FixedArray[FixedArray[Byte]]
  line : Int32
  col : Int32
}

///|
fn dsl_param_name_bytes(name : String) -> FixedArray[Byte] {
  let bytes : Array[Byte] = []
  for ch in name.to_array() {
    bytes.push(ch.to_int().to_byte())
  }
  FixedArray::from_array(bytes)
}

///|
fn dsl_param_values_bytes(
  values : Array[String],
) -> FixedArray[FixedArray[Byte]] {
  let bytes : Array[FixedArray[Byte]] = []
  for value in values {
    bytes.push(dsl_param_name_bytes(value))
  }
  FixedArray::from_array(bytes)
}

///|
fn dsl_param_error(def : DslParamDef, message : String) -> DslError {
  DslError::new(def.line, def.col, "parameter '" + def.name + "' " + message)
}

///|
fn dsl_param_name_is_reserved(name : String) -> Bool {
  name == "t" || name == "tick" || name == "pi"
}

///|
fn dsl_param_range_error(def : DslParamDef, value : Double) -> DslError? {
  if !value.is_finite() {
    return Some(dsl_param_error(def, "must be finite"))
  }
  match def.min {
    Some(min) =>
      if value < min {
        return Some(dsl_param_error(def, "is below min"))
      }
    None => ()
  }
  match def.max {
    Some(max) =>
      if value > max {
        return Some(dsl_param_error(def, "is above max"))
      }
    None => ()
  }
  None
}

///|
fn dsl_validate_param_value(
  def : DslParamDef,
  value : DslParamValue,
) -> Result[Unit, DslError] {
  match (def.param_type, value) {
    (DslParamNumber, DslParamNumberValue(number)) =>
      match dsl_param_range_error(def, number) {
        Some(error) => Err(error)
        None => Ok(())
      }
    (DslParamEnum, DslParamEnumValue(index)) =>
      if index >= 0 && index < def.values.length() {
        Ok(())
      } else {
        Err(dsl_param_error(def, "enum value index is out of range"))
      }
    (DslParamBool, DslParamBoolValue(_)) => Ok(())
    (DslParamString, DslParamStringValue(_)) => Ok(())
    _ => Err(dsl_param_error(def, "value does not match its declared type"))
  }
}

///|
fn dsl_validate_param_definition(def : DslParamDef) -> Result[Unit, DslError] {
  if dsl_param_name_is_reserved(def.name) {
    return Err(dsl_param_error(def, "uses a reserved name"))
  }
  match def.param_type {
    DslParamNumber => {
      match def.min {
        Some(min) =>
          if !min.is_finite() {
            return Err(dsl_param_error(def, "min must be finite"))
          }
        None => ()
      }
      match def.max {
        Some(max) =>
          if !max.is_finite() {
            return Err(dsl_param_error(def, "max must be finite"))
          }
        None => ()
      }
      match (def.min, def.max) {
        (Some(min), Some(max)) =>
          if min > max {
            return Err(dsl_param_error(def, "min must be <= max"))
          }
        _ => ()
      }
      match def.step {
        Some(step) =>
          if !step.is_finite() || step <= 0.0 {
            return Err(dsl_param_error(def, "step must be positive and finite"))
          }
        None => ()
      }
      dsl_validate_param_value(def, def.default_value)
    }
    DslParamEnum => {
      if def.values.length() == 0 {
        return Err(dsl_param_error(def, "requires at least one enum value"))
      }
      for i in 0..<def.values.length() {
        for j in 0..<i {
          if def.values[i] == def.values[j] {
            return Err(
              dsl_param_error(
                def,
                "has duplicate enum value '" + def.values[i] + "'",
              ),
            )
          }
        }
      }
      dsl_validate_param_value(def, def.default_value)
    }
    DslParamBool | DslParamString =>
      dsl_validate_param_value(def, def.default_value)
  }
}

///|
/// Read-only numeric view over a parameter schema and its current values.
pub struct DslParamEnv {
  names : FixedArray[String]
  values : Array[DslParamValue]
}

///|
pub fn DslParamEnv::empty() -> DslParamEnv {
  { names: FixedArray::make(0, ""), values: [], }
}

///|
pub fn DslParamEnv::lookup(self : DslParamEnv, name : String) -> Double {
  for i in 0..<self.names.length() {
    if self.names[i] == name && i < self.values.length() {
      return self.values[i].number()
    }
  }
  0.0
}

///|
#warnings("-unused_constructor")
pub enum DslParamUpdate {
  DslParamNumberUpdate(String, Double)
  DslParamBoolUpdate(String, Bool)
  DslParamEnumUpdate(String, Int32)
}

///|
/// Immutable schema plus the scene's mutable current values. All batch updates
/// are validated before any value is written.
pub struct DslParamState {
  schema : FixedArray[DslParamDef]
  names : FixedArray[String]
  values : Array[DslParamValue]
}

///|
pub fn DslParamState::from_definitions(
  definitions : Array[DslParamDef],
) -> Result[DslParamState, DslError] {
  let schema = FixedArray::from_array(definitions)
  let names : Array[String] = []
  let values : Array[DslParamValue] = []
  for i in 0..<schema.length() {
    let def = schema[i]
    for j in 0..<i {
      if schema[j].name == def.name {
        return Err(dsl_param_error(def, "has a duplicate name"))
      }
    }
    match dsl_validate_param_definition(def) {
      Err(error) => return Err(error)
      Ok(_) => ()
    }
    names.push(def.name)
    values.push(def.default_value)
  }
  Ok({ schema, names: FixedArray::from_array(names), values, })
}

///|
pub fn DslParamState::env(self : DslParamState) -> DslParamEnv {
  { names: self.names, values: self.values, }
}

///|
pub fn DslParamState::count(self : DslParamState) -> Int32 {
  self.schema.length()
}

///|
pub fn DslParamState::definition(
  self : DslParamState,
  index : Int32,
) -> DslParamDef? {
  if index < 0 || index >= self.schema.length() {
    None
  } else {
    Some(self.schema[index])
  }
}

///|
pub fn DslParamState::value(
  self : DslParamState,
  index : Int32,
) -> DslParamValue? {
  if index < 0 || index >= self.values.length() {
    None
  } else {
    Some(self.values[index])
  }
}

///|
pub fn DslParamState::validate(self : DslParamState) -> Result[Unit, DslError] {
  if self.values.length() != self.schema.length() {
    return Err(DslError::new(1, 1, "parameter state does not match schema"))
  }
  for i in 0..<self.schema.length() {
    match dsl_validate_param_value(self.schema[i], self.values[i]) {
      Err(error) => return Err(error)
      Ok(_) => ()
    }
  }
  Ok(())
}

///|
pub fn DslParamState::set_params(
  self : DslParamState,
  updates : Array[DslParamUpdate],
) -> Result[Unit, DslError] {
  let indices : Array[Int32] = []
  let values : Array[DslParamValue] = []
  for update in updates {
    let name = match update {
      DslParamNumberUpdate(name, _)
      | DslParamBoolUpdate(name, _)
      | DslParamEnumUpdate(name, _) => name
    }
    let mut found = -1
    for i in 0..<self.schema.length() {
      if self.schema[i].name == name {
        found = i
        break
      }
    }
    if found < 0 {
      return Err(DslError::new(1, 1, "unknown parameter '" + name + "'"))
    }
    for existing in indices {
      if existing == found {
        return Err(
          dsl_param_error(self.schema[found], "is updated more than once"),
        )
      }
    }
    let value = match update {
      DslParamNumberUpdate(_, number) => DslParamNumberValue(number)
      DslParamBoolUpdate(_, flag) => DslParamBoolValue(flag)
      DslParamEnumUpdate(_, index) => DslParamEnumValue(index)
    }
    match dsl_validate_param_value(self.schema[found], value) {
      Err(error) => return Err(error)
      Ok(_) => ()
    }
    indices.push(found)
    values.push(value)
  }
  for i in 0..<indices.length() {
    self.values[indices[i]] = values[i]
  }
  Ok(())
}

///|
fn DslParamState::set_index(
  self : DslParamState,
  index : Int32,
  value : DslParamValue,
) -> Result[Unit, DslError] {
  match self.definition(index) {
    None => Err(DslError::new(1, 1, "parameter index is out of range"))
    Some(def) =>
      match dsl_validate_param_value(def, value) {
        Err(error) => Err(error)
        Ok(_) => {
          self.values[index] = value
          Ok(())
        }
      }
  }
}

///|
pub fn DslParamState::set_number(
  self : DslParamState,
  index : Int32,
  value : Double,
) -> Result[Unit, DslError] {
  match self.definition(index) {
    Some(def) =>
      if def.param_type.code() != DSL_PARAM_NUMBER {
        Err(dsl_param_error(def, "is not a number"))
      } else {
        self.set_index(index, DslParamNumberValue(value))
      }
    None => Err(DslError::new(1, 1, "parameter index is out of range"))
  }
}

///|
pub fn DslParamState::set_bool(
  self : DslParamState,
  index : Int32,
  value : Bool,
) -> Result[Unit, DslError] {
  match self.definition(index) {
    Some(def) =>
      if def.param_type.code() != DSL_PARAM_BOOL {
        Err(dsl_param_error(def, "is not a bool"))
      } else {
        self.set_index(index, DslParamBoolValue(value))
      }
    None => Err(DslError::new(1, 1, "parameter index is out of range"))
  }
}

///|
pub fn DslParamState::set_enum(
  self : DslParamState,
  index : Int32,
  value : Int32,
) -> Result[Unit, DslError] {
  match self.definition(index) {
    Some(def) =>
      if def.param_type.code() != DSL_PARAM_ENUM {
        Err(dsl_param_error(def, "is not an enum"))
      } else {
        self.set_index(index, DslParamEnumValue(value))
      }
    None => Err(DslError::new(1, 1, "parameter index is out of range"))
  }
}

///|
fn dsl_param_env_from_definitions(
  definitions : Array[DslParamDef],
) -> DslParamEnv {
  let names : Array[String] = []
  let values : Array[DslParamValue] = []
  for def in definitions {
    names.push(def.name)
    values.push(def.default_value)
  }
  { names: FixedArray::from_array(names), values, }
}

///|
fn dsl_expr_uses_unknown_param(
  expr : DslExpr,
  definitions : Array[DslParamDef],
) -> String? {
  let pending : Array[DslExpr] = [expr]
  while pending.length() > 0 {
    let current = pending.pop().unwrap_or(dsl_zero())
    match current {
      DslVar(name) => {
        let mut known = name == "t" || name == "tick" || name == "pi"
        if !known {
          for def in definitions {
            if def.name == name {
              known = true
              break
            }
          }
        }
        if !known {
          return Some(name)
        }
      }
      DslBin(_, left, right) => {
        pending.push(left)
        pending.push(right)
      }
      DslCall(_, args) =>
        for arg in args {
          pending.push(arg)
        }
      DslNum(_) => ()
    }
  }
  None
}

///|
pub fn dsl_validate_param_refs(
  definitions : Array[DslParamDef],
  expressions : Array[(DslExpr, Int32, Int32)],
) -> DslError? {
  for entry in expressions {
    let (expr, line, col) = entry
    match dsl_expr_uses_unknown_param(expr, definitions) {
      Some(name) =>
        return Some(DslError::new(line, col, "unknown variable '" + name + "'"))
      None => ()
    }
  }
  None
}
