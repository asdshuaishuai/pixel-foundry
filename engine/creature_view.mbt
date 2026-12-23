///|
/// Pipeline stage views, each a pure repaint of the same per-pixel fields.
pub const CREATURE_VIEW_FINAL : Int32 = 0

///|
pub const CREATURE_VIEW_SILHOUETTE : Int32 = 1

///|
pub const CREATURE_VIEW_PARTS : Int32 = 2

///|
pub const CREATURE_VIEW_DISTANCE : Int32 = 3

///|
pub const CREATURE_VIEW_NORMAL : Int32 = 4

///|
pub const CREATURE_VIEW_DEPTH : Int32 = 5

///|
pub const CREATURE_VIEW_LIGHT : Int32 = 6

///|
pub const CREATURE_VIEW_MATERIAL : Int32 = 7

///|
pub const CREATURE_VIEW_TONES : Int32 = 8

///|
pub const CREATURE_VIEW_POST : Int32 = 9

///|
pub const CREATURE_VIEW_COUNT : Int32 = 10

///|
fn creature_view_gray(value : Double) -> Int32 {
  let v = (value * 255.0 + 0.5).to_int()
  let c = if v < 0 {
    0
  } else if v > 255 {
    255
  } else {
    v
  }
  rgb(c, c, c)
}

///|
fn creature_view_channel(value : Double) -> Int32 {
  ((value + 1.0) * 127.5).to_int()
}

///|
fn creature_view_over(color : Int32, bg : Int32) -> Int32 {
  let a = alpha_of(color)
  if a == 255 {
    color
  } else if a == 0 {
    bg
  } else {
    let w = a.to_double() / 255.0
    rgb(
      (red_of(color).to_double() * w + red_of(bg).to_double() * (1.0 - w)).to_int(),
      (
        green_of(color).to_double() * w +
        green_of(bg).to_double() * (1.0 - w)
      ).to_int(),
      (
        blue_of(color).to_double() * w +
        blue_of(bg).to_double() * (1.0 - w)
      ).to_int(),
    )
  }
}

///|
fn creature_view_part_color(owner : Int32) -> Int32 {
  let r = 96 + (owner * 97 + 31) % 160
  let g = 96 + (owner * 57 + 7) % 160
  let b = 96 + (owner * 173 + 59) % 160
  rgb(r, g, b)
}

///|
/// Depth range of the current frame, used to normalize the depth view.
fn creature_view_depth_range(field : CreatureField) -> (Double, Double) {
  let mut low = 1.0 / 0.0
  let mut high = -1.0 / 0.0
  for offset in 0..<field.owner.length() {
    if field.owner[offset] >= 0 {
      let z = field.zsurf[offset]
      if z < low {
        low = z
      }
      if z > high {
        high = z
      }
    }
  }
  if high <= low {
    (0.0, 1.0)
  } else {
    (low, high)
  }
}

///|
fn creature_view_post_color(field : CreatureField, offset : Int32) -> Int32 {
  let kind = field.kind[offset].to_int()
  if kind == CREATURE_OUTLINE {
    rgb(232, 74, 74)
  } else if kind == CREATURE_ANTI_ALIAS {
    rgb(96, 150, 255)
  } else if kind == CREATURE_RIM {
    rgb(246, 208, 92)
  } else {
    rgb(84, 80, 104)
  }
}

///|
/// Paint one stage view of a frame at 1:1 pixels onto `dst` at `(x0, y0)`.
pub fn creature_paint_view(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  view : Int32,
  dst : Surface,
  x0 : Int32,
  y0 : Int32,
) -> Unit {
  let bg = rgb(34, 31, 52)
  let (z_low, z_high) = if view == CREATURE_VIEW_DEPTH {
    creature_view_depth_range(field)
  } else {
    (0.0, 1.0)
  }
  for sy in 0..<field.height {
    for sx in 0..<field.width {
      let offset = sy * field.width + sx
      let owner = field.owner[offset]
      let inside = owner >= 0
      let color = if view == CREATURE_VIEW_FINAL {
        creature_view_over(field.rgba[offset], bg)
      } else if view == CREATURE_VIEW_SILHOUETTE {
        if inside {
          rgb(244, 242, 236)
        } else if field.kind[offset].to_int() == CREATURE_ANTI_ALIAS {
          rgb(120, 116, 140)
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_PARTS {
        if inside { creature_view_part_color(owner) } else { bg }
      } else if view == CREATURE_VIEW_DISTANCE {
        if inside {
          let band = @math.floor(-field.dist[offset]).to_int()
          if (band & 1) == 0 {
            rgb(92, 150, 236)
          } else {
            rgb(46, 84, 150)
          }
        } else if field.edge[offset] >= 0 && field.union_dist[offset] < 3.0 {
          let ring = @math.floor(field.union_dist[offset]).to_int()
          if (ring & 1) == 0 {
            rgb(122, 70, 140)
          } else {
            rgb(70, 44, 92)
          }
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_NORMAL {
        if inside {
          rgb(
            creature_view_channel(field.nx[offset]),
            creature_view_channel(field.ny[offset]),
            creature_view_channel(field.nz[offset]),
          )
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_DEPTH {
        if inside {
          creature_view_gray(
            (field.zsurf[offset] - z_low) / (z_high - z_low),
          )
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_LIGHT {
        if inside {
          creature_view_gray(field.lum[offset])
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_MATERIAL {
        if inside {
          ramps[field.mat[offset].to_int()][2]
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_TONES {
        if inside {
          creature_view_gray(
            field.stop[offset].to_int().to_double() /
            (CREATURE_RAMP_STOPS - 1).to_double(),
          )
        } else {
          bg
        }
      } else if view == CREATURE_VIEW_POST {
        if inside || field.kind[offset].to_int() != CREATURE_EMPTY {
          creature_view_post_color(field, offset)
        } else {
          bg
        }
      } else {
        bg
      }
      dst.set_opaque(x0 + sx, y0 + sy, color)
    }
  }
}
