///|
/// Closed typed Art stages. Source identifiers resolve to these operations at
/// parse time; no source strings or callbacks reach the renderer.
pub enum ArtField {
  ArtFieldSandRuins
}

///|
pub enum ArtMaterial {
  ArtMaterialSandRuins
}

///|
pub enum ArtPalette {
  ArtPaletteSandRuins
}

///|
pub enum ArtRamp {
  ArtRampSandRuins
}

///|
pub enum ArtAnimation {
  ArtAnimationTraveler
}

///|
pub enum ArtDither {
  ArtDitherLightBayer4
}

///|
pub enum ArtOutput {
  ArtOutputIndexed
}

///|
/// Immutable compositional description of one closed Art pipeline.
pub struct ArtPipeline {
  field : ArtField
  material : ArtMaterial
  palette : ArtPalette
  ramp : ArtRamp
  animation : ArtAnimation
  dither : ArtDither
  output : ArtOutput
}

///|
pub fn ArtPipeline::sand_ruins() -> ArtPipeline {
  {
    field: ArtFieldSandRuins,
    material: ArtMaterialSandRuins,
    palette: ArtPaletteSandRuins,
    ramp: ArtRampSandRuins,
    animation: ArtAnimationTraveler,
    dither: ArtDitherLightBayer4,
    output: ArtOutputIndexed,
  }
}

///|
fn ArtPipeline::supported(self : ArtPipeline) -> Bool {
  match (self.field, self.material, self.palette, self.ramp,
    self.animation, self.dither, self.output) {
    (ArtFieldSandRuins, ArtMaterialSandRuins, ArtPaletteSandRuins,
      ArtRampSandRuins, ArtAnimationTraveler, ArtDitherLightBayer4,
      ArtOutputIndexed) => true
  }
}

///|
/// Caller-owned mutable Art workspace. Entities keep their own overlay scratch;
/// the raw ABI oracle reuses its existing slots through the same type.
pub struct ArtScratch {
  mut overlay : ArtOverlay?
  mut indexed : IndexedSurface?
  mut surface : Surface?
}

///|
pub fn ArtScratch::new() -> ArtScratch {
  { overlay: None, indexed: None, surface: None, }
}

///|
/// Mutable per-instance Art state. Rendering is absolute-time and stateless with
/// respect to prior frames, so backward seeks replay exactly.
pub struct ArtInstance {
  mut seed : Int32
  mut variant : Int32
  mut profile : Int32
  mut time_ms : Double
  scratch : ArtScratch
  mut output : IndexedArtFrame?
}

///|
pub fn ArtInstance::new(
  seed : Int32,
  variant : Int32,
  profile : Int32,
) -> ArtInstance {
  {
    seed,
    variant,
    profile,
    time_ms: 0.0,
    scratch: ArtScratch::new(),
    output: None,
  }
}

///|
pub fn ArtInstance::render(
  self : ArtInstance,
  pipeline : ArtPipeline,
  time_ms : Double,
) -> IndexedArtFrame? {
  self.time_ms = time_ms
  art_render(pipeline, self, time_ms)
}

///|
let g_art_bayer4 : FixedArray[Double] = FixedArray::from_array([
  0.0 / 15.0, 8.0 / 15.0, 2.0 / 15.0, 10.0 / 15.0,
  12.0 / 15.0, 4.0 / 15.0, 14.0 / 15.0, 6.0 / 15.0,
  3.0 / 15.0, 11.0 / 15.0, 1.0 / 15.0, 9.0 / 15.0,
  15.0 / 15.0, 7.0 / 15.0, 13.0 / 15.0, 5.0 / 15.0,
])

///|
fn art_output_slot(scratch : ArtScratch) -> (IndexedSurface, Surface)? {
  let palette = indexed_art_palette(0, 0)
  let indexed = match scratch.indexed {
    Some(value) => value
    None => {
      let value = match IndexedSurface::try_new(
        INDEXED_ART_WIDTH,
        INDEXED_ART_HEIGHT,
        8,
        palette,
      ) {
        Some(surface) => surface
        None => return None
      }
      scratch.indexed = Some(value)
      value
    }
  }
  let surface = match scratch.surface {
    Some(value) => value
    None => {
      let value = match Surface::try_new(INDEXED_ART_WIDTH, INDEXED_ART_HEIGHT) {
        Some(value) => value
        None => return None
      }
      scratch.surface = Some(value)
      value
    }
  }
  Some((indexed, surface))
}

///|
fn art_render(
  pipeline : ArtPipeline,
  instance : ArtInstance,
  time_ms : Double,
) -> IndexedArtFrame? {
  if !pipeline.supported() || instance.profile < 0 || instance.profile > 2 {
    return None
  }
  let normalized_variant = instance.variant & 15
  let animated = (normalized_variant & ART_VARIANT_ANIMATED) != 0
  let tick = if animated { indexed_art_animation_tick(time_ms) } else { 0L }
  let variant_data = indexed_art_variant_data(
    instance.profile,
    normalized_variant & 7,
  )
  let palette = variant_data.palette
  let base = indexed_art_base(instance.seed)
  let overlay = if animated {
    Some(indexed_art_overlay(base, tick, instance.scratch))
  } else {
    None
  }
  let material_mask = match overlay {
    Some(value) => value.material_mask
    None => base.material_mask
  }
  let light = match overlay {
    Some(value) => value.light
    None => base.light
  }
  let depth = match overlay {
    Some(value) => value.depth
    None => base.depth
  }
  let (indexed, surface) = match art_output_slot(instance.scratch) {
    Some(value) => value
    None => return None
  }
  let dither = (normalized_variant & ART_VARIANT_DITHER) != 0
  let steps = if (normalized_variant & ART_VARIANT_RAMP_8) == 0 { 4.0 } else { 8.0 }
  let span = steps - 1.0
  let ordered_scale = 0.65 / span
  let ramp_values = variant_data.ramp_values
  let ramp_spans = variant_data.ramp_spans
  for y in 0..<INDEXED_ART_HEIGHT {
    for x in 0..<INDEXED_ART_WIDTH {
      let offset = y * INDEXED_ART_WIDTH + x
      let material = material_mask[offset].to_int()
      let bayer = g_art_bayer4[(y & 3) * 4 + (x & 3)]
      let mut sample = light[offset]
      if dither {
        let scaled = sample * span
        let lower = scaled.to_int().to_double()
        let fraction = scaled - lower
        let edge_distance = if fraction < 0.5 { fraction } else { 1.0 - fraction }
        if edge_distance < 0.24 {
          sample += (bayer - 0.5) * ordered_scale
        }
        if material == ART_MATERIAL_SKY || material == ART_MATERIAL_HAZE {
          sample += base.dither_halo[offset] * bayer * 0.18
        }
      }
      let clamped = indexed_art_clamp01(sample)
      let ramp = ramp_values[material]
      let position = clamped * ramp_spans[material]
      let lower = position.to_int()
      let fraction = position - lower.to_double()
      let ramp_index = if fraction < 0.5 { lower } else { lower + 1 }
      indexed.pixels[offset] = ramp[ramp_index].to_int().to_byte()
    }
  }
  for i in 0..<(INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT) {
    surface.pixels[i] = palette.color(indexed.pixels[i].to_int())
  }
  let frame : IndexedArtFrame = {
    indexed,
    indices: indexed.pixels,
    material_mask,
    light,
    depth,
    palette,
    rgba: surface.pixels,
    unique_colors: indexed_art_unique_colors(indexed, palette),
    tick,
    animated,
  }
  instance.output = Some(frame)
  Some(frame)
}
