///|
priv struct DslCompiledEnumExpr {
  expr : DslExpr
  names : FixedArray[String]
}

///|
priv struct DslCompiledGeneratorLabs {
  kind : LabKind
  seed : DslExpr
  speed : DslExpr
  mut context : LabRenderContext?
  mut last_time : Double
  mut initialized : Bool
}

///|
priv struct DslCompiledGeneratorBlackhole {
  mass : DslExpr
  spin : DslExpr
  seed : DslExpr
}

///|
priv struct DslCompiledGeneratorCreature {
  view : Int32
  creature : DslCompiledEnumExpr
  clip : DslCompiledEnumExpr
  action : DslCompiledEnumExpr
  effect : DslCompiledEnumExpr
  yaw : DslExpr
  style : DslExpr
  tones : DslExpr
  status : DslExpr
  status_intensity : DslExpr
  seed : DslExpr
}

///|
priv struct DslCompiledGeneratorVfxGallery {
  category : DslCompiledEnumExpr
  page : DslExpr
  selected : DslExpr
  seed : DslExpr
  clarity : DslExpr
}

///|
priv struct DslCompiledGeneratorVfxInspector {
  effect : DslExpr
  seed : DslExpr
}

///|
priv struct DslCompiledGeneratorShowcase {
  kind : ShowcaseKind
  speed : DslExpr
  phase : DslExpr
  mut context : ShowcaseRenderContext?
}

///|
/// Closed runtime dispatch. No source field strings or function pointers survive
/// compilation; each family has exactly the values its renderer accepts.
priv enum DslCompiledGenerator {
  DslCompiledGeneratorLabs(DslCompiledGeneratorLabs)
  DslCompiledGeneratorBlackhole(DslCompiledGeneratorBlackhole)
  DslCompiledGeneratorCreature(DslCompiledGeneratorCreature)
  DslCompiledGeneratorVfxGallery(DslCompiledGeneratorVfxGallery)
  DslCompiledGeneratorVfxInspector(DslCompiledGeneratorVfxInspector)
  DslCompiledGeneratorShowcase(DslCompiledGeneratorShowcase)
}
