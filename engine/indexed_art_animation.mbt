///|
/// Deterministic 12 fps indexed art. The seed-level base is immutable; animated
/// frames copy its fields and apply clipped, palette-independent overlays.
pub const INDEXED_ART_ANIMATION_FPS : Int32 = 12

///|
/// All animation components share this 288-tick cycle.
pub const INDEXED_ART_ANIMATION_PERIOD : Int64 = 288L

///|
pub struct IndexedArtFrame {
  indexed : IndexedSurface
  indices : FixedArray[Byte]
  material_mask : FixedArray[Byte]
  light : FixedArray[Double]
  depth : FixedArray[Double]
  palette : IndexedPalette
  rgba : FixedArray[Int32]
  unique_colors : Int32
  tick : Int64
  animated : Bool
}

priv struct IndexedArtCache {
  mut profile : Int32
  mut variant : Int32
  mut seed : Int32
  mut tick : Int64
  mut generation : Int32
  mut frame : IndexedArtFrame?
}

///|
const INDEXED_ART_FRAME_POOL_CAP : Int32 = 8

priv struct IndexedArtFramePool {
  mut cursor : Int32
  indexed : Array[IndexedSurface]
  surfaces : Array[Surface]
}

///|
let g_indexed_art_frame_pool : IndexedArtFramePool = {
  cursor: 0,
  indexed: [],
  surfaces: [],
}

///|
let g_indexed_art_cache : IndexedArtCache = {
  profile: -1,
  variant: -1,
  seed: 0,
  tick: -1L,
  generation: 0,
  frame: None,
}

///|
/// Cold-render counter; cache hits do not increment it.
pub fn indexed_art_cache_generation() -> Int32 {
  g_indexed_art_cache.generation
}

///|
/// Floor time to the animation clock. Invalid/non-finite input clamps to zero.
pub fn indexed_art_animation_tick(time_ms : Double) -> Int64 {
  if time_ms <= 0.0 || !time_ms.is_finite() {
    0L
  } else {
    @math.floor(time_ms * 12.0 / 1000.0).to_int64()
  }
}

///|
let g_art_bayer4 : FixedArray[Double] = FixedArray::from_array([
  0.0 / 15.0,
  8.0 / 15.0,
  2.0 / 15.0,
  10.0 / 15.0,
  12.0 / 15.0,
  4.0 / 15.0,
  14.0 / 15.0,
  6.0 / 15.0,
  3.0 / 15.0,
  11.0 / 15.0,
  1.0 / 15.0,
  9.0 / 15.0,
  15.0 / 15.0,
  7.0 / 15.0,
  13.0 / 15.0,
  5.0 / 15.0,
])

priv struct IndexedArtOverlay {
  material_mask : FixedArray[Byte]
  light : FixedArray[Double]
  depth : FixedArray[Double]
}

///|
/// Eight independent overlay slots mirror the existing eight output slots.
let g_indexed_art_overlay_pool : Array[IndexedArtOverlay] = []

let g_indexed_art_overlay_cursor : FixedArray[Int32] = FixedArray::make(1, 0)

fn indexed_art_output_slot(
  palette : IndexedPalette,
) -> (IndexedSurface, Surface)? {
  let slot = g_indexed_art_frame_pool.cursor % INDEXED_ART_FRAME_POOL_CAP
  g_indexed_art_frame_pool.cursor += 1
  let indexed = if slot < g_indexed_art_frame_pool.indexed.length() {
    g_indexed_art_frame_pool.indexed[slot]
  } else {
    let value = match IndexedSurface::try_new(
      INDEXED_ART_WIDTH,
      INDEXED_ART_HEIGHT,
      8,
      palette,
    ) {
      Some(surface) => surface
      None => return None
    }
    g_indexed_art_frame_pool.indexed.push(value)
    value
  }
  let surface = if slot < g_indexed_art_frame_pool.surfaces.length() {
    g_indexed_art_frame_pool.surfaces[slot]
  } else {
    let value = match Surface::try_new(INDEXED_ART_WIDTH, INDEXED_ART_HEIGHT) {
      Some(surface) => surface
      None => return None
    }
    g_indexed_art_frame_pool.surfaces.push(value)
    value
  }
  Some((indexed, surface))
}

///|
/// Clipped, opaque palette-index/material write used by every animated layer.
fn indexed_art_put(
  overlay : IndexedArtOverlay,
  x : Int32,
  y : Int32,
  material : Int32,
  light : Double,
) -> Unit {
  if x < 0 || y < 0 || x >= INDEXED_ART_WIDTH || y >= INDEXED_ART_HEIGHT {
    return
  }
  let offset = y * INDEXED_ART_WIDTH + x
  overlay.material_mask[offset] = material.to_byte()
  overlay.depth[offset] = 0.82
  overlay.light[offset] = light
}

fn indexed_art_restore_traveler(
  fields : IndexedArtFields,
  overlay : IndexedArtOverlay,
) -> Unit {
  for y in 146..<166 {
    for x in 138..<162 {
      let offset = y * INDEXED_ART_WIDTH + x
      let (material, depth) = indexed_art_environment_at(fields, x, y)
      overlay.material_mask[offset] = material.to_byte()
      overlay.depth[offset] = depth
      overlay.light[offset] = indexed_art_light_at(
        fields, x, y, material, depth,
      )
    }
  }
}

///|
/// Eight stateless scarf segments rise to the left with a travelling wave.
fn indexed_art_draw_scarf(
  overlay : IndexedArtOverlay,
  tick : Int64,
  bob : Int32,
) -> Unit {
  for segment in 0..<8 {
    let wave = @math.sin(
      (tick % 8L).to_double() * 0.78 - segment.to_double() * 0.72,
    )
    let x = 149 - segment - (@math.cos(wave * 2.0) * 1.5).to_int()
    let y = 154 + bob - segment / 3 - (@math.sin(wave) * 1.5).to_int()
    let light = if segment < 3 { 0.72 } else { 0.62 }
    indexed_art_put(overlay, x, y, ART_MATERIAL_ACCENT, light)
    if segment < 5 {
      indexed_art_put(overlay, x, y + 1, ART_MATERIAL_ACCENT, light - 0.08)
    }
  }
}

///|
/// Eight-frame in-place walk: alternating legs/arms, body and head bob.
fn indexed_art_draw_traveler(
  overlay : IndexedArtOverlay,
  tick : Int64,
  bob : Int32,
) -> Unit {
  let phase = (tick % 8L).to_double()
  let swing = (@math.sin(phase * 0.7853981634) * 2.0).to_int()
  for side in 0..<2 {
    let x = 150 + side * 3 + (if side == 0 { swing } else { -swing })
    let knee = 160 + bob + (if side == 0 { 0 } else { 1 })
    indexed_art_put(overlay, x, knee, ART_MATERIAL_INK, 0.42)
    indexed_art_put(
      overlay,
      x - (if side == 0 { 1 } else { 0 }),
      knee + 1,
      ART_MATERIAL_INK,
      0.38,
    )
  }
  for y in 155..<160 {
    let half = (y - 154) / 2
    for x in (151 - half)..<(152 + half) {
      indexed_art_put(overlay, x, y + bob, ART_MATERIAL_TRAVELER, 0.35)
    }
  }
  indexed_art_put(overlay, 148 - swing, 156 + bob, ART_MATERIAL_TRAVELER, 0.31)
  indexed_art_put(overlay, 154 + swing, 157 + bob, ART_MATERIAL_TRAVELER, 0.39)
  for y in 150..<153 {
    for x in 150..<154 {
      let material = if y == 150 {
        ART_MATERIAL_SUN
      } else {
        ART_MATERIAL_TRAVELER
      }
      indexed_art_put(overlay, x, y + bob, material, 0.72)
    }
  }
  indexed_art_draw_scarf(overlay, tick, bob)
}

///|
/// Sixteen cycling sand particles behind the feet, seeded per emission.
fn indexed_art_draw_dust(overlay : IndexedArtOverlay, tick : Int64) -> Unit {
  for particle in 0..<16 {
    let age = ((tick % 16L) + particle.to_int64()) % 16L
    let emission = (tick % INDEXED_ART_ANIMATION_PERIOD) / 16L
    let hash = indexed_art_hash(
      particle,
      age.to_int(),
      (emission & 0x7FFFFFFF).to_int(),
    )
    let x = 143 - age.to_int() * 2 - (hash & 3)
    let y = 164 + ((hash >> 3) & 3) - age.to_int() / 5
    let material = if (hash & 4) == 0 {
      ART_MATERIAL_SAND
    } else {
      ART_MATERIAL_RUIN
    }
    indexed_art_put(
      overlay,
      x,
      y,
      material,
      0.44 + (hash & 7).to_double() * 0.025,
    )
  }
}

///|
/// Three sky-crossing birds, each with a four-frame wing beat.
fn indexed_art_draw_birds(overlay : IndexedArtOverlay, tick : Int64) -> Unit {
  for bird in 0..<3 {
    let x = ((tick * 2L + bird.to_int64() * 83L + 240L) % 288L).to_int() - 16
    let y = 28 +
      bird * 13 +
      (@math.sin((tick % 32L).to_double() * 0.196 + bird.to_double()) * 2.0).to_int()
    let flap = (@math.sin(
      ((tick + bird.to_int64()) % 4L).to_double() * 1.5707963268,
    ) *
    2.0).to_int()
    indexed_art_put(overlay, x, y, ART_MATERIAL_INK, 0.30)
    indexed_art_put(overlay, x + 1, y, ART_MATERIAL_INK, 0.30)
    for wing in 1..<4 {
      indexed_art_put(
        overlay,
        x - wing,
        y - (if flap > 0 { wing } else { 0 }),
        ART_MATERIAL_INK,
        0.34,
      )
      indexed_art_put(
        overlay,
        x + wing,
        y - (if flap < 0 { wing } else { 0 }),
        ART_MATERIAL_INK,
        0.34,
      )
    }
  }
}

///|
/// Haze threshold drifts; the sun halo breathes on the shared animation cycle.
fn indexed_art_animate_atmosphere(
  fields : IndexedArtFields,
  overlay : IndexedArtOverlay,
  tick : Int64,
) -> Unit {
  let phase = (tick % INDEXED_ART_ANIMATION_PERIOD).to_double() * 0.02181661565
  let drift = (@math.sin(phase) * 4.0).to_int()
  let threshold = 0.43 + @math.sin(phase + 1.3) * 0.035
  for y in 70..<141 {
    for x in 0..<INDEXED_ART_WIDTH {
      let offset = y * INDEXED_ART_WIDTH + x
      let far = fields.dune_far[x + 1]
      if y > far + 5 {
        continue
      }
      let sample_x = if x + drift < 0 { 0 } else if x + drift >= INDEXED_ART_WIDTH { INDEXED_ART_WIDTH - 1 } else { x + drift }
      let haze = fields.haze_noise[y * INDEXED_ART_WIDTH + sample_x] > threshold
      let material = overlay.material_mask[offset].to_int()
      if haze && material == ART_MATERIAL_SKY {
        overlay.material_mask[offset] = ART_MATERIAL_HAZE.to_byte()
        overlay.depth[offset] = 0.18
        overlay.light[offset] = indexed_art_light_at(
          fields,
          x,
          y,
          ART_MATERIAL_HAZE,
          0.18,
        )
      } else if !haze && material == ART_MATERIAL_HAZE {
        overlay.material_mask[offset] = ART_MATERIAL_SKY.to_byte()
        overlay.depth[offset] = 0.04
        overlay.light[offset] = indexed_art_light_at(
          fields,
          x,
          y,
          ART_MATERIAL_SKY,
          0.04,
        )
      }
    }
  }
  let breath = 1.0 + @math.sin(phase) * 0.18
  for y in 0..<90 {
    for x in 150..<256 {
      let offset = y * INDEXED_ART_WIDTH + x
      let material = overlay.material_mask[offset].to_int()
      if material == ART_MATERIAL_SKY || material == ART_MATERIAL_HAZE {
        overlay.light[offset] += fields.halo[offset] * (breath - 1.0) * 0.16
      }
    }
  }
}

///|
/// Copy the immutable base, then composite the stateless clipped overlays.
fn indexed_art_overlay(
  base : IndexedArtBase,
  tick : Int64,
) -> IndexedArtOverlay {
  let count = INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT
  let cursor = g_indexed_art_overlay_cursor[0]
  let slot = cursor % INDEXED_ART_FRAME_POOL_CAP
  g_indexed_art_overlay_cursor[0] = cursor + 1
  let overlay = if slot < g_indexed_art_overlay_pool.length() {
    g_indexed_art_overlay_pool[slot]
  } else {
    let value : IndexedArtOverlay = {
      material_mask: FixedArray::make(count, (0).to_byte()),
      light: FixedArray::make(count, 0.0),
      depth: FixedArray::make(count, 0.0),
    }
    g_indexed_art_overlay_pool.push(value)
    value
  }
  base.material_mask.blit_to(overlay.material_mask, len=count)
  base.light.blit_to(overlay.light, len=count)
  base.depth.blit_to(overlay.depth, len=count)
  indexed_art_restore_traveler(base.fields, overlay)
  indexed_art_animate_atmosphere(base.fields, overlay, tick)
  let bob = (@math.sin((tick % 8L).to_double() * 0.7853981634) * 1.5).to_int()
  indexed_art_draw_dust(overlay, tick)
  indexed_art_draw_birds(overlay, tick)
  indexed_art_draw_traveler(overlay, tick, bob)
  overlay
}

///| Render at a quantized tick. Static variants deliberately ignore time_ms.
pub fn render_indexed_art_at(
  profile : Int32,
  variant : Int32,
  time_ms : Double,
  seed : Int32,
) -> IndexedArtFrame? {
  if profile < 0 || profile > 2 {
    return None
  }
  let normalized_variant = variant & 15
  let animated = (normalized_variant & ART_VARIANT_ANIMATED) != 0
  let tick = if animated { indexed_art_animation_tick(time_ms) } else { 0L }
  if g_indexed_art_cache.profile == profile &&
    g_indexed_art_cache.variant == normalized_variant &&
    g_indexed_art_cache.seed == seed &&
    g_indexed_art_cache.tick == tick {
    return g_indexed_art_cache.frame
  }
  let variant_data = indexed_art_variant_data(profile, normalized_variant & 7)
  let palette = variant_data.palette
  let base = indexed_art_base(seed)
  let overlay = if animated {
    Some(indexed_art_overlay(base, tick))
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
  let (indexed, surface) = match indexed_art_output_slot(palette) {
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
  g_indexed_art_cache.profile = profile
  g_indexed_art_cache.variant = normalized_variant
  g_indexed_art_cache.seed = seed
  g_indexed_art_cache.tick = tick
  g_indexed_art_cache.generation += 1
  g_indexed_art_cache.frame = Some(frame)
  Some(frame)
}

///|
pub fn render_indexed_art(profile : Int32, variant : Int32, seed : Int32) -> IndexedArtFrame? {
  render_indexed_art_at(profile, variant, INDEXED_ART_CANONICAL_TICK.to_double(), seed)
}
