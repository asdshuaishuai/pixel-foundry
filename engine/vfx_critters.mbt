///|
/// Critter dispatcher. Each base is a faithful procedural adaptation of the
/// reference demo's anatomy, scene layering and secondary motion.
fn vfx_render_critters(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 12 }
  if v == 0 {
    vfx_critter_bat(field, palette, time, phase, seed, v)
  } else if v == 1 {
    vfx_critter_bird(field, palette, time, phase, seed, v)
  } else if v == 2 {
    vfx_critter_butterfly(field, palette, time, phase, seed, v)
  } else if v == 3 {
    vfx_critter_eyeball(field, palette, time, phase, seed, v)
  } else if v == 4 {
    vfx_critter_fish_school(field, palette, time, phase, seed, v)
  } else if v == 5 {
    vfx_critter_flying_skull(field, palette, time, phase, seed, v)
  } else if v == 6 {
    vfx_critter_frog(field, palette, time, phase, seed, v)
  } else if v == 7 {
    vfx_critter_ghost(field, palette, time, phase, seed, v)
  } else if v == 8 {
    vfx_critter_jellyfish(field, palette, time, phase, seed, v)
  } else if v == 9 {
    vfx_critter_slime(field, palette, time, phase, seed, v)
  } else if v == 10 {
    vfx_critter_snake(field, palette, time, phase, seed, v)
  } else {
    vfx_critter_wisp(field, palette, time, phase, seed, v)
  }
}
