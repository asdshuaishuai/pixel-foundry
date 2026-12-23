///| Canonical 1x respawn-beam strands are allocated directly in target space.
///| The authored 128x150 source projects at 0.64, so adjacent source columns can
///| collapse together. Six stable target columns avoid losing a strand while the
///| 2x source-lattice path remains untouched.
priv struct VfxRespawnTargetPlan {
  columns : FixedArray[Int32]
  y0 : Int32
  y1 : Int32
  coverage : Double
}

///|
fn vfx_respawn_target_inside(column : Int32, width : Double) -> Bool {
  let source_x = (column.to_double() + 0.5 - 80.0) / 0.64
  (source_x / width).abs() <= 0.86
}

///|
fn vfx_respawn_target_has_ink(column : Int32, y0 : Int32, y1 : Int32, coverage : Double) -> Bool {
  let mut y = y0
  while y <= y1 {
    if coverage >= 1.0 || coverage > vfx_bayer(column, y) { return true }
    y += 1
  }
  false
}

///|
fn vfx_respawn_target_available(
  column : Int32,
  width : Double,
  used : FixedArray[Bool],
  y0 : Int32,
  y1 : Int32,
  coverage : Double,
) -> Bool {
  column >= 0 &&
  column < VFX_WIDTH &&
  !used[column] &&
  vfx_respawn_target_inside(column, width) &&
  vfx_respawn_target_has_ink(column, y0, y1, coverage)
}

///|
/// Fill strands begin after the core has faded (write0 + 0.08 = 0.48s) and the
/// target allocator is disabled at lift (1.47s), where the tail can no longer
/// hold six distinct columns. Candidate columns need one Bayer-accepted sample
/// so every allocated strand is observable in the indexed buffer.
fn vfx_respawn_target_plan(
  time : Double,
  width : Double,
  writing : Double,
  y0 : Int32,
  y1 : Int32,
) -> VfxRespawnTargetPlan? {
  if time < 0.48 || time >= 1.47 || width <= 0.2 { return None }
  let coverage = 0.55 - 0.25 * writing
  let used = FixedArray::make(VFX_WIDTH, false)
  let columns = FixedArray::make(6, -1)
  for i in 0..<6 {
    let (offset, speed, _width) = g_vfx_respawn_strands[i]
    let center = offset + 0.06 * @math.sin(time * speed + offset * 7.0)
    let preferred = (80.0 + center * width * 0.64).floor().to_int()
    let mut chosen = -1
    let mut radius = 0
    while chosen < 0 && radius < VFX_WIDTH {
      if radius == 0 {
        if vfx_respawn_target_available(preferred, width, used, y0, y1, coverage) { chosen = preferred }
      } else {
        let left = preferred - radius
        if vfx_respawn_target_available(left, width, used, y0, y1, coverage) {
          chosen = left
        } else {
          let right = preferred + radius
          if vfx_respawn_target_available(right, width, used, y0, y1, coverage) { chosen = right }
        }
      }
      radius += 1
    }
    if chosen < 0 { return None }
    columns[i] = chosen
    used[chosen] = true
  }
  Some({ columns, y0, y1, coverage })
}

///|
fn vfx_respawn_target_reserved(plan : VfxRespawnTargetPlan, column : Int32) -> Bool {
  for i in 0..<6 {
    if plan.columns[i] == column { return true }
  }
  false
}

///|
/// Paint each reserved column exactly once, in strand order, after the legacy
/// source-lattice beam pass has skipped those target columns.
fn vfx_respawn_paint_target(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  plan : VfxRespawnTargetPlan,
  seed : Int32,
) -> Unit {
  for i in 0..<6 {
    let x = plan.columns[i]
    for y in plan.y0..=plan.y1 {
      vfx_paint_dither_pixel(field, palette, x, y, 4, 2, plan.coverage, seed + x * 17 + y, 0)
    }
  }
}
