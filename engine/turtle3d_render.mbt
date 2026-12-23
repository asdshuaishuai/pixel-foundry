///|
fn grammar_segment_depth(
  camera : OrbitCamera,
  segment : TurtleSegment,
) -> Double {
  let a = camera.project(segment.start.x, segment.start.y, segment.start.z)
  let b = camera.project(segment.end.x, segment.end.y, segment.end.z)
  (a.depth + b.depth) * 0.5
}

///|
fn grammar_leaf_depth(camera : OrbitCamera, leaf : TurtleLeaf) -> Double {
  camera.project(leaf.position.x, leaf.position.y, leaf.position.z).depth
}

///|
fn grammar_sort_segments(
  camera : OrbitCamera,
  plant : GrammarPlant,
) -> FixedArray[Int32] {
  let count = plant.segments.length()
  let order = FixedArray::make(count, 0)
  let keys = FixedArray::make(count, 0.0)
  for i in 0..<count {
    order[i] = i
    keys[i] = grammar_segment_depth(camera, plant.segments[i])
  }
  for i in 1..<count {
    let index = order[i]
    let key = keys[index]
    let mut j = i
    while j > 0 && keys[order[j - 1]] > key {
      order[j] = order[j - 1]
      j -= 1
    }
    order[j] = index
  }
  order
}

///|
fn grammar_sort_leaves(
  camera : OrbitCamera,
  plant : GrammarPlant,
) -> FixedArray[Int32] {
  let count = plant.leaves.length()
  let order = FixedArray::make(count, 0)
  let keys = FixedArray::make(count, 0.0)
  for i in 0..<count {
    order[i] = i
    keys[i] = grammar_leaf_depth(camera, plant.leaves[i])
  }
  for i in 1..<count {
    let index = order[i]
    let key = keys[index]
    let mut j = i
    while j > 0 && keys[order[j - 1]] > key {
      order[j] = order[j - 1]
      j -= 1
    }
    order[j] = index
  }
  order
}

///|
/// Painter-sorted pixel rendering for a 3D grammar plant. Branches use the
/// existing crisp line rasterizer; leaves are tiny filled pixel diamonds.
pub fn draw_grammar_plant(
  surface : Surface,
  camera : OrbitCamera,
  plant : GrammarPlant,
  scale : Double,
  trunk_color : Int32,
  leaf_color : Int32,
  shadow_alpha : Int32,
) -> Unit {
  let size = if scale <= 0.0 { 1.0 } else { scale }
  if shadow_alpha > 0 {
    for segment in plant.segments {
      let a = camera.project(segment.start.x, segment.start.y, 0.0)
      let b = camera.project(segment.end.x, segment.end.y, 0.0)
      draw_line_thick(
        surface,
        round_int(a.x),
        round_int(a.y),
        round_int(b.x),
        round_int(b.y),
        rgba(0, 0, 0, shadow_alpha),
        1,
      )
    }
  }
  let order = grammar_sort_segments(camera, plant)
  for k in 0..<order.length() {
    let segment = plant.segments[order[k]]
    let a = camera.project(segment.start.x, segment.start.y, segment.start.z)
    let b = camera.project(segment.end.x, segment.end.y, segment.end.z)
    let shade = if segment.depth == 0 {
      0.85
    } else {
      let value = 1.0 - segment.depth.to_double() * 0.075
      if value < 0.35 {
        0.35
      } else {
        value
      }
    }
    let color = mix(rgb(45, 31, 24), trunk_color, shade)
    let thickness = round_int(segment.width * size * camera.zoom)
    draw_line_thick(
      surface,
      round_int(a.x),
      round_int(a.y),
      round_int(b.x),
      round_int(b.y),
      color,
      if thickness < 1 {
        1
      } else {
        thickness
      },
    )
  }
  let leaf_order = grammar_sort_leaves(camera, plant)
  for k in 0..<leaf_order.length() {
    let leaf = plant.leaves[leaf_order[k]]
    let p = camera.project(leaf.position.x, leaf.position.y, leaf.position.z)
    let radius = round_int(leaf.size * size * camera.zoom)
    if radius < 1 {
      surface.set_opaque(round_int(p.x), round_int(p.y), leaf_color)
    } else {
      let x = round_int(p.x)
      let y = round_int(p.y)
      let lean = round_int(@math.cos(leaf.angle) * radius.to_double())
      let points = FixedArray::from_array([
        x,
        y - radius,
        x + radius,
        y,
        x + lean,
        y + radius,
        x - radius,
        y,
      ])
      let shade = if leaf.depth % 2 == 0 { 0.85 } else { 1.0 }
      draw_polygon(
        surface,
        points,
        mix(rgb(20, 60, 28), leaf_color, shade),
        true,
      )
    }
  }
}
