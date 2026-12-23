///|
/// Draw one upright rocket profile (side/front/back views share it).
fn draw_rocket_profile(surf : Surface) -> Unit {
  let hull = mix(c_white, c_steel, 0.28)
  let shade = mix(c_steel, c_slate, 0.35)
  let fin_shade = mix(c_orange, c_red, 0.35)
  let body_shade = mix(c_red, c_ink, 0.25)
  // fins at the base
  draw_polygon(surf, [3, 21, 0, 27, 5, 27, 5, 23], c_orange, true)
  draw_polygon(surf, [15, 21, 18, 27, 13, 27, 13, 23], fin_shade, true)
  // nozzle
  surf.fill_rect(6, 25, 7, 3, c_ink)
  // hull body (13 wide, centred on x = 9)
  surf.fill_rect(3, 6, 13, 20, hull)
  // shade the right flank
  surf.fill_rect(12, 6, 3, 20, shade)
  // nose cone
  draw_polygon(surf, [9, 0, 14, 6, 4, 6], hull, true)
  draw_polygon(surf, [10, 1, 14, 6, 10, 6], shade, true)
  // red stripe band
  surf.fill_rect(3, 13, 13, 3, c_red)
  surf.fill_rect(12, 13, 3, 3, body_shade)
  // porthole
  draw_circle(surf, 8, 10, 2, c_ink, true)
  draw_circle(surf, 8, 10, 1, c_cyan, true)
  surf.set_pixel(7, 9, c_ice)
  // rivets on the left edge
  let mut r = 8
  while r < 24 {
    if r < 12 || r > 16 {
      surf.set_pixel(4, r, mix(hull, c_steel, 0.6))
    }
    r += 3
  }
}

///|
/// Four pixel-art views of a little rocket: top 19x19, side/front/back 19x28.
fn build_rocket_views() -> FourViews {
  let top_s = Surface::new(19, 19)
  let hull = mix(c_white, c_steel, 0.28)
  // top view: nose tip centre, round hull, four cardinal fins
  draw_circle(top_s, 9, 9, 6, hull, true)
  draw_circle(
    top_s,
    10,
    10,
    5,
    with_alpha(mix(c_white, c_steel, 0.15), 90),
    true,
  )
  top_s.fill_rect(1, 8, 3, 3, c_orange)
  top_s.fill_rect(15, 8, 3, 3, c_orange)
  top_s.fill_rect(8, 1, 3, 3, c_orange)
  top_s.fill_rect(8, 15, 3, 3, c_orange)
  draw_circle(top_s, 9, 9, 3, c_red, true)
  draw_circle(top_s, 9, 9, 1, c_yellow, true)
  let side_s = Surface::new(19, 28)
  draw_rocket_profile(side_s)
  let front_s = Surface::new(19, 28)
  draw_rocket_profile(front_s)
  let back_s = Surface::new(19, 28)
  draw_rocket_profile(back_s)
  {
    top: Sprite2D::from_surface(top_s),
    side: Sprite2D::from_surface(side_s),
    front: Sprite2D::from_surface(front_s),
    back: Sprite2D::from_surface(back_s),
  }
}

///|
/// A 4-frame z-slice slime blob for stack animation: tall -> squash (blink) ->
/// stretch -> settle. 21x21 footprint, 14 slices per frame.
fn build_bounce_slime_clip() -> StackClip {
  let w = 21
  let l = 21
  let n = 14
  let cx = 10
  let cy = 10
  let frames = FixedArray::make(4, SliceStack::new(w, l, n))
  let mut f = 0
  while f < 4 {
    let st = SliceStack::new(w, l, n)
    let n_occ = if f == 0 {
      13
    } else if f == 1 {
      9
    } else if f == 2 {
      11
    } else {
      12
    }
    let max_r = if f == 0 {
      5.6
    } else if f == 1 {
      8.2
    } else if f == 2 {
      6.8
    } else {
      6.2
    }
    let mut z = 0
    while z < n_occ {
      let t = z.to_double() / (n_occ - 1).to_double()
      let prof = @math.sin(@math.PI * (0.10 + 0.80 * t))
      let radius = max_r * (0.35 + 0.65 * prof)
      let r2 = radius * radius
      let base = mix(c_blue, c_cyan, 0.25 + 0.55 * t)
      let mut y = 0
      while y < l {
        let dy = (y - cy).to_double()
        let mut x = 0
        while x < w {
          let dx = (x - cx).to_double()
          let d2 = dx * dx + dy * dy
          if d2 <= r2 {
            let edge = d2.sqrt() / radius
            let mut c = base
            if dx < -1.0 {
              c = mix(c, c_ice, 0.25)
            } else if dx > 1.0 {
              c = mix(c, c_navy, 0.20)
            }
            if edge > 0.80 {
              c = mix(c, c_navy, 0.25)
            }
            if z == n_occ - 1 {
              c = mix(c, c_ice, 0.35)
            }
            if hash01(x * 31 + y * 17 + z * 13 + f * 7) < 0.02 {
              c = c_white
            }
            st.set(z, x, y, c)
          }
          x += 1
        }
        y += 1
      }
      z += 1
    }
    // face: two 2x2 eyes painted on the topmost slice (nothing is drawn above
    // them, so they stay visible while the stack turns)
    let topz = n_occ - 1
    let eyes = [8, 11]
    let mut ei = 0
    while ei < 2 {
      let ex = eyes[ei]
      if f == 1 {
        let mut xx = ex
        while xx < ex + 2 {
          if alpha_of(st.get(topz, xx, 9)) != 0 {
            st.set(topz, xx, 9, c_ink)
          }
          xx += 1
        }
      } else {
        let mut yy = 8
        while yy < 10 {
          let mut xx = ex
          while xx < ex + 2 {
            if alpha_of(st.get(topz, xx, yy)) != 0 {
              if yy == 8 && xx == ex {
                st.set(topz, xx, yy, c_white)
              } else {
                st.set(topz, xx, yy, c_ink)
              }
            }
            xx += 1
          }
          yy += 1
        }
      }
      ei += 1
    }
    st.build_normals()
    frames[f] = st
    f += 1
  }
  let durs = FixedArray::make(4, 0.12)
  durs[0] = 0.22
  durs[1] = 0.09
  durs[2] = 0.16
  durs[3] = 0.11
  StackClip::new(frames, durs, LOOP_LOOP)
}

///|
/// Carve the four-view rocket, mark the cyan/ice porthole voxels as emissive,
/// then build the normal map for directional lighting.
fn build_rocket_carved() -> SliceStack {
  let st = carve_four_views(build_rocket_views())
  for z in 0..<st.count {
    for y in 0..<st.height {
      for x in 0..<st.width {
        let c = st.get(z, x, y)
        if c == c_cyan || c == c_ice {
          st.set_emissive(z, x, y, 255)
        }
      }
    }
  }
  st.build_normals()
  st
}

///|
/// Top-down pixel car body: 7 slices, 16x24 art pixels (front = -y).
/// Red superellipse chassis with twin pale racing stripes and head/tail lights,
/// smaller hood layer, then a cabin with cyan windshield/rear window and sunroof.
