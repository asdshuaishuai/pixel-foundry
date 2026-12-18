///|
/// Diagnostics for the .pxs DSL: line/column are 1-based source positions.
pub struct DslError {
  line : Int32
  col : Int32
  message : String
}

///|
pub fn DslError::new(line : Int32, col : Int32, message : String) -> DslError {
  { line, col, message }
}

///|
pub fn DslError::text(self : DslError) -> String {
  self.line.to_string() + ":" + self.col.to_string() + ": " + self.message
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
pub struct DslColorDef {
  name : String
  color : Int32
}

///|
pub struct DslPaletteDef {
  name : String
  colors : Array[DslColorDef]
}

///|
pub struct DslSpriteDef {
  name : String
  palette : String
  rows : Array[String]
  line : Int32
  col : Int32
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
  { specular, shine, rim, bands }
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
pub const MODEL_SLICES : Int32 = 0

///|
pub const MODEL_CARVE : Int32 = 1

///|
pub const MODEL_SPHERE : Int32 = 2

///|
pub const MODEL_TORUS : Int32 = 3

///|
pub const MODEL_CYLINDER : Int32 = 4

///|
pub const MODEL_BOX : Int32 = 5

///|
pub const MODEL_CONE : Int32 = 6

///|
pub const STYLE_SMOOTH : Int32 = 0

///|
pub const STYLE_METAL : Int32 = 1

///|
pub const STYLE_DIELECTRIC : Int32 = 2

///|
pub const STYLE_GIANT : Int32 = 3

///|
pub const STYLE_EARTH : Int32 = 4

///|
pub const STYLE_ROCK : Int32 = 5

///|
pub struct DslModelDef {
  name : String
  mut kind : Int32
  slices : Array[String]
  mut carve_top : String
  mut carve_side : String
  mut carve_front : String
  mut carve_back : String
  mut shape_size : Int32
  mut shape_count : Int32
  mut shape_w : Int32
  mut shape_h : Int32
  mut shape_major : Double
  mut shape_minor : Double
  mut shape_colors : Array[String]
  mut shape_style : Int32
  mut normals : Bool
  mut emissive_mode : Int32
  mut emissive_color : String
  mut emissive_strength : Int32
  mut material_ref : String
  material : DslMaterial
  line : Int32
  col : Int32
}

///|
pub fn DslModelDef::blank(
  name : String,
  line : Int32,
  col : Int32,
) -> DslModelDef {
  {
    name,
    kind: MODEL_SLICES,
    slices: [],
    carve_top: "",
    carve_side: "",
    carve_front: "",
    carve_back: "",
    shape_size: 11,
    shape_count: 11,
    shape_w: 11,
    shape_h: 11,
    shape_major: 5.6,
    shape_minor: 2.15,
    shape_colors: [],
    shape_style: STYLE_SMOOTH,
    normals: false,
    emissive_mode: 0,
    emissive_color: "",
    emissive_strength: 0,
    material_ref: "",
    material: DslMaterial::none(),
    line,
    col,
  }
}

///|
pub struct DslRigPartDef {
  mut name : String
  mut model : String
  mut parent : String
  mut offset_x : Double
  mut offset_y : Double
  mut offset_z : Double
  mut pivot_x : Double
  mut pivot_y : Double
  mut yaw : DslExpr
  line : Int32
  col : Int32
}

///|
pub fn DslRigPartDef::blank(line : Int32, col : Int32) -> DslRigPartDef {
  {
    name: "",
    model: "",
    parent: "",
    offset_x: 0.0,
    offset_y: 0.0,
    offset_z: 0.0,
    pivot_x: 0.0,
    pivot_y: 0.0,
    yaw: dsl_zero(),
    line,
    col,
  }
}

///|
pub struct DslRigDef {
  name : String
  parts : Array[DslRigPartDef]
  line : Int32
  col : Int32
}

///|
pub struct DslClipDef {
  name : String
  frames : Array[String]
  durations : Array[Double]
  mut loop_mode : Int32
  line : Int32
  col : Int32
}

///|
pub fn DslClipDef::blank(
  name : String,
  line : Int32,
  col : Int32,
) -> DslClipDef {
  { name, frames: [], durations: [], loop_mode: LOOP_LOOP, line, col }
}

///|
pub struct DslEventDef {
  frame : Int32
  name : String
  value : Int32
}

///|
pub struct DslTrackDef {
  target : String
  events : Array[DslEventDef]
  line : Int32
  col : Int32
}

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
pub fn DslBackdropOp::blank(kind : Int32, line : Int32, col : Int32) -> DslBackdropOp {
  {
    kind,
    parallax: 1.0,
    color: "",
    color2: "",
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
    count: 0,
    seed: 0,
    speed: dsl_zero(),
    style: 0,
    scale: 1,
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
  { x: -0.4, y: -0.3, z: 0.85, ambient: 0.35 }
}

///|
pub struct DslEntityDef {
  name : String
  mut model : String
  mut sprite : String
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
  camera : DslCameraDef
  light : DslLightDef
  backdrops : Array[DslBackdropOp]
  entities : Array[DslEntityDef]
  tracks : Array[DslTrackDef]
  mut physics : DslPhysicsDef?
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
    camera: DslCameraDef::default(),
    light: DslLightDef::default(),
    backdrops: [],
    entities: [],
    tracks: [],
    physics: None,
    line,
    col,
  }
}

///|
pub struct DslDocument {
  palettes : Array[DslPaletteDef]
  sprites : Array[DslSpriteDef]
  materials : Array[DslNamedMaterial]
  models : Array[DslModelDef]
  rigs : Array[DslRigDef]
  clips : Array[DslClipDef]
  scenes : Array[DslSceneDef]
}

///|
pub fn DslDocument::new() -> DslDocument {
  { palettes: [], sprites: [], materials: [], models: [], rigs: [], clips: [], scenes: [] }
}
