///|
pub struct DslArtDef {
  name : String
  field : ArtField
  material : ArtMaterial
  palette : ArtPalette
  ramp : ArtRamp
  animation : ArtAnimation
  dither : ArtDither
  output : ArtOutput
  line : Int32
  col : Int32
}

///|
pub fn DslArtDef::pipeline(self : DslArtDef) -> ArtPipeline {
  {
    field: self.field,
    material: self.material,
    palette: self.palette,
    ramp: self.ramp,
    animation: self.animation,
    dither: self.dither,
    output: self.output,
  }
}

///|
pub fn art_field_from_name(name : String) -> ArtField? {
  if name == "sand_ruins" {
    Some(ArtFieldSandRuins)
  } else {
    None
  }
}

///|
pub fn art_material_from_name(name : String) -> ArtMaterial? {
  if name == "sand_ruins" {
    Some(ArtMaterialSandRuins)
  } else {
    None
  }
}

///|
pub fn art_palette_from_name(name : String) -> ArtPalette? {
  if name == "sand_ruins" {
    Some(ArtPaletteSandRuins)
  } else {
    None
  }
}

///|
pub fn art_ramp_from_name(name : String) -> ArtRamp? {
  if name == "sand_ruins" {
    Some(ArtRampSandRuins)
  } else {
    None
  }
}

///|
pub fn art_animation_from_name(name : String) -> ArtAnimation? {
  if name == "traveler" {
    Some(ArtAnimationTraveler)
  } else {
    None
  }
}

///|
pub fn art_dither_from_name(name : String) -> ArtDither? {
  if name == "light_bayer4" {
    Some(ArtDitherLightBayer4)
  } else {
    None
  }
}

///|
pub fn art_output_from_name(name : String) -> ArtOutput? {
  if name == "indexed" {
    Some(ArtOutputIndexed)
  } else {
    None
  }
}
