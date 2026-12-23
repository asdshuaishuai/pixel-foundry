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
pub struct DslParticleDef {
  name : String
  mut count : Int32
  mut seed : Int32
  mut life : Double
  mut size : Int32
  mut halo : Int32
  mut origin_x : DslExpr
  mut origin_y : DslExpr
  mut origin_z : DslExpr
  mut spawn_x : Double
  mut spawn_y : Double
  mut spawn_z : Double
  mut vel_x : Double
  mut vel_y : Double
  mut vel_z : Double
  mut spread_x : Double
  mut spread_y : Double
  mut spread_z : Double
  mut grav_x : Double
  mut grav_y : Double
  mut grav_z : Double
  mut color : String
  mut color2 : String
  mut alpha : DslExpr
  mut front : Bool
  line : Int32
  col : Int32
}

///|
pub fn DslParticleDef::blank(
  name : String,
  line : Int32,
  col : Int32,
) -> DslParticleDef {
  {
    name,
    count: 24,
    seed: 0,
    life: 1.2,
    size: 1,
    halo: 0,
    origin_x: dsl_zero(),
    origin_y: dsl_zero(),
    origin_z: dsl_zero(),
    spawn_x: 0.0,
    spawn_y: 0.0,
    spawn_z: 0.0,
    vel_x: 0.0,
    vel_y: 0.0,
    vel_z: 0.0,
    spread_x: 0.0,
    spread_y: 0.0,
    spread_z: 0.0,
    grav_x: 0.0,
    grav_y: 0.0,
    grav_z: 0.0,
    color: "white",
    color2: "",
    alpha: DslNum(255.0),
    front: true,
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
  { name, frames: [], durations: [], loop_mode: LOOP_LOOP, line, col, }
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
