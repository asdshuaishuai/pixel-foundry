///|
/// Per-pixel creature fields for one rasterized pose. Every later stage is a
/// sweep over these buffers, which is what makes the pipeline observable.
pub struct CreatureField {
  width : Int32
  height : Int32
  owner : FixedArray[Int32]
  dist : FixedArray[Double]
  union_dist : FixedArray[Double]
  edge : FixedArray[Int32]
  nx : FixedArray[Double]
  ny : FixedArray[Double]
  nz : FixedArray[Double]
  s : FixedArray[Double]
  q : FixedArray[Double]
  t : FixedArray[Double]
  drop : FixedArray[Double]
  zsurf : FixedArray[Double]
  lum : FixedArray[Double]
  rim : FixedArray[Double]
  light : FixedArray[Byte]
  mat : FixedArray[Byte]
  stop : FixedArray[Byte]
  tone : FixedArray[Byte]
  kind : FixedArray[Byte]
  rgba : FixedArray[Int32]
  index : FixedArray[Byte]
  display : FixedArray[Int32]
  coverage : FixedArray[Byte]
  mut min_x : Int32
  mut min_y : Int32
  mut max_x : Int32
  mut max_y : Int32
  mut body_pixels : Int32
  mut outline_pixels : Int32
  mut alias_pixels : Int32
  mut orphan_pixels : Int32
  mut unique_colors : Int32
  mut fx_pixels : Int32
  mut light_sum : Int32
  mut light_peak : Int32
}

///|
/// Allocate a field; dimensions over the pixel budget yield an empty field.
pub fn CreatureField::try_new(
  width : Int32,
  height : Int32,
) -> CreatureField? {
  match pixel_area(width, height) {
    None => None
    Some(count) =>
      Some({
        width,
        height,
        owner: FixedArray::make(count, -1),
        dist: FixedArray::make(count, 0.0),
        union_dist: FixedArray::make(count, 0.0),
        edge: FixedArray::make(count, -1),
        nx: FixedArray::make(count, 0.0),
        ny: FixedArray::make(count, 0.0),
        nz: FixedArray::make(count, 0.0),
        s: FixedArray::make(count, 0.0),
        q: FixedArray::make(count, 0.0),
        t: FixedArray::make(count, 0.0),
        drop: FixedArray::make(count, 0.0),
        zsurf: FixedArray::make(count, 0.0),
        lum: FixedArray::make(count, 0.0),
        rim: FixedArray::make(count, 0.0),
        light: FixedArray::make(count, (0).to_byte()),
        mat: FixedArray::make(count, (0).to_byte()),
        stop: FixedArray::make(count, (0).to_byte()),
        tone: FixedArray::make(count, (0).to_byte()),
        kind: FixedArray::make(count, (0).to_byte()),
        rgba: FixedArray::make(count, 0),
        index: FixedArray::make(count, (255).to_byte()),
        display: FixedArray::make(count, 0),
        coverage: FixedArray::make(count, (0).to_byte()),
        min_x: 0,
        min_y: 0,
        max_x: -1,
        max_y: -1,
        body_pixels: 0,
        outline_pixels: 0,
        alias_pixels: 0,
        orphan_pixels: 0,
        unique_colors: 0,
        fx_pixels: 0,
        light_sum: 0,
        light_peak: 0,
      })
  }
}

///|
fn creature_clamp_unit(value : Double) -> Double {
  if value < -1.0 {
    -1.0
  } else if value > 1.0 {
    1.0
  } else {
    value
  }
}

///|
/// Distance from a pixel to a bone. The common case is the projected bone as
/// an ellipse sweep: one axis scaling turns it into Quilez's exact round
/// cone, and `relax` undoes the scaling's effect on the value (the zero set
/// stays exact). Boxes and a bone pointing straight at the viewer are rare
/// and live apart. This is the innermost loop, so it returns a bare number.
fn creature_distance(b : ProjBone, px : Double, py : Double) -> Double {
  let pax = px - b.ax
  let pay = py - b.ay
  if b.box != 0.0 {
    return creature_box_distance(b, pax, pay)
  }
  if b.l2 < 0.000000000000000001 {
    return creature_collapsed_distance(b, pax, pay)
  }
  let l2 = b.l2
  let y = pax * b.bax + pay * b.bay
  let z = y - l2
  let wx = pax * l2 - b.bax * y
  let wy = pay * l2 - b.bay * y
  let x2 = (wx * wx + wy * wy) * b.sq2
  let z2 = z * z * l2
  let y2 = y * y * l2
  let turn = b.rrs * x2
  let a2 = b.a2
  let d = if (if z < 0.0 { -a2 } else { a2 }) * z2 > turn {
    (x2 + z2).sqrt() * b.il2 - b.c1
  } else if (if y < 0.0 { -a2 } else { a2 }) * y2 < turn {
    (x2 + y2).sqrt() * b.il2 - b.c0
  } else {
    ((x2 * a2 * b.il2).sqrt() + y * b.rr) * b.il2 - b.c0
  }
  d * b.relax
}

///|
/// Where a pixel sits along a bone: 0 at the joint, 1 at the tip.
fn creature_axis_t(b : ProjBone, px : Double, py : Double) -> Double {
  let pax = px - b.ax
  let pay = py - b.ay
  let mut t = if b.box != 0.0 {
    let length = b.l2.sqrt()
    if length > 0.000000001 {
      (pax * b.ux + pay * b.uy) / length
    } else {
      0.5
    }
  } else if b.l2 < 0.000000000000000001 {
    0.5
  } else {
    (pax * b.bax + pay * b.bay) * b.il2
  }
  if t < 0.0 {
    t = 0.0
  } else if t > 1.0 {
    t = 1.0
  }
  t
}

///|
/// Box mode: the joint-to-joint span (plus the end face a turn exposes) along
/// the axis and the tapered radius across it, with the corners rounded off.
/// A box seen end on keeps its outline, so a collapsed axis is allowed.
fn creature_box_distance(b : ProjBone, pax : Double, pay : Double) -> Double {
  let length = b.l2.sqrt()
  let mut t = if length > 0.000000001 {
    (pax * b.ux + pay * b.uy) / length
  } else {
    0.5
  }
  if t < 0.0 {
    t = 0.0
  } else if t > 1.0 {
    t = 1.0
  }
  let half = b.r0 + t * (b.r1 - b.r0)
  let corner = (if b.r0 < b.r1 { b.r0 } else { b.r1 }) * (1.0 - b.box * 0.9)
  let ex = (pax * b.ux + pay * b.uy - length * 0.5).abs() -
    (length * 0.5 + b.reach)
  let ey = (pay * b.ux - pax * b.uy).abs() - (half - corner)
  let ox = if ex > 0.0 { ex } else { 0.0 }
  let oy = if ey > 0.0 { ey } else { 0.0 }
  let inside = if ex > ey { ex } else { ey }
  (ox * ox + oy * oy).sqrt() +
  (if inside < 0.0 { inside } else { 0.0 }) -
  corner
}

///|
/// One collapsed end ellipse. `along` is the projected cap axis and `bent`
/// the across axis; scaling by the smaller semi-axis keeps the zero set exact
/// while giving the sweep a useful distance for its outline and AA rings.
fn creature_end_ellipse_distance(
  along : Double,
  bent : Double,
  across : Double,
  cap : Double,
) -> Double {
  let sx = if cap > 0.000000001 { cap } else { 0.000000001 }
  let sy = if across > 0.000000001 { across } else { 0.000000001 }
  let x = along / sx
  let y = bent / sy
  let scale = if sx < sy { sx } else { sy }
  ((x * x + y * y).sqrt() - 1.0) * scale
}

///|
/// Pointing straight at the viewer: the axis has collapsed, so the silhouette
/// is the union of the two end ellipses, not a circle of the wider cap. A
/// flat fish body therefore keeps its full height and its depth becomes width.
fn creature_collapsed_distance(b : ProjBone, pax : Double, pay : Double) -> Double {
  let along = pax * b.ux + pay * b.uy
  let bent = pay * b.ux - pax * b.uy
  let first = creature_end_ellipse_distance(along, bent, b.r0, b.c0)
  let second = creature_end_ellipse_distance(along, bent, b.r1, b.c1)
  if first < second { first } else { second }
}

///|
/// Per-pixel scratch of the scan: each bone's blended distance at the pixel
/// being resolved.
let g_creature_scan_d : FixedArray[Double] = FixedArray::make(CREATURE_MAX_BONES, 0.0)

///|
/// Row range a bone is needed for: its own box plus the boxes of the
/// children that blend with it (they read its distance).
let g_creature_support_low : FixedArray[Int32] = FixedArray::make(
  CREATURE_MAX_BONES,
  0,
)

///|
let g_creature_support_high : FixedArray[Int32] = FixedArray::make(
  CREATURE_MAX_BONES,
  0,
)

///|
/// A listed bone that does not span the row itself but is read by one that
/// does; it only has to be reset at each pixel of that row.
const CREATURE_SUPPORT_ONLY : Int32 = 256

///|
priv struct CreatureRows {
  mut items : FixedArray[Int32]
  mut length : FixedArray[Int32]
}

///|
let g_creature_rows : CreatureRows = {
  items: FixedArray::make(0, 0),
  length: FixedArray::make(0, 0),
}

///|
/// Bucket the bones per scan row, in index order, so a pixel only visits the
/// bones that can reach its row instead of the whole skeleton.
fn creature_build_rows(
  bones : FixedArray[ProjBone],
  count : Int32,
  y0 : Int32,
  y1 : Int32,
) -> CreatureRows {
  let rows = g_creature_rows
  let lines = y1 - y0 + 1
  if rows.items.length() < lines * count {
    rows.items = FixedArray::make(lines * count, 0)
  }
  if rows.length.length() < lines {
    rows.length = FixedArray::make(lines, 0)
  }
  let low = g_creature_support_low
  let high = g_creature_support_high
  for k in 0..<count {
    low[k] = bones[k].min_y
    high[k] = bones[k].max_y
  }
  for k in 0..<count {
    let parent = bones[k].parent
    if bones[k].blend > 0.0 && parent >= 0 && parent < count {
      if bones[k].min_y < low[parent] {
        low[parent] = bones[k].min_y
      }
      if bones[k].max_y > high[parent] {
        high[parent] = bones[k].max_y
      }
    }
  }
  for y in y0..=y1 {
    let base = (y - y0) * count
    let mut slot = base
    for k in 0..<count {
      if y < low[k] || y > high[k] {
        continue
      }
      rows.items[slot] = if y < bones[k].min_y || y > bones[k].max_y {
        k + CREATURE_SUPPORT_ONLY
      } else {
        k
      }
      slot += 1
    }
    rows.length[y - y0] = slot - base
  }
  rows
}

///|
/// Depth-buffered SDF sweep. For every pixel each bone that can reach it
/// contributes its blended distance; the nearest surface wins the pixel and
/// the union minimum feeds the outline and anti-alias rings outside the
/// silhouette.
pub fn creature_rasterize(
  field : CreatureField,
  bones : FixedArray[ProjBone],
) -> Unit {
  let count = bones.length()
  if count == 0 || count > CREATURE_MAX_BONES {
    return
  }
  let width = field.width
  let infinity = 1.0 / 0.0
  field.body_pixels = 0
  field.outline_pixels = 0
  field.alias_pixels = 0
  field.orphan_pixels = 0
  field.unique_colors = 0
  field.fx_pixels = 0
  field.light_sum = 0
  field.light_peak = 0
  field.light.fill((0).to_byte())
  field.owner.fill(-1)
  field.edge.fill(-1)
  field.kind.fill((CREATURE_EMPTY).to_byte())
  field.rgba.fill(0)
  field.index.fill((255).to_byte())
  field.display.fill(0)
  field.coverage.fill((0).to_byte())
  field.union_dist.fill(infinity)
  let mut x0 = width
  let mut y0 = field.height
  let mut x1 = -1
  let mut y1 = -1
  for b in bones {
    if b.max_x < b.min_x || b.max_y < b.min_y {
      continue
    }
    if b.min_x < x0 {
      x0 = b.min_x
    }
    if b.min_y < y0 {
      y0 = b.min_y
    }
    if b.max_x > x1 {
      x1 = b.max_x
    }
    if b.max_y > y1 {
      y1 = b.max_y
    }
  }
  if x1 < 0 || y1 < 0 {
    return
  }
  let rows = creature_build_rows(bones, count, y0, y1)
  let scan = g_creature_scan_d
  let mut y = y0
  while y <= y1 {
    let py = y.to_double() + 0.5
    let row = y * width
    let base = (y - y0) * count
    let end = base + rows.length[y - y0]
    let mut x = x0
    while x <= x1 {
      let px = x.to_double() + 0.5
      let mut best = -1
      let mut best_z = -infinity
      let mut union_d = infinity
      let mut union_k = -1
      let mut slot = base
      while slot < end {
        let item = rows.items[slot]
        slot += 1
        if item >= CREATURE_SUPPORT_ONLY {
          // A blended parent that does not span this row contributes nothing.
          scan[item - CREATURE_SUPPORT_ONLY] = infinity
          continue
        }
        let b = bones[item]
        if x < b.min_x || x > b.max_x {
          scan[item] = infinity
          continue
        }
        let raw_d = creature_distance(b, px, py)
        // A cut removes the cutter's interior and re-aims the surface normal
        // toward the opening, so the rim shades like a real edge. The opening
        // only faces its cutter: from behind the bone it has shrunk shut.
        let cut = b.cut
        let own_d = if cut >= 0 && cut < item {
          let cutter = creature_distance(bones[cut], px, py) + b.cut_shrink
          if cutter < 0.0 && -cutter > raw_d {
            -cutter
          } else {
            raw_d
          }
        } else {
          raw_d
        }
        let final_d = if b.blend > 0.0 && b.parent >= 0 {
          creature_smin(own_d, scan[b.parent], b.blend)
        } else {
          own_d
        }
        scan[item] = final_d
        if own_d < 0.0 {
          let t = creature_axis_t(b, px, py)
          let mut radius = b.r0 + t * (b.r1 - b.r0)
          if radius < 0.05 {
            radius = 0.05
          }
          let u = creature_clamp_unit(1.0 + own_d / radius)
          let bulge = b.g0 + t * (b.g1 - b.g0)
          let surface_z = b.za +
            t * (b.zb - b.za) +
            bulge * (1.0 - u * u).sqrt()
          if surface_z > best_z {
            best_z = surface_z
            best = item
          }
        }
        if final_d < union_d {
          union_d = final_d
          union_k = item
        }
      }
      let offset = row + x
      field.union_dist[offset] = union_d
      field.edge[offset] = union_k
      if best < 0 && (union_k < 0 || union_d >= 0.0) {
        x += 1
        continue
      }
      // Inside the silhouette: either under a bone's own surface or in the
      // smooth fillet between two blended bones.
      let owner = if best >= 0 { best } else { union_k }
      let b = bones[owner]
      let t = creature_axis_t(b, px, py)
      let d = if best >= 0 { scan[owner] } else { union_d }
      let mut radius = b.r0 + t * (b.r1 - b.r0)
      if radius < 0.05 {
        radius = 0.05
      }
      let u = creature_clamp_unit(1.0 + d / radius)
      let length = b.l2.sqrt()
      let dir_x = if length > 0.000000001 { b.bax / length } else { 1.0 }
      let dir_y = if length > 0.000000001 { b.bay / length } else { 0.0 }
      let qx = b.ax + t * b.bax
      let qy = b.ay + t * b.bay
      let mut wx = px - qx
      let mut wy = py - qy
      let mut wl = (wx * wx + wy * wy).sqrt()
      if wl < 0.000000001 {
        wx = -dir_y
        wy = dir_x
        wl = 1.0
      }
      let bulge = b.g0 + t * (b.g1 - b.g0)
      field.owner[offset] = owner
      field.dist[offset] = d
      field.nx[offset] = wx / wl * u
      field.ny[offset] = wy / wl * u
      field.nz[offset] = (1.0 - u * u).sqrt()
      field.s[offset] = t * length
      field.q[offset] = wx * -dir_y + wy * dir_x
      field.t[offset] = t
      field.drop[offset] = py - qy
      field.zsurf[offset] = b.za +
        t * (b.zb - b.za) +
        bulge * (1.0 - u * u).sqrt()
      x += 1
    }
    y += 1
  }
}
