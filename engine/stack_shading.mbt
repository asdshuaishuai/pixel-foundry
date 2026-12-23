///|
/// Pixel material controls layered on top of normal-map lighting: a Blinn
/// specular lobe (facing a top-down view), a rim-light term on side-facing
/// voxels, and optional toon banding of the diffuse term (bands <= 1 = smooth).
pub struct StackMaterial {
  specular : Double
  shininess : Double
  rim : Double
  bands : Int32
}

///|
pub fn StackMaterial::new(
  specular : Double,
  shininess : Double,
  rim : Double,
  bands : Int32,
) -> StackMaterial {
  { specular, shininess, rim, bands, }
}

///|
pub fn StackMaterial::none() -> StackMaterial {
  StackMaterial::new(0.0, 16.0, 0.0, 0)
}

///|
/// Shading parameters for one stack draw. Keeping them in a single value
/// avoids a growing positional argument list and makes PBR an opt-in path.
priv struct StackShading {
  light_on : Bool
  lx : Double
  ly : Double
  lz : Double
  ambient : Double
  spec : Double
  shininess : Double
  rim : Double
  bands : Int32
  pbr : StackPbrMaterial?
}

///|
fn StackShading::none() -> StackShading {
  {
    light_on: false,
    lx: 0.0,
    ly: 0.0,
    lz: 1.0,
    ambient: 1.0,
    spec: 0.0,
    shininess: 16.0,
    rim: 0.0,
    bands: 0,
    pbr: None,
  }
}

///|
fn StackShading::from_light(light : StackLight) -> StackShading {
  {
    ..StackShading::none(),
    light_on: true,
    lx: light.x,
    ly: light.y,
    lz: light.z,
    ambient: light.ambient,
  }
}

///|
fn StackShading::from_material(
  light : StackLight,
  mat : StackMaterial,
) -> StackShading {
  {
    ..StackShading::from_light(light),
    spec: mat.specular,
    shininess: mat.shininess,
    rim: mat.rim,
    bands: mat.bands,
  }
}

///|
fn StackShading::pbr(
  light : StackLight,
  mat : StackPbrMaterial,
) -> StackShading {
  { ..StackShading::from_light(light), pbr: Some(mat), }
}
