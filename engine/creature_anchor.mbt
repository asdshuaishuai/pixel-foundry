///|
/// Sample a body-attached effect anchor in projected pixel/depth space.
/// `t` runs joint -> tip and `side` offsets along the projected bone normal.
pub fn creature_anchor(
  bones : FixedArray[ProjBone],
  bone : Int32,
  t : Double,
  side : Double,
) -> (Double, Double, Double) {
  if bone < 0 || bone >= bones.length() {
    return (0.0, 0.0, 0.0)
  }
  let b = bones[bone]
  let u = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
  let radius = b.r0 + u * (b.r1 - b.r0)
  (
    b.ax + u * b.bax - b.uy * side * radius,
    b.ay + u * b.bay + b.ux * side * radius,
    b.za + u * (b.zb - b.za),
  )
}
