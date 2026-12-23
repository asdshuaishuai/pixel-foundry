///|
/// Current VFX render target dimensions. Canonical 1× is 160×120; the gallery's
/// 2× mode raises the target to 320×240 for categories whose recipe-space
/// rasterizers sample the target grid continuously.
let g_vfx_target_w : FixedArray[Int32] = FixedArray::from_array([160])
let g_vfx_target_h : FixedArray[Int32] = FixedArray::from_array([120])

///|
fn vfx_target_w() -> Int32 { g_vfx_target_w[0] }

///|
fn vfx_target_h() -> Int32 { g_vfx_target_h[0] }

///|
fn vfx_set_target(width : Int32, height : Int32) -> Unit {
  g_vfx_target_w[0] = width
  g_vfx_target_h[0] = height
}

///|
/// Categories with target-aware source/canvas rasterizers can genuinely
/// re-render at 2× density; native sprite fallbacks remain canonical.
fn vfx_effect_hd(effect : VfxEffect) -> Bool {
  if effect.kind == 2 && effect.variant == 2 { return false }
  if effect.kind == 8 && effect.variant == 7 { return false }
  effect.kind == 0 || effect.kind == 1 || effect.kind == 2 || effect.kind == 3 || effect.kind == 4 || effect.kind == 5 || effect.kind == 6 || effect.kind == 7 || effect.kind == 8 || effect.kind == 9 || effect.kind == 10 || effect.kind == 11 || effect.kind == 12 || effect.kind == 13 || effect.kind == 14 || effect.kind == 15 || effect.kind == 16 || effect.kind == 17 || effect.kind == 18 || effect.kind == 19
}
