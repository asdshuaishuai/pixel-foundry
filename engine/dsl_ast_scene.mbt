///|
pub const DSL_PROFILE_LEGACY : Int32 = 0

///|
pub const DSL_PROFILE_INDEXED : Int32 = 1

///|
pub const DSL_PROFILE_INDEXED_DITHER : Int32 = 2

///|
pub const DSL_PROFILE_RGB565 : Int32 = 3

///|
pub const DSL_QUANT_NONE : Int32 = 0

///|
pub const DSL_QUANT_PALETTE : Int32 = 1

///|
pub const DSL_QUANT_PALETTE_BAYER4 : Int32 = 2

///|
pub const DSL_QUANT_RGB565 : Int32 = 3

///|
pub const BD_GRADIENT : Int32 = 0

///|
pub const BD_STARS : Int32 = 1

///|
pub const BD_GLOW : Int32 = 2

///|
pub const BD_ELLIPSE : Int32 = 3

///|
pub const BD_RECT : Int32 = 4

///|
pub const BD_LINE : Int32 = 5

///|
pub const BD_POLYGON : Int32 = 6

///|
pub const BD_TEXT : Int32 = 7

///|
pub const BD_PATTERN : Int32 = 8

///|
pub const BD_EVENT_TEXT : Int32 = 9

///|
pub const BD_CLOUDS : Int32 = 10

///|
pub const BD_WATER : Int32 = 11

///|
pub const BD_RAIN : Int32 = 12

///|
pub const BD_SNOW : Int32 = 13

///|
pub const PATTERN_CHECKER : Int32 = 0

///|
pub const PATTERN_STRIPES : Int32 = 1

///|
pub const PATTERN_BRICK : Int32 = 2

///|
pub struct DslBackdropOp {
  kind : Int32
  mut parallax : Double
  mut color : String
  mut color2 : String
  mut ramp : String
  mut x : DslExpr
  mut y : DslExpr
  mut w : DslExpr
  mut h : DslExpr
  mut x2 : DslExpr
  mut y2 : DslExpr
  mut rx : DslExpr
  mut ry : DslExpr
  mut alpha : DslExpr
  mut text : String
  points : Array[DslExpr]
  colors : Array[String]
  mut count : Int32
  mut seed : Int32
  mut speed : DslExpr
  mut style : Int32
  mut scale : Int32
  mut thick : Double
  mut amp : DslExpr
  mut step : DslExpr
  line : Int32
  col : Int32
}

///|
pub fn DslBackdropOp::blank(
  kind : Int32,
  line : Int32,
  col : Int32,
) -> DslBackdropOp {
  {
    kind,
    parallax: 1.0,
    color: "",
    color2: "",
    ramp: "",
    x: dsl_zero(),
    y: dsl_zero(),
    w: dsl_zero(),
    h: dsl_zero(),
    x2: dsl_zero(),
    y2: dsl_zero(),
    rx: dsl_zero(),
    ry: dsl_zero(),
    alpha: DslNum(255.0),
    text: "",
    points: [],
    colors: [],
    count: -1,
    seed: 0,
    speed: dsl_zero(),
    style: 0,
    scale: if kind == BD_PATTERN {
      8
    } else {
      1
    },
    thick: 1.0,
    amp: dsl_zero(),
    step: dsl_zero(),
    line,
    col,
  }
}

///|
pub struct DslCameraDef {
  mut mode : String
  mut origin_x : DslExpr
  mut origin_y : DslExpr
  mut yaw : DslExpr
  mut elevation : DslExpr
  mut zoom : DslExpr
  mut target_x : DslExpr
  mut target_y : DslExpr
}

///|
pub fn DslCameraDef::default() -> DslCameraDef {
  {
    mode: "orbit",
    origin_x: DslNum(160.0),
    origin_y: DslNum(100.0),
    yaw: dsl_zero(),
    elevation: DslNum(0.72),
    zoom: dsl_one(),
    target_x: dsl_zero(),
    target_y: dsl_zero(),
  }
}

///|
pub struct DslLightDef {
  mut x : Double
  mut y : Double
  mut z : Double
  mut ambient : Double
}

///|
pub fn DslLightDef::default() -> DslLightDef {
  { x: -0.4, y: -0.3, z: 0.85, ambient: 0.35, }
}

///|
pub struct DslEntityDef {
  name : String
  mut model : String
  mut sprite : String
  mut art : String
  mut art_profile : DslExpr
  mut art_variant : DslExpr
  mut art_seed : DslExpr
  mut art_w : DslExpr
  mut art_h : DslExpr
  mut art_options : Bool
  mut clip : String
  mut rig : String
  mut x : DslExpr
  mut y : DslExpr
  mut z : DslExpr
  mut yaw : DslExpr
  mut pitch : DslExpr
  mut roll : DslExpr
  mut sway_x : DslExpr
  mut sway_phase : DslExpr
  mut scale : DslExpr
  mut spacing : DslExpr
  mut shadow : DslExpr
  mut shadow_alpha : DslExpr
  mut sort_bias : DslExpr
  mut lit : Bool
  mut outlined : Bool
  mut outline_key : String
  mut flip_x : Bool
  mut material_ref : String
  material : DslMaterial
  mut material_custom : Bool
  line : Int32
  col : Int32
}

///|
pub fn DslEntityDef::blank(
  name : String,
  line : Int32,
  col : Int32,
) -> DslEntityDef {
  {
    name,
    model: "",
    sprite: "",
    art: "",
    art_profile: DslNum(16.0),
    art_variant: DslNum(0.0),
    art_seed: DslNum(1337.0),
    art_w: DslNum(INDEXED_ART_WIDTH.to_double()),
    art_h: DslNum(INDEXED_ART_HEIGHT.to_double()),
    art_options: false,
    clip: "",
    rig: "",
    x: dsl_zero(),
    y: dsl_zero(),
    z: dsl_zero(),
    yaw: dsl_zero(),
    pitch: dsl_zero(),
    roll: dsl_zero(),
    sway_x: dsl_zero(),
    sway_phase: dsl_zero(),
    scale: dsl_one(),
    spacing: dsl_one(),
    shadow: dsl_zero(),
    shadow_alpha: DslNum(80.0),
    sort_bias: dsl_zero(),
    lit: true,
    outlined: true,
    outline_key: "",
    flip_x: false,
    material_ref: "",
    material: DslMaterial::none(),
    material_custom: false,
    line,
    col,
  }
}

///|
pub struct DslPhysBallDef {
  mut entity : String
  mut radius : Double
  mut restitution : Double
  mut vx : Double
  mut vy : Double
  mut vz : Double
  line : Int32
  col : Int32
}

///|
pub fn DslPhysBallDef::blank(line : Int32, col : Int32) -> DslPhysBallDef {
  {
    entity: "",
    radius: 7.0,
    restitution: 0.8,
    vx: 0.0,
    vy: 0.0,
    vz: 0.0,
    line,
    col,
  }
}

///|
pub struct DslEffectDef {
  mut vignette : DslExpr
  mut scanlines : DslExpr
  mut tint : String
  mut tint_alpha : DslExpr
  line : Int32
  col : Int32
}

///|
pub fn DslEffectDef::default(line : Int32, col : Int32) -> DslEffectDef {
  {
    vignette: dsl_zero(),
    scanlines: dsl_zero(),
    tint: "",
    tint_alpha: dsl_zero(),
    line,
    col,
  }
}

///|
pub struct DslPhysicsDef {
  mut gravity : Double
  mut xmin : Double
  mut xmax : Double
  mut ymin : Double
  mut ymax : Double
  mut zmin : Double
  mut zmax : Double
  balls : Array[DslPhysBallDef]
  line : Int32
  col : Int32
}

///|
pub fn DslPhysicsDef::default(line : Int32, col : Int32) -> DslPhysicsDef {
  {
    gravity: 120.0,
    xmin: -60.0,
    xmax: 60.0,
    ymin: -40.0,
    ymax: 40.0,
    zmin: 0.0,
    zmax: 90.0,
    balls: [],
    line,
    col,
  }
}

///|
pub const SPACE_2D : Int32 = 0

///|
pub const SPACE_25D : Int32 = 1

///|
pub const SPACE_3D : Int32 = 2

///|
pub struct DslSceneDef {
  name : String
  mut width : Int32
  mut height : Int32
  mut space : Int32
  mut palette : String
  mut profile : Int32
  mut color_budget : Int32
  mut quantization : Int32
  mut quantization_explicit : Bool
  rgb_bits : Array[Int32]
  params : Array[DslParamDef]
  mut params_declared : Bool
  mut generator : DslGeneratorDef?
  camera : DslCameraDef
  light : DslLightDef
  backdrops : Array[DslBackdropOp]
  entities : Array[DslEntityDef]
  tracks : Array[DslTrackDef]
  mut physics : DslPhysicsDef?
  mut effect : DslEffectDef?
  particles : Array[DslParticleDef]
  line : Int32
  col : Int32
}

///|
pub fn DslSceneDef::blank(
  name : String,
  line : Int32,
  col : Int32,
) -> DslSceneDef {
  {
    name,
    width: 320,
    height: 180,
    space: SPACE_3D,
    palette: "",
    profile: DSL_PROFILE_LEGACY,
    color_budget: 256,
    quantization: DSL_QUANT_NONE,
    quantization_explicit: false,
    rgb_bits: [],
    params: [],
    params_declared: false,
    generator: None,
    camera: DslCameraDef::default(),
    light: DslLightDef::default(),
    backdrops: [],
    entities: [],
    tracks: [],
    physics: None,
    effect: None,
    particles: [],
    line,
    col,
  }
}
