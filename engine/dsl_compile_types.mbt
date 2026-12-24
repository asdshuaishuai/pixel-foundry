///|
priv struct DslColorPair {
  key : String
  color : Int32
}

///|
priv struct DslPaletteSnapshot {
  name : String
  colors : Array[DslColorPair]
  origin : String
  is_local : Bool
}

///|
priv struct DslNameEntry {
  name : String
  origin : String
  kind : String
}

///|
priv struct DslNamedSprite {
  name : String
  origin : String
  sprite : Sprite2D
  alloc_bytes : Int64
  alloc_peak_bytes : Int64
}

///|
priv struct DslCompiledModel {
  name : String
  origin : String
  stack : SliceStack
  material : StackMaterial
  alloc_bytes : Int64
  alloc_peak_bytes : Int64
}

///|
priv struct DslCompiledRig {
  name : String
  origin : String
  rig : Rig
  yaws : FixedArray[DslExpr]
  alloc_bytes : Int64
  alloc_peak_bytes : Int64
}

///|
priv enum DslClipFrames {
  DslClipSprites(FixedArray[Sprite2D])
  DslClipModels(FixedArray[SliceStack])
}

///|
priv struct DslCompiledClip {
  name : String
  origin : String
  frames : DslClipFrames
  durations : FixedArray[Double]
  loop_mode : Int32
  default_material : StackMaterial
  alloc_bytes : Int64
  alloc_peak_bytes : Int64
}

///|
priv struct DslCompiledTrack {
  entity_index : Int32
  events : FixedArray[DslEventDef]
}

///|
priv struct DslNamedArt {
  name : String
  origin : String
  pipeline : ArtPipeline
}

///|
priv struct DslCompiledArtEntity {
  entity : ArtEntity
  profile : DslExpr
  variant : DslExpr
  seed : DslExpr
  width : DslExpr
  height : DslExpr
}

///|
/// One compiled scene entity: either a sprite billboard clip (2D or 2.5D/3D),
/// a slice-stack model, or a typed Art entity, plus transform expressions.
priv struct DslCompiledEntity {
  name : String
  model_frames : FixedArray[SliceStack]?
  sprite_frames : FixedArray[Sprite2D]?
  art : DslCompiledArtEntity?
  durations : FixedArray[Double]
  loop_mode : Int32
  stage_index : Int32
  x : DslExpr
  y : DslExpr
  z : DslExpr
  yaw : DslExpr
  pitch : DslExpr
  roll : DslExpr
  sway_x : DslExpr
  sway_phase : DslExpr
  scale : DslExpr
  spacing : DslExpr
  shadow : DslExpr
  shadow_alpha : DslExpr
  sort_bias : DslExpr
  outlined : Bool
  flip_x : Bool
  outline_color : Int32
  mut physics_ball : Int32
  rig_yaws : FixedArray[DslExpr]?
}

///|
priv struct DslPhysicsBallSeed {
  x : Double
  y : Double
  z : Double
  vx : Double
  vy : Double
  vz : Double
  radius : Double
  restitution : Double
}

///|
priv struct DslCompiledPhysics {
  mut world : PhysicsWorld
  // [last_time, accumulator, started(0/1)] in a shared array so handle copies stay live
  state : FixedArray[Double]
  xmin : Double
  xmax : Double
  ymin : Double
  ymax : Double
  zmin : Double
  zmax : Double
  gravity : Double
  balls : FixedArray[DslPhysicsBallSeed]
}

///|
priv struct DslCompiledParticle {
  count : Int32
  seed : Int32
  life : Double
  size : Int32
  halo : Int32
  origin_x : DslExpr
  origin_y : DslExpr
  origin_z : DslExpr
  spawn_x : Double
  spawn_y : Double
  spawn_z : Double
  vel_x : Double
  vel_y : Double
  vel_z : Double
  spread_x : Double
  spread_y : Double
  spread_z : Double
  grav_x : Double
  grav_y : Double
  grav_z : Double
  color : Int32
  color2 : Int32
  alpha : DslExpr
  front : Bool
}

///|
priv struct DslCompiledEffect {
  vignette : DslExpr
  scanlines : DslExpr
  tint : Int32
  tint_alpha : DslExpr
}

///|
/// A fully compiled, immediately renderable .pxs scene. Owns its framebuffer,
/// scratch surface, optional Stage (2.5D/3D) and camera state.
#warnings("-unused_field")
priv struct DslScene {
  name : String
  name_bytes : FixedArray[Byte]
  width : Int32
  mut height : Int32
  space : Int32
  colors : Array[DslColorPair]
  camera : DslCameraDef
  backdrops : Array[DslBackdropOp]
  entities : Array[DslCompiledEntity]
  tracks : Array[DslCompiledTrack]
  physics : DslCompiledPhysics?
  effect : DslCompiledEffect?
  particles : Array[DslCompiledParticle]
  generator : DslCompiledGenerator?
  stage : Stage?
  camera_state : OrbitCamera
  mut surface : Surface
  scratch : Surface
  outline_color : Int32
  profile : Int32
  quantization : Int32
  quantization_explicit : Bool
  color_budget : Int32
  rgb_bits : FixedArray[Int32]
  params : DslParamState
  mut output_palette : IndexedPalette?
  art_supplies_palette : Bool
  mut art_palette : IndexedPalette?
  mut art_indexed : IndexedSurface?
  mut art_mask : FixedArray[Byte]?
  mut render_error : String
  mut indexed_output : IndexedOutput?
  alloc_bytes : Int64
  alloc_peak_bytes : Int64
}

///|
priv struct DslLibrary {
  name : String
  names : Array[DslNameEntry]
  colors : Array[DslPaletteSnapshot]
  sprites : Array[DslNamedSprite]
  arts : Array[DslNamedArt]
  materials : Array[DslNamedMaterial]
  models : Array[DslCompiledModel]
  rigs : Array[DslCompiledRig]
  clips : Array[DslCompiledClip]
}

///|
/// `sdk_dsl.mbt` constructs the empty library with a record literal. Keeping
/// allocation data on each compiled asset lets this accessor report the exact
/// deduplicated total without adding a record field that would break that
/// frozen SDK constructor.
fn DslLibrary::alloc_bytes(self : DslLibrary) -> Int64 {
  let mut total = 0L
  for sprite in self.sprites {
    total += sprite.alloc_bytes
  }
  for model in self.models {
    total += model.alloc_bytes
  }
  for rig in self.rigs {
    total += rig.alloc_bytes
  }
  for clip in self.clips {
    total += clip.alloc_bytes
  }
  total
}

///|
#warnings("-unused_value")
fn DslLibrary::alloc_peak_bytes(self : DslLibrary) -> Int64 {
  let mut peak = 0L
  for sprite in self.sprites {
    if sprite.alloc_peak_bytes > peak {
      peak = sprite.alloc_peak_bytes
    }
  }
  for model in self.models {
    if model.alloc_peak_bytes > peak {
      peak = model.alloc_peak_bytes
    }
  }
  for rig in self.rigs {
    if rig.alloc_peak_bytes > peak {
      peak = rig.alloc_peak_bytes
    }
  }
  for clip in self.clips {
    if clip.alloc_peak_bytes > peak {
      peak = clip.alloc_peak_bytes
    }
  }
  peak
}
