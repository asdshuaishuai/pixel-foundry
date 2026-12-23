///|
/// Body-attached status effects. The mask is the current creature field, so
/// every overlay pixel follows the posed body through yaw, animation and freeze.
pub const CREATURE_STATUS_NONE : Int32 = 0

///|
pub const CREATURE_STATUS_BURN : Int32 = 1

///|
pub const CREATURE_STATUS_FROST : Int32 = 2

///|
pub const CREATURE_STATUS_POISON : Int32 = 3

///|
pub const CREATURE_STATUS_SHOCK : Int32 = 4

///|
let g_creature_status_ramps : FixedArray[FixedArray[Int32]] = FixedArray::from_array([
  creature_ramp(rgb(255, 112, 48)),
  creature_ramp(rgb(112, 206, 242)),
  creature_ramp(rgb(126, 212, 78)),
  creature_ramp(rgb(174, 138, 255)),
])

///|
/// Body palette followed by the four reserved status ramps.
pub fn creature_status_palette(body : FixedArray[FixedArray[Int32]]) -> FixedArray[Int32] {
  let base = creature_palette(body)
  let status = creature_palette(g_creature_status_ramps)
  let out = FixedArray::make(base.length() + status.length(), 0)
  base.blit_to(out, len=base.length())
  for i in 0..<status.length() {
    out[base.length() + i] = status[i]
  }
  out
}

///|
fn creature_status_paint(
  field : CreatureField,
  palette : FixedArray[Int32],
  x : Int32,
  y : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  if x < 0 || y < 0 || x >= field.width || y >= field.height {
    return
  }
  let offset = y * field.width + x
  field.rgba[offset] = palette[material * CREATURE_RAMP_STOPS + stop]
  field.index[offset] = (material * CREATURE_RAMP_STOPS + stop).to_byte()
  field.kind[offset] = CREATURE_FX.to_byte()
  field.fx_pixels += 1
  creature_fx_add_light(field, offset, light)
}

///|
/// Paint one status over the posed body. `tick` is the fixed action tick.
pub fn creature_status_render(
  field : CreatureField,
  creature : Creature,
  kind : Int32,
  intensity : Double,
  tick : Int32,
) -> Unit {
  if kind <= CREATURE_STATUS_NONE || kind > CREATURE_STATUS_SHOCK || intensity <= 0.0 {
    return
  }
  let amount = if intensity > 1.0 { 1.0 } else { intensity }
  let palette = creature_status_palette(creature.ramps)
  let status_material = creature.ramps.length() + kind - 1
  for offset in 0..<field.owner.length() {
    let owner = field.owner[offset]
    if owner < 0 {
      continue
    }
    let x = offset % field.width
    let y = offset / field.width
    let seed = owner * 97 + kind * 131
    let noise = indexed_art_noise(x, y, seed + tick / 3)
    let edge = field.dist[offset] > -1.8
    if kind == CREATURE_STATUS_BURN {
      let upper = field.ny[offset] < -0.18
      if (upper && noise < amount * 0.55) || noise < amount * 0.06 {
        let stop = if noise < amount * 0.25 { 4 } else { 3 }
        creature_status_paint(field, palette, x, y, status_material, stop, 70)
        if upper && y > 0 && field.owner[offset - field.width] < 0 {
          creature_status_paint(field, palette, x, y - 1, status_material, 3, 35)
        }
      }
    } else if kind == CREATURE_STATUS_FROST {
      let side = field.nx[offset] < 0.15 || field.ny[offset] > 0.25
      if edge && side && noise < amount * 0.75 {
        creature_status_paint(field, palette, x, y, status_material, if noise < amount * 0.35 { 3 } else { 2 }, 12)
      }
    } else if kind == CREATURE_STATUS_POISON {
      let bubble = field.drop[offset] > 0.0 &&
        indexed_art_noise(
          (field.s[offset] * 2.0).to_int(),
          (field.q[offset] * 2.0).to_int(),
          seed,
        ) <
          amount * 0.28
      if bubble {
        creature_status_paint(field, palette, x, y, status_material, if noise < 0.5 { 3 } else { 2 }, 8)
      }
    } else {
      let arc = @math.sin(field.s[offset] * 1.7 + tick.to_double() * 0.9 + owner.to_double())
      if arc.abs() < 0.16 && noise < amount * 0.8 {
        creature_status_paint(field, palette, x, y, status_material, 4, 95)
      }
    }
  }
  field.unique_colors = creature_count_colors(field, palette.length())
}
