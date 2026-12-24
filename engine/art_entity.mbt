///|
/// Ordinary 2D entity transform plus a mutable Art instance. Fitted blits use
/// floor-based nearest-neighbour sampling, matching the historical preview
/// downsampler exactly.
pub struct ArtEntity {
  pipeline : ArtPipeline
  instance : ArtInstance
  mut x : Int32
  mut y : Int32
  mut width : Int32
  mut height : Int32
  mut flip_x : Bool
}

///|
pub fn ArtEntity::new(
  pipeline : ArtPipeline,
  seed : Int32,
  variant : Int32,
  profile : Int32,
  x : Int32,
  y : Int32,
  width : Int32,
  height : Int32,
  flip_x : Bool,
) -> ArtEntity {
  {
    pipeline,
    instance: ArtInstance::new(seed, variant, profile),
    x,
    y,
    width,
    height,
    flip_x,
  }
}

///|
pub fn ArtEntity::set_transform(
  self : ArtEntity,
  x : Int32,
  y : Int32,
  width : Int32,
  height : Int32,
  flip_x : Bool,
) -> Unit {
  self.x = x
  self.y = y
  self.width = width
  self.height = height
  self.flip_x = flip_x
}

///|
pub fn ArtEntity::render(
  self : ArtEntity,
  seed : Int32,
  variant : Int32,
  profile : Int32,
  time_ms : Double,
) -> IndexedArtFrame? {
  self.instance.seed = seed
  self.instance.variant = variant
  self.instance.profile = profile
  self.instance.render(self.pipeline, time_ms)
}

///|
pub fn ArtEntity::blit(
  self : ArtEntity,
  surface : Surface,
  frame : IndexedArtFrame,
) -> Unit {
  self.blit_to(surface, frame, None, None)
}

///|
/// Fitted blit with optional direct indexed output. The mask marks Art-owned
/// pixels so the final scene quantization can preserve duplicate palette slots.
pub fn ArtEntity::blit_to(
  self : ArtEntity,
  surface : Surface,
  frame : IndexedArtFrame,
  indexed : IndexedSurface?,
  mask : FixedArray[Byte]?,
) -> Unit {
  if self.width <= 0 || self.height <= 0 {
    return
  }
  let x0 = if self.x > surface.clip_x { self.x } else { surface.clip_x }
  let y0 = if self.y > surface.clip_y { self.y } else { surface.clip_y }
  let x1 = if self.x + self.width < surface.clip_x + surface.clip_w {
    self.x + self.width
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if self.y + self.height < surface.clip_y + surface.clip_h {
    self.y + self.height
  } else {
    surface.clip_y + surface.clip_h
  }
  for y in y0..<y1 {
    let source_y = (y - self.y) * INDEXED_ART_HEIGHT / self.height
    let source_row = source_y * INDEXED_ART_WIDTH
    let destination_row = y * surface.width
    for x in x0..<x1 {
      let mut source_x = (x - self.x) * INDEXED_ART_WIDTH / self.width
      if self.flip_x {
        source_x = INDEXED_ART_WIDTH - 1 - source_x
      }
      let destination_offset = destination_row + x
      surface.pixels[destination_offset] = frame.rgba[source_row + source_x]
      match (indexed, mask) {
        (Some(output), Some(flags)) => {
          output.set_index(x, y, frame.indices[source_row + source_x].to_int())
          flags[destination_offset] = (1).to_byte()
        }
        _ => ()
      }
    }
  }
}
