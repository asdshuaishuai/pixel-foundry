///|
/// Diagnostics for the .pxs DSL: line/column are 1-based source positions.
pub struct DslError {
  line : Int32
  col : Int32
  message : String
}

///|
pub fn DslError::new(line : Int32, col : Int32, message : String) -> DslError {
  { line, col, message, }
}

///|
pub fn DslError::text(self : DslError) -> String {
  self.line.to_string() + ":" + self.col.to_string() + ": " + self.message
}

///|
/// Ordered compiler diagnostics. Parser/lexer remain fail-first; independent
/// declaration and import errors are aggregated during compilation.
pub struct DslDiagnostics {
  errors : Array[DslError]
}

///|
pub fn DslDiagnostics::new() -> DslDiagnostics {
  { errors: [], }
}

///|
pub fn DslDiagnostics::single(error : DslError) -> DslDiagnostics {
  let diagnostics = DslDiagnostics::new()
  diagnostics.errors.push(error)
  diagnostics
}

///|
pub fn DslDiagnostics::push(self : DslDiagnostics, error : DslError) -> Unit {
  self.errors.push(error)
}

///|
pub fn DslDiagnostics::is_empty(self : DslDiagnostics) -> Bool {
  self.errors.length() == 0
}

///|
pub fn DslDiagnostics::text(self : DslDiagnostics) -> String {
  let output = StringBuilder()
  for i in 0..<self.errors.length() {
    if i > 0 {
      output.write_string("\n")
    }
    output.write_string(self.errors[i].text())
  }
  output.to_string()
}

///|
/// Expression AST used by entity transforms, camera orbits, backdrop
/// coordinates and entity scale/shadow values. Evaluated deterministically from
/// `t` (seconds) and `tick` (60 Hz integer); no hidden state.
pub enum DslExpr {
  DslNum(Double)
  DslVar(String)
  DslBin(Int32, DslExpr, DslExpr)
  DslCall(String, FixedArray[DslExpr])
}

///|
pub const DSLEXPR_ADD : Int32 = 0

///|
pub const DSLEXPR_SUB : Int32 = 1

///|
pub const DSLEXPR_MUL : Int32 = 2

///|
pub const DSLEXPR_DIV : Int32 = 3

///|
pub fn dsl_num(v : Double) -> DslExpr {
  DslNum(v)
}

///|
pub fn dsl_zero() -> DslExpr {
  DslNum(0.0)
}

///|
pub fn dsl_one() -> DslExpr {
  DslNum(1.0)
}

///|
pub struct DslMaterial {
  mut specular : Double
  mut shine : Double
  mut rim : Double
  mut bands : Int32
}

///|
pub fn DslMaterial::new(
  specular : Double,
  shine : Double,
  rim : Double,
  bands : Int32,
) -> DslMaterial {
  { specular, shine, rim, bands, }
}

///|
pub fn DslMaterial::none() -> DslMaterial {
  DslMaterial::new(0.0, 16.0, 0.0, 0)
}

///|
pub struct DslNamedMaterial {
  name : String
  material : DslMaterial
}

///|
pub struct DslImportDef {
  name : String
  line : Int32
  col : Int32
}

///|
pub struct DslDocument {
  mut library_name : String
  imports : Array[DslImportDef]
  palettes : Array[DslPaletteDef]
  sprites : Array[DslSpriteDef]
  arts : Array[DslArtDef]
  materials : Array[DslNamedMaterial]
  models : Array[DslModelDef]
  rigs : Array[DslRigDef]
  clips : Array[DslClipDef]
  scenes : Array[DslSceneDef]
}

///|
pub fn DslDocument::new() -> DslDocument {
  {
    library_name: "",
    imports: [],
    palettes: [],
    sprites: [],
    arts: [],
    materials: [],
    models: [],
    rigs: [],
    clips: [],
    scenes: [],
  }
}
