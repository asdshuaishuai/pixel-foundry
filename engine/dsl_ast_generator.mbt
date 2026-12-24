///|
/// Closed generator families understood by the .pxs runtime. The numeric kind
/// codes are internal; source names remain the stable authoring contract.
pub enum DslGeneratorKind {
  DslGeneratorLabs
  DslGeneratorBlackhole
  DslGeneratorCreature
  DslGeneratorVfxGallery
  DslGeneratorVfxInspector
  DslGeneratorShowcase
}

///|
pub fn DslGeneratorKind::code(self : DslGeneratorKind) -> Int32 {
  match self {
    DslGeneratorLabs => 0
    DslGeneratorBlackhole => 1
    DslGeneratorCreature => 3
    DslGeneratorVfxGallery => 4
    DslGeneratorVfxInspector => 5
    DslGeneratorShowcase => 6
  }
}

///|
/// One parsed generator field. `field_type` uses the same closed type codes as
/// scene parameters. Compilation resolves the expression into a per-op typed
/// record; arbitrary field names never reach runtime.
pub struct DslGeneratorField {
  name : String
  field_type : Int32
  expr : DslExpr
  line : Int32
  col : Int32
}

///|
pub struct DslGeneratorDef {
  kind : DslGeneratorKind
  op : String
  fields : Array[DslGeneratorField]
  line : Int32
  col : Int32
}

///|
pub fn DslGeneratorDef::field(
  self : DslGeneratorDef,
  name : String,
) -> DslGeneratorField? {
  for field in self.fields {
    if field.name == name {
      return Some(field)
    }
  }
  None
}
