///|
/// Tone clusters, selective outline and anti-alias, then RGBA and indexed
/// output with frame metrics. Luminance is continuous until this stage.
fn creature_clamp_byte(value : Double) -> Int32 {
  let v = @math.floor(value + 0.5).to_int()
  if v < 0 {
    0
  } else if v > 255 {
    255
  } else {
    v
  }
}

///|
/// A pixel whose four neighbours all belong to other tones is noise at sprite
/// scale; merge it into the neighbouring majority of its own material.
fn creature_merge_orphan(field : CreatureField, offset : Int32) -> Int32 {
  let width = field.width
  let x = offset % width
  let material = field.mat[offset]
  let own = field.stop[offset].to_int()
  let mut best = own
  let mut best_count = 0
  for step in [1, -1, width, -width] {
    let other = offset + step
    if other < 0 || other >= field.kind.length() {
      continue
    }
    let ox = other % width
    if (step == 1 && ox != x + 1) || (step == -1 && ox != x - 1) {
      continue
    }
    if field.owner[other] < 0 || field.mat[other] != material {
      continue
    }
    let stop = field.stop[other].to_int()
    if stop == own {
      return own
    }
    let mut count = 1
    for again in [1, -1, width, -width] {
      let third = other + again
      if third < 0 || third >= field.kind.length() {
        continue
      }
      let tx = third % width
      if (again == 1 && tx != ox + 1) || (again == -1 && tx != ox - 1) {
        continue
      }
      if field.owner[third] >= 0 &&
        field.mat[third] == material &&
        field.stop[third].to_int() == stop {
        count += 1
      }
    }
    if count > best_count {
      best_count = count
      best = stop
    }
  }
  best
}

///|
/// Stage 4: tone clusters, selective outline and anti-alias, then RGBA and
/// palette-index output with frame metrics.
pub fn creature_pixelate(
  field : CreatureField,
  bones : FixedArray[ProjBone],
  ramps : FixedArray[FixedArray[Int32]],
  style : CreatureStyle,
) -> Unit {
  let width = field.width
  let height = field.height
  let stops = CREATURE_RAMP_STOPS
  let tones = style.tones
  let step = (stops - 1).to_double() / (tones - 1).to_double()
  let total = width * height
  for offset in 0..<total {
    if field.owner[offset] < 0 {
      continue
    }
    let mut tone = @math.floor(field.lum[offset] * (tones - 1).to_double() + 0.5).to_int()
    if tone > tones - 1 {
      tone = tones - 1
    }
    field.stop[offset] = (tone.to_double() * step).to_int().to_byte()
    field.tone[offset] = field.stop[offset]
  }
  if style.cleanup {
    for offset in 0..<total {
      if field.owner[offset] < 0 || field.dist[offset] > -1.0 {
        continue
      }
      let merged = creature_merge_orphan(field, offset)
      if merged != field.stop[offset].to_int() {
        field.tone[offset] = merged.to_byte()
        field.orphan_pixels += 1
      }
    }
    field.tone.blit_to(field.stop, len=total)
  }
  let mut min_x = width
  let mut min_y = height
  let mut max_x = -1
  let mut max_y = -1
  for offset in 0..<total {
    if field.owner[offset] < 0 {
      continue
    }
    let material = field.mat[offset].to_int()
    let ramp = ramps[material]
    let mut stop = field.stop[offset].to_int()
    let mut kind = CREATURE_BODY
    let ring = field.dist[offset] > -bones[field.owner[offset]].outline
    if ring && style.outline {
      if field.rim[offset] > 0.55 {
        // Rim light breaks the outline: the lit edge keeps its highlight.
        stop = stops - 1
        kind = CREATURE_RIM
      } else {
        // Selective outline: the line itself darkens where it meets shadow.
        // Stop 1 is only on the tone grid from four tones up; below that the
        // line shares stop 0 so `tones` stays an exact colour budget.
        stop = if field.lum[offset] > 0.6 && tones >= 4 { 1 } else { 0 }
        kind = CREATURE_OUTLINE
      }
    } else if ring && field.rim[offset] > 0.55 && style.rim > 0.0 {
      stop = stops - 1
      kind = CREATURE_RIM
    }
    field.kind[offset] = kind.to_byte()
    field.index[offset] = (material * stops + stop).to_byte()
    field.rgba[offset] = ramp[stop]
    field.body_pixels += 1
    let x = offset % width
    let y = offset / width
    if x < min_x {
      min_x = x
    }
    if y < min_y {
      min_y = y
    }
    if x > max_x {
      max_x = x
    }
    if y > max_y {
      max_y = y
    }
  }
  if style.anti_alias {
    for offset in 0..<total {
      if field.owner[offset] >= 0 {
        continue
      }
      let edge = field.edge[offset]
      if edge < 0 || field.union_dist[offset] >= 1.0 {
        continue
      }
      let x = offset % width
      let y = offset / width
      let mut source = -1
      if x > 0 && field.owner[offset - 1] >= 0 {
        source = offset - 1
      } else if x + 1 < width && field.owner[offset + 1] >= 0 {
        source = offset + 1
      } else if y > 0 && field.owner[offset - width] >= 0 {
        source = offset - width
      } else if y + 1 < height && field.owner[offset + width] >= 0 {
        source = offset + width
      }
      if source < 0 {
        continue
      }
      // A ring pixel that quantises to fully transparent stays empty, so
      // index 255 keeps meaning "nothing here".
      let alpha = creature_clamp_byte((1.0 - field.union_dist[offset]) * 255.0)
      if alpha == 0 || alpha == 255 {
        continue
      }
      field.kind[offset] = (CREATURE_ANTI_ALIAS).to_byte()
      field.index[offset] = field.index[source]
      field.rgba[offset] = with_alpha(field.rgba[source], alpha)
      field.alias_pixels += 1
      if x < min_x {
        min_x = x
      }
      if y < min_y {
        min_y = y
      }
      if x > max_x {
        max_x = x
      }
      if y > max_y {
        max_y = y
      }
    }
  }
  if style.outline {
    for value in field.kind {
      if value.to_int() == CREATURE_OUTLINE {
        field.outline_pixels += 1
      }
    }
  }
  field.min_x = min_x
  field.min_y = min_y
  field.max_x = max_x
  field.max_y = max_y
  field.unique_colors = creature_count_colors(field, ramps.length() * stops)
}

///|
pub fn creature_count_colors(field : CreatureField, palette_length : Int32) -> Int32 {
  let used = FixedArray::make(palette_length, false)
  let mut count = 0
  for offset in 0..<field.index.length() {
    if field.kind[offset].to_int() == CREATURE_EMPTY {
      continue
    }
    let index = field.index[offset].to_int()
    if index < 0 || index >= palette_length || used[index] {
      continue
    }
    used[index] = true
    count += 1
  }
  count
}

///|
/// Flatten every material ramp into one palette; index = material * stops + stop.
pub fn creature_palette(
  ramps : FixedArray[FixedArray[Int32]],
) -> FixedArray[Int32] {
  let stops = CREATURE_RAMP_STOPS
  let palette = FixedArray::make(ramps.length() * stops, 0)
  for material in 0..<ramps.length() {
    for stop in 0..<stops {
      palette[material * stops + stop] = ramps[material][stop]
    }
  }
  palette
}

///|
/// Hue-shifted material ramp in OKLab: shadows sink toward violet and gain
/// chroma, lights lean toward sunlight and lose it, lightness spans the whole
/// readable range of the base colour.
pub fn creature_ramp(base : Int32) -> FixedArray[Int32] {
  let stops = CREATURE_RAMP_STOPS
  let (l0, a0, b0) = srgb_to_oklab(base)
  let chroma0 = (a0 * a0 + b0 * b0).sqrt()
  let shadow_hue = 4.974
  let violet_hue = 5.32
  let light_hue = 1.484
  let hue0 = if chroma0 < 0.01 { violet_hue } else { @math.atan2(b0, a0) }
  let headroom = 1.0 - l0
  let violet = (0.05 - chroma0) / 0.05
  let neutral = if violet < 0.0 { 0.0 } else if violet > 1.0 { 1.0 } else { violet }
  let out = FixedArray::make(stops, 0)
  for i in 0..<stops {
    let t = i.to_double() / (stops - 1).to_double()
    // Lightness: the base colour sits in the core stop (t = 0.5).
    let light = if t < 0.5 {
      l0 * (0.40 + 0.60 * t * 2.0)
    } else {
      l0 + headroom * 0.62 * @math.pow((t - 0.5) * 2.0, 1.35)
    }
    let mut turn = 0.0
    if t < 0.5 {
      turn = creature_shortest_turn(hue0, shadow_hue) * (1.0 - 2.0 * t) * 0.32
    } else {
      turn = creature_shortest_turn(hue0, light_hue) * (2.0 * t - 1.0) * 0.18
    }
    let grown = chroma0 * (1.30 - 0.50 * t)
    let borrowed = neutral * 0.05 * (1.0 - t) * (1.0 - t)
    let chroma = if grown > borrowed { grown } else { borrowed }
    out[i] = oklab_to_srgb(
      light,
      chroma * @math.cos(hue0 + turn),
      chroma * @math.sin(hue0 + turn),
    )
  }
  out
}

///|
/// Smallest signed angle that turns `from` onto `to`.
pub fn creature_shortest_turn(from : Double, to : Double) -> Double {
  let mut delta = to - from
  let full = 6.283185307179586
  while delta > 3.141592653589793 {
    delta = delta - full
  }
  while delta < -3.141592653589793 {
    delta = delta + full
  }
  delta
}
