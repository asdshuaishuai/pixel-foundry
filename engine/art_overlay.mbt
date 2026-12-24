///|
pub struct ArtOverlay {
  material_mask : FixedArray[Byte]
  light : FixedArray[Double]
  depth : FixedArray[Double]
}

///|
fn art_overlay(scratch : ArtScratch) -> ArtOverlay {
  match scratch.overlay {
    Some(value) => value
    None => {
      let count = INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT
      let value : ArtOverlay = {
        material_mask: FixedArray::make(count, (0).to_byte()),
        light: FixedArray::make(count, 0.0),
        depth: FixedArray::make(count, 0.0),
      }
      scratch.overlay = Some(value)
      value
    }
  }
}

///|
/// Clipped, opaque palette-index/material write used by every animated layer.
fn indexed_art_put(
  overlay : ArtOverlay,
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

///|
fn indexed_art_restore_traveler(
  fields : IndexedArtFields,
  overlay : ArtOverlay,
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
  overlay : ArtOverlay,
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
  overlay : ArtOverlay,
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
fn indexed_art_draw_dust(overlay : ArtOverlay, tick : Int64) -> Unit {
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
fn indexed_art_draw_birds(overlay : ArtOverlay, tick : Int64) -> Unit {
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
  overlay : ArtOverlay,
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
      let sample_x = if x + drift < 0 {
        0
      } else if x + drift >= INDEXED_ART_WIDTH {
        INDEXED_ART_WIDTH - 1
      } else {
        x + drift
      }
      let haze = fields.haze_noise[
        y * INDEXED_ART_WIDTH + sample_x
      ] > threshold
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
/// Copy the immutable base into caller-owned scratch, then composite the
/// stateless clipped overlays. No global overlay pool is consulted.
fn indexed_art_overlay(
  base : IndexedArtBase,
  tick : Int64,
  scratch : ArtScratch,
) -> ArtOverlay {
  let count = INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT
  let overlay = art_overlay(scratch)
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
