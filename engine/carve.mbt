///|
/// The four orthographic pixel-art views that define a visual hull.
/// Conventions: `top` is width x length (front pointing down = +y}, `side` is
/// length x height (front pointing left = y index), `front`/`back` are
/// width x height (back is mirrored across x).
pub struct FourViews {
  top : Sprite2D
  side : Sprite2D
  front : Sprite2D
  back : Sprite2D
}

///|
fn occ_at(
  occ : FixedArray[Int32],
  w : Int32,
  l : Int32,
  h : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
) -> Bool {
  if x < 0 || y < 0 || z < 0 || x >= w || y >= l || z >= h {
    return false
  }
  occ[(z * l + y) * w + x] != 0
}

///|
/// Carve a visual hull from four orthographic views: a voxel survives only where
/// all four views cover it (top & side & (front | back)). Returns a SliceStack
/// with z=0 at the ground (the bottom row of the side/front/back views).
pub fn carve_four_views(views : FourViews) -> SliceStack {
  let top = views.top
  let side = views.side
  let front = views.front
  let back = views.back
  let w = top.width
  let l = top.height
  let h = side.height
  if w <= 0 ||
    l <= 0 ||
    h <= 0 ||
    side.width != l ||
    front.width != w ||
    front.height != h ||
    back.width != w ||
    back.height != h {
    return SliceStack::new(0, 0, 0)
  }
  let st = SliceStack::new(w, l, h)
  if st.count <= 0 {
    return st
  }
  for z in 0..<h {
    let r = h - 1 - z
    for y in 0..<l {
      if alpha_of(side.get(y, r)) == 0 {
        continue
      }
      for x in 0..<w {
        if alpha_of(top.get(x, y)) == 0 {
          continue
        }
        let across = alpha_of(front.get(x, r)) != 0 ||
          alpha_of(back.get(w - 1 - x, r)) != 0
        if across {
          st.data[(z * l + y) * w + x] = 1
        }
      }
    }
  }
  for z in 0..<h {
    let r = h - 1 - z
    for y in 0..<l {
      for x in 0..<w {
        if st.data[(z * l + y) * w + x] == 0 {
          continue
        }
        let c_top = top.get(x, y)
        let c_side = side.get(y, r)
        let c_front = front.get(x, r)
        let c_back = back.get(w - 1 - x, r)
        let mut c = c_top
        let has_above = occ_at(st.data, w, l, h, x, y, z + 1)
        if has_above {
          let exp_left = !occ_at(st.data, w, l, h, x - 1, y, z)
          let exp_right = !occ_at(st.data, w, l, h, x + 1, y, z)
          let exp_near = !occ_at(st.data, w, l, h, x, y - 1, z)
          let exp_far = !occ_at(st.data, w, l, h, x, y + 1, z)
          if (exp_near || exp_far) && alpha_of(c_side) != 0 {
            c = c_side
          } else if exp_right && alpha_of(c_back) != 0 {
            c = c_back
          } else if exp_left && alpha_of(c_front) != 0 {
            c = c_front
          } else if alpha_of(c_side) != 0 {
            c = c_side
          }
        }
        if alpha_of(c) == 0 {
          if alpha_of(c_top) != 0 {
            c = c_top
          } else if alpha_of(c_side) != 0 {
            c = c_side
          } else if alpha_of(c_front) != 0 {
            c = c_front
          } else if alpha_of(c_back) != 0 {
            c = c_back
          }
        }
        if alpha_of(c) != 0 {
          st.set(z, x, y, with_alpha(c, 255))
        }
      }
    }
  }
  st
}
