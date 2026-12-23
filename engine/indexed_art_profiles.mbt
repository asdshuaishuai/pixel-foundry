///|
/// Nested indexed-art profiles. The 16-colour palette is an exact prefix of
/// the 32-colour palette, which is an exact prefix of the 64-colour palette.
/// A/B variants keep identical slots and material ramps; only colours change.
pub const INDEXED_ART_SEED : Int32 = 1337

///|
pub const INDEXED_ART_CANONICAL_TICK : Int32 = 0

///|
pub const ART_VARIANT_PALETTE_B : Int32 = 1

///|
pub const ART_VARIANT_RAMP_8 : Int32 = 2

///|
pub const ART_VARIANT_DITHER : Int32 = 4

///|
/// Bit 3 enables the deterministic 12 fps indexed-art animation.
pub const ART_VARIANT_ANIMATED : Int32 = 8

///|
pub const ART_MATERIAL_SKY : Int32 = 0

///|
pub const ART_MATERIAL_SAND : Int32 = 1

///|
pub const ART_MATERIAL_RUIN : Int32 = 2

///|
pub const ART_MATERIAL_SUN : Int32 = 3

///|
pub const ART_MATERIAL_TRAVELER : Int32 = 4

///|
pub const ART_MATERIAL_INK : Int32 = 5

///|
pub const ART_MATERIAL_HAZE : Int32 = 6

///|
pub const ART_MATERIAL_ACCENT : Int32 = 7

///|
/// Amber Dusk: 16 core slots, then 16 mid slots, then 32 extended slots.
fn amber_dusk_64() -> FixedArray[Int32] {
  FixedArray::from_array([
    // Core 16: Sky / Sand / Ruin / Sun / Traveler / Ink / Haze / Accent.
    rgb(23, 36, 59),
    rgb(74, 53, 84),
    rgb(198, 107, 78),
    rgb(92, 53, 64),
    rgb(167, 95, 69),
    rgb(223, 154, 87),
    rgb(52, 42, 61),
    rgb(118, 80, 90),
    rgb(194, 133, 103),
    rgb(239, 189, 104),
    rgb(255, 228, 163),
    rgb(39, 52, 72),
    rgb(16, 21, 34),
    rgb(8, 11, 19),
    rgb(125, 82, 97),
    rgb(239, 125, 87),
    // Mid 16.
    rgb(37, 59, 89),
    rgb(109, 73, 102),
    rgb(113, 61, 60),
    rgb(237, 184, 110),
    rgb(75, 52, 72),
    rgb(155, 103, 94),
    rgb(255, 240, 194),
    rgb(59, 76, 97),
    rgb(192, 95, 75),
    rgb(24, 34, 54),
    rgb(17, 24, 39),
    rgb(148, 95, 105),
    rgb(183, 121, 111),
    rgb(216, 230, 208),
    rgb(128, 216, 200),
    rgb(212, 95, 90),
    // Extended 32: four slots per material group.
    rgb(29, 45, 74),
    rgb(53, 85, 122),
    rgb(135, 100, 125),
    rgb(210, 139, 120),
    rgb(107, 62, 61),
    rgb(141, 76, 63),
    rgb(196, 119, 73),
    rgb(243, 204, 131),
    rgb(64, 48, 67),
    rgb(94, 65, 79),
    rgb(173, 123, 104),
    rgb(224, 174, 130),
    rgb(255, 213, 138),
    rgb(255, 244, 207),
    rgb(248, 166, 91),
    rgb(255, 223, 154),
    rgb(27, 38, 56),
    rgb(70, 88, 115),
    rgb(123, 141, 160),
    rgb(143, 63, 59),
    rgb(28, 34, 51),
    rgb(46, 49, 68),
    rgb(5, 8, 16),
    rgb(13, 19, 33),
    rgb(102, 67, 84),
    rgb(169, 110, 113),
    rgb(213, 154, 134),
    rgb(234, 208, 176),
    rgb(77, 143, 145),
    rgb(165, 230, 215),
    rgb(232, 192, 122),
    rgb(181, 72, 82),
  ])
}

///|
/// Turquoise Moon uses the same 64 slots as Amber Dusk.
fn turquoise_moon_64() -> FixedArray[Int32] {
  FixedArray::from_array([
    // Core 16.
    rgb(16, 29, 49),
    rgb(29, 61, 88),
    rgb(57, 119, 138),
    rgb(39, 61, 74),
    rgb(69, 106, 112),
    rgb(122, 167, 162),
    rgb(29, 44, 62),
    rgb(62, 98, 112),
    rgb(118, 160, 160),
    rgb(184, 230, 220),
    rgb(237, 255, 242),
    rgb(22, 40, 59),
    rgb(7, 14, 26),
    rgb(5, 9, 18),
    rgb(51, 86, 108),
    rgb(103, 214, 207),
    // Mid 16.
    rgb(23, 44, 71),
    rgb(46, 85, 112),
    rgb(52, 86, 100),
    rgb(155, 197, 183),
    rgb(42, 70, 91),
    rgb(85, 130, 138),
    rgb(216, 255, 242),
    rgb(41, 69, 92),
    rgb(211, 111, 104),
    rgb(16, 28, 46),
    rgb(10, 18, 32),
    rgb(71, 109, 128),
    rgb(108, 146, 156),
    rgb(212, 232, 223),
    rgb(154, 240, 223),
    rgb(196, 91, 100),
    // Extended 32.
    rgb(20, 37, 63),
    rgb(40, 81, 106),
    rgb(71, 120, 141),
    rgb(109, 167, 174),
    rgb(44, 73, 87),
    rgb(61, 101, 112),
    rgb(93, 145, 142),
    rgb(178, 212, 196),
    rgb(23, 43, 64),
    rgb(40, 72, 93),
    rgb(79, 123, 131),
    rgb(148, 185, 177),
    rgb(213, 255, 240),
    rgb(242, 255, 247),
    rgb(141, 219, 210),
    rgb(228, 255, 244),
    rgb(17, 34, 53),
    rgb(36, 62, 86),
    rgb(70, 100, 122),
    rgb(145, 63, 73),
    rgb(10, 20, 35),
    rgb(22, 40, 59),
    rgb(3, 7, 15),
    rgb(8, 17, 30),
    rgb(41, 73, 94),
    rgb(62, 107, 123),
    rgb(101, 149, 160),
    rgb(168, 199, 196),
    rgb(58, 154, 156),
    rgb(184, 255, 240),
    rgb(217, 197, 138),
    rgb(168, 69, 88),
  ])
}

///|
pub fn indexed_art_palette_name(variant : Int32) -> String {
  if (variant & ART_VARIANT_PALETTE_B) == 0 {
    "Amber Dusk"
  } else {
    "Turquoise Moon"
  }
}

///|
/// Return an independent active palette. Invalid profiles clamp to 16 colours.
pub fn indexed_art_palette_colors(
  profile : Int32,
  variant : Int32,
) -> FixedArray[Int32] {
  let tier = if profile < 0 { 0 } else if profile > 2 { 2 } else { profile }
  let count = 16 << tier
  let source = if (variant & ART_VARIANT_PALETTE_B) == 0 {
    amber_dusk_64()
  } else {
    turquoise_moon_64()
  }
  let colors = FixedArray::make(count, 0)
  for i in 0..<count {
    colors[i] = source[i]
  }
  colors
}

///|
pub fn indexed_art_palette(profile : Int32, variant : Int32) -> IndexedPalette {
  IndexedPalette::new(indexed_art_palette_colors(profile, variant))
}

///|
/// Palette-local slots for one material group across the active nesting tiers.
fn art_group_indices(profile : Int32, material : Int32) -> FixedArray[Int32] {
  let core_starts = FixedArray::from_array([0, 3, 6, 9, 11, 12, 14, 15])
  let core_ends = FixedArray::from_array([3, 6, 9, 11, 12, 14, 15, 16])
  let mid_starts = FixedArray::from_array([16, 18, 20, 22, 23, 25, 27, 29])
  let mid_ends = FixedArray::from_array([18, 20, 22, 23, 25, 27, 29, 32])
  let ext_starts = FixedArray::from_array([32, 36, 40, 44, 48, 52, 56, 60])
  let ext_ends = FixedArray::from_array([36, 40, 44, 48, 52, 56, 60, 64])
  let values : Array[Int32] = []
  for i in core_starts[material]..<core_ends[material] {
    values.push(i)
  }
  if profile >= 1 {
    for i in mid_starts[material]..<mid_ends[material] {
      values.push(i)
    }
  }
  if profile >= 2 {
    for i in ext_starts[material]..<ext_ends[material] {
      values.push(i)
    }
  }
  FixedArray::from_array(values)
}

///|
/// Build a 4/8-stop material ramp. Repeated stops are intentional for the
/// smallest palette groups, so every profile exposes the same ramp topology.
pub fn indexed_art_ramp_indices(
  profile : Int32,
  material : Int32,
  steps : Int32,
) -> FixedArray[Int32] {
  let count = if steps >= 8 { 8 } else { 4 }
  let slots = art_group_indices(profile, material)
  let last = slots.length() - 1
  let indices = FixedArray::make(count, slots[0])
  for i in 0..<count {
    indices[i] = slots[last * i / (count - 1)]
  }
  indices
}

///|
pub fn indexed_art_ramps(profile : Int32, variant : Int32) -> Array[ColorRamp] {
  let palette = indexed_art_palette(profile, variant)
  let steps = if (variant & ART_VARIANT_RAMP_8) == 0 { 4 } else { 8 }
  let ramps : Array[ColorRamp] = []
  for material in 0..<8 {
    ramps.push(
      ColorRamp::new(
        palette,
        indexed_art_ramp_indices(profile, material, steps),
      ),
    )
  }
  ramps
}

///| Palette-independent ramps cached once for each of the 24 static variants.
priv struct IndexedArtVariantData {
  palette : IndexedPalette
  ramp_values : Array[FixedArray[Int32]]
  ramp_spans : FixedArray[Double]
}

///|
let g_indexed_art_variant_cache : FixedArray[(IndexedArtVariantData?)] = FixedArray::make(
  24,
  None,
)

///| Callers mask animated bit 3 before this lookup; the cache stays at 24 slots.
fn indexed_art_variant_data(
  profile : Int32,
  variant : Int32,
) -> IndexedArtVariantData {
  let key = profile * 8 + variant
  match g_indexed_art_variant_cache[key] {
    Some(value) => value
    None => {
      let palette = indexed_art_palette(profile, variant)
      let ramps = indexed_art_ramps(profile, variant)
      let ramp_values : Array[FixedArray[Int32]] = []
      let ramp_spans = FixedArray::make(8, 0.0)
      for material in 0..<8 {
        let values = ramps[material].indices
        ramp_values.push(values)
        ramp_spans[material] = (values.length() - 1).to_double()
      }
      let value : IndexedArtVariantData = { palette, ramp_values, ramp_spans, }
      g_indexed_art_variant_cache[key] = Some(value)
      value
    }
  }
}
