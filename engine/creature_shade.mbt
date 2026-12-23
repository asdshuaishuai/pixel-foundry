///|
/// Lighting and post-processing knobs shared by every creature.
pub struct CreatureStyle {
  outline : Bool
  anti_alias : Bool
  cleanup : Bool
  tones : Int32
  light_x : Double
  light_y : Double
  rim : Double
}

///|
/// Style bit flags, mirrored by the lab UI. Bit 0 outline, bit 1 anti-alias,
/// bit 2 orphan cleanup.
pub const CREATURE_STYLE_OUTLINE : Int32 = 1

///|
pub const CREATURE_STYLE_ANTI_ALIAS : Int32 = 2

///|
pub const CREATURE_STYLE_CLEANUP : Int32 = 4

///|
/// Default style: key light from the upper left, full rim, all passes on.
pub fn CreatureStyle::make(bits : Int32, tones : Int32) -> CreatureStyle {
  {
    outline: (bits & CREATURE_STYLE_OUTLINE) != 0,
    anti_alias: (bits & CREATURE_STYLE_ANTI_ALIAS) != 0,
    cleanup: (bits & CREATURE_STYLE_CLEANUP) != 0,
    tones: if tones < 2 {
      2
    } else if tones > CREATURE_RAMP_STOPS {
      CREATURE_RAMP_STOPS
    } else {
      tones
    },
    light_x: -0.66,
    light_y: -0.5,
    rim: 1.0,
  }
}

///|
/// Resolve the material of one pixel in bone space: patterns stay glued to
/// the bone through every pose because they are functions of (t, drop, s, q).
fn creature_pattern_material(
  bone : CreatureBone,
  proj : ProjBone,
  field : CreatureField,
  offset : Int32,
  x : Int32,
  y : Int32,
  scale : Double,
) -> Int32 {
  let base = bone.material
  let alt = bone.pattern_material
  let pattern = creature_pattern(bone)
  if pattern == CREATURE_TIP {
    if field.t[offset] > bone.pattern_a {
      return alt
    }
  } else if pattern == CREATURE_BELLY {
    if field.drop[offset] > bone.pattern_a * scale {
      return alt
    }
  } else if pattern == CREATURE_BANDS {
    let cell = field.t[offset] * bone.pattern_a
    if cell - @math.floor(cell) < bone.pattern_b {
      return alt
    }
  } else if pattern == CREATURE_EYE {
    if x == proj.hl_x && y == proj.hl_y {
      return alt
    }
  } else if pattern == CREATURE_SCALES {
    let cell = bone.pattern_a * scale
    let row = @math.floor(field.q[offset] / (cell * 0.62))
    let stagger = (row.to_int() & 1).to_double() * 0.5
    let across = field.s[offset] / cell + stagger
    let down = field.q[offset] / (cell * 0.62)
    if down - @math.floor(down) < 0.24 &&
      (across - @math.floor(across) - 0.5).abs() < 0.46 {
      return alt
    }
  } else if pattern == CREATURE_FACE {
    // Round face: an ellipse on the head, sized by the head's own tip radius.
    let dq = field.q[offset] - bone.pattern_a * scale
    let dd = field.drop[offset] - bone.pattern_b * scale
    let face = bone.tip_radius * 0.6 * scale
    if dq * dq + dd * dd < face * face {
      return alt
    }
  } else if pattern == CREATURE_PATCHES {
    // Patches live in unforeshortened bone space, so a turn never reshapes them.
    let along = field.t[offset] * bone.length * scale
    if creature_patch_at(
      proj.bone,
      along,
      field.q[offset],
      bone.pattern_a * scale,
      bone.pattern_b,
      bone.length * scale,
    ) {
      return alt
    }
  } else if pattern == CREATURE_HEM {
    // Trim band along downward-facing silhouette (robe hems, cuffs, hooves).
    if field.dist[offset] > -bone.pattern_a * scale && field.ny[offset] > bone.pattern_b {
      return alt
    }
  } else if pattern == CREATURE_RAYS {
    // Long, slightly slanted strokes follow the fin from base to tip.
    let cell = if bone.pattern_a > 0.0 { bone.pattern_a } else { 1.0 }
    let wave = field.t[offset] * cell +
      field.q[offset] / 2.0 * bone.pattern_b
    if wave - @math.floor(wave) < 0.30 {
      return alt
    }
  } else if pattern == CREATURE_FEATHERS {
    // Staggered scallops read as layered coverts without extra geometry.
    let cell = if bone.pattern_a > 0.0 {
      bone.pattern_a * scale
    } else {
      1.0
    }
    let row = @math.floor(field.q[offset] / (cell * 0.55))
    let stagger = (row.to_int() & 1).to_double() * 0.5
    let across = field.s[offset] / cell + stagger
    let down = field.q[offset] / (cell * 0.55)
    if down - @math.floor(down) > 0.62 &&
      (across - @math.floor(across) - 0.5).abs() < 0.34 {
      return alt
    }
  } else if pattern == CREATURE_SEAM {
    let wave = @math.sin(field.s[offset] * 0.8) * bone.pattern_b * scale
    if (field.q[offset] - wave).abs() < bone.pattern_a * scale {
      return alt
    }
  } else if pattern == CREATURE_LEAF {
    let cell = if bone.pattern_a > 0.0 { bone.pattern_a } else { 5.0 }
    let slant = field.q[offset] * bone.pattern_b * scale
    let along = field.t[offset] * cell
    let vein = along + slant
    if field.q[offset].abs() < 0.16 * scale ||
      (vein - @math.floor(vein)).abs() < 0.16 {
      return alt
    }
  } else if pattern == CREATURE_FLECKS {
    let seed = proj.bone * 131 + 7
    if indexed_art_noise(x, y, seed) < bone.pattern_a {
      return alt
    }
  }
  base
}

///|
/// Round patches on a square lattice in bone space. A patch that would cross
/// a joint is dropped, so neighbouring segments never show a seam, and a
/// whole-number hash of its cell decides whether it exists at all.
fn creature_patch_at(
  seed : Int32,
  along : Double,
  across : Double,
  radius : Double,
  coverage : Double,
  length : Double,
) -> Bool {
  if radius < 0.3 {
    return false
  }
  let cell = radius * 2.4
  let column = @math.floor(along / cell - 0.5).to_int()
  let row = @math.floor(across / cell - 0.5).to_int()
  for i in column..<=(column + 1) {
    let centre = (i.to_double() + 0.5) * cell
    let ds = along - centre
    for j in row..<=(row + 1) {
      let dq = across - (j.to_double() + 0.5) * cell
      if ds * ds + dq * dq < radius * radius &&
        centre - radius >= 0.2 &&
        centre + radius <= length - 0.2 &&
        indexed_art_noise(i, j, seed * 131 + 7) < coverage {
        return true
      }
    }
  }
  false
}

///|
/// Stage 3: materials, key light, gloss, rim light and contact shadows.
/// Luminance stays continuous here; tone clusters appear in the pixel pass.
pub fn creature_shade(
  field : CreatureField,
  creature : Creature,
  bones : FixedArray[ProjBone],
  style : CreatureStyle,
  scale : Double,
) -> Unit {
  let width = field.width
  let height = field.height
  let mut lx = if style.light_x.is_finite() { style.light_x } else { -0.66 }
  let mut ly = if style.light_y.is_finite() { style.light_y } else { -0.5 }
  let planar = lx * lx + ly * ly
  let lz = if planar < 0.92 { (1.0 - planar).sqrt() } else { 0.28 }
  if planar > 0.92 {
    let norm = 0.92.sqrt() / planar.sqrt()
    lx = lx * norm
    ly = ly * norm
  }
  let inv_h = 1.0 / ((lx * lx + ly * ly + (lz + 1.0) * (lz + 1.0)).sqrt())
  let hx = lx * inv_h
  let hy = ly * inv_h
  let hz = (lz + 1.0) * inv_h
  for y in 0..<height {
    for x in 0..<width {
      let offset = y * width + x
      let owner = field.owner[offset]
      if owner < 0 {
        continue
      }
      let bone = creature.bones[owner]
      let nx = field.nx[offset]
      let ny = field.ny[offset]
      let nz = field.nz[offset]
      let material = creature_pattern_material(
        bone, bones[owner], field, offset, x, y, scale,
      )
      field.mat[offset] = material.to_byte()
      // Trim keeps its colour in shadow: pixel artists cheat the hem lighter.
      let hem = creature_pattern(bone) == CREATURE_HEM &&
        material != bone.material
      let ndl = nx * lx + ny * ly + nz * lz
      let mut diffuse = (ndl + 0.22) / 1.22
      if diffuse < 0.0 {
        diffuse = 0.0
      } else if diffuse > 1.0 {
        diffuse = 1.0
      }
      // Squared diffuse keeps front-facing surfaces on the core tone so the
      // light stop is reserved for planes that really face the key.
      let mut lum = 0.08 + 0.92 * @math.pow(diffuse, 2.0)
      if (bone.pattern & CREATURE_FOLDS) != 0 {
        // Cloth folds: soft creases across the bone, deepest in its shadow.
        let proj = bones[owner]
        let radius = proj.r0 + field.t[offset] * (proj.r1 - proj.r0)
        let folds = (proj.r1 * 2.0 / 3.2).to_int().to_double()
        let crease = 0.5 +
          0.5 *
          @math.cos(field.q[offset] / radius * folds * 3.141592653589793)
        lum -= 0.20 * crease * (1.0 - diffuse)
      }
      if bone.gloss > 0.0 {
        let mut ndh = nx * hx + ny * hy + nz * hz
        if ndh < 0.0 {
          ndh = 0.0
        }
        lum += bone.gloss * @math.pow(ndh, 24.0) * 1.2
      }
      // Rim light hugs the silhouette on the upper right, opposite the key.
      let facing = nx * 0.857 + ny * -0.514
      let mut rim = bone.rim * style.rim * (facing - 0.1) / 0.7
      if rim < 0.0 {
        rim = 0.0
      }
      let edge = (0.92 - nz) / 0.55
      if edge < 0.0 {
        rim = 0.0
      } else if edge > 1.0 {
        rim *= 1.0
      } else {
        rim *= edge
      }
      field.rim[offset] = rim
      lum += rim * 0.55
      let floor = if hem && bone.floor < 0.56 { 0.56 } else { bone.floor }
      if lum < floor {
        lum = floor
      }
      // The bead of an eye stays in its two darkest tones and its glint pixel
      // is pure light: a dark bead with one lit corner is what reads as an eye
      // at sprite scale, whatever the surface normal there.
      if creature_pattern(bone) == CREATURE_EYE {
        if material == bone.material {
          if lum > 0.3 {
            lum = 0.3
          }
        } else {
          lum = 1.0
        }
      }
      if lum > 1.0 {
        lum = 1.0
      }
      field.lum[offset] = lum
    }
  }
  // Contact shadows: a bone overlapped by a nearer bone darkens along the
  // contour, the one-pixel line pixel artists draw under an arm or a chin.
  for y in 0..<height {
    for x in 0..<width {
      let offset = y * width + x
      let owner = field.owner[offset]
      if owner < 0 {
        continue
      }
      let own_z = field.zsurf[offset]
      let bone = creature.bones[owner]
      let glint = creature_pattern(bone) == CREATURE_EYE &&
        field.mat[offset].to_int() != bone.material
      if glint {
        continue
      }
      let mut contact = false
      if x > 0 {
        contact = creature_covers(field, offset - 1, owner, own_z)
      }
      if !contact && x + 1 < width {
        contact = creature_covers(field, offset + 1, owner, own_z)
      }
      if !contact && y > 0 {
        contact = creature_covers(field, offset - width, owner, own_z)
      }
      if !contact && y + 1 < height {
        contact = creature_covers(field, offset + width, owner, own_z)
      }
      if contact {
        field.lum[offset] = field.lum[offset] * 0.74
      }
    }
  }
}

///|
fn creature_covers(
  field : CreatureField,
  offset : Int32,
  owner : Int32,
  own_z : Double,
) -> Bool {
  let other = field.owner[offset]
  other >= 0 && other != owner && field.zsurf[offset] - own_z > 0.5
}
