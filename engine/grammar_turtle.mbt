///|
/// One deterministic branch module in world space.
pub struct TurtleSegment {
  start : Vec3
  end : Vec3
  width : Double
  depth : Int32
}

///|
/// One deterministic leaf module. `angle` is used only for pixel silhouette.
pub struct TurtleLeaf {
  position : Vec3
  size : Double
  angle : Double
  depth : Int32
}

///|
/// Geometry produced by a 3D turtle. Geometry is independent of wall-clock time;
/// callers choose the derivation step explicitly.
pub struct GrammarPlant {
  segments : Array[TurtleSegment]
  leaves : Array[TurtleLeaf]
  source : String
  derivation_step : Int32
}

///|
priv struct TurtleState {
  mut position : Vec3
  mut forward : Vec3
  mut up : Vec3
  mut right : Vec3
  mut width : Double
  mut depth : Int32
}

///|
fn turtle_rebuild_frame(state : TurtleState) -> Unit {
  state.forward = state.forward.normalize()
  state.right = Vec3::cross(state.up, state.forward).normalize()
  state.up = Vec3::cross(state.forward, state.right).normalize()
}

///|
fn turtle_initial(seed : Int32) -> TurtleState {
  let yaw = (seed & 1023).to_double() * 0.00015132354420475365
  let forward = Vec3::new(@math.sin(yaw) * 0.08, @math.cos(yaw) * 0.08, 1.0).normalize()
  let state : TurtleState = {
    position: Vec3::zero(),
    forward,
    up: Vec3::new(0.0, 1.0, 0.0),
    right: Vec3::new(1.0, 0.0, 0.0),
    width: 1.0,
    depth: 0,
  }
  turtle_rebuild_frame(state)
  state
}

///|
fn turtle_yaw(state : TurtleState, angle : Double) -> Unit {
  let cos_a = @math.cos(angle)
  let sin_a = @math.sin(angle)
  state.forward = Vec3::add(
    Vec3::scale(state.forward, cos_a),
    Vec3::scale(state.right, sin_a),
  ).normalize()
  turtle_rebuild_frame(state)
}

///|
fn turtle_pitch(state : TurtleState, angle : Double) -> Unit {
  let cos_a = @math.cos(angle)
  let sin_a = @math.sin(angle)
  let previous = state.forward
  state.forward = Vec3::add(
    Vec3::scale(previous, cos_a),
    Vec3::scale(state.up, sin_a),
  ).normalize()
  state.up = Vec3::sub(
    Vec3::scale(state.up, cos_a),
    Vec3::scale(previous, sin_a),
  ).normalize()
  turtle_rebuild_frame(state)
}

///|
fn turtle_roll(state : TurtleState, angle : Double) -> Unit {
  state.up = state.up.rotate_axis(state.forward, angle).normalize()
  turtle_rebuild_frame(state)
}

///|
fn turtle_tropism(state : TurtleState, strength : Double) -> Unit {
  if strength <= 0.0 {
    return
  }
  let target = Vec3::new(0.0, 0.0, 1.0)
  state.forward = Vec3::lerp(state.forward, target, strength).normalize()
  turtle_rebuild_frame(state)
}

///|
fn turtle_hash(value : Int32) -> Int32 {
  let mut x = value
  x = (x ^ (x >> 16)) * 0x45d9f3b
  x = (x ^ (x >> 16)) * 0x45d9f3b
  x ^ (x >> 16)
}

///|
/// Interpret a 3D turtle grammar. F/G draw and advance, f advances silently,
/// +/- yaw, ^/& pitch, \\ roll, | turns around, [ ] branch, L emits a leaf.
/// Segment count is hard-capped so hostile grammars cannot exhaust memory.
pub fn interpret_grammar_3d(
  source : String,
  angle_degrees : Double,
  step : Double,
  seed : Int32,
  tropism : Double,
) -> GrammarPlant {
  let angle = angle_degrees * 0.017453292519943295
  let distance = if step <= 0.000001 { 0.000001 } else { step }
  let mut state = turtle_initial(seed)
  let stack : Array[TurtleState] = []
  let segments : Array[TurtleSegment] = []
  let leaves : Array[TurtleLeaf] = []
  let bend = if tropism < 0.0 {
    0.0
  } else if tropism > 0.2 {
    0.2
  } else {
    tropism
  }
  let mut symbol_index = 0
  for ch in source.to_array() {
    let code = ch.to_int()
    if code == 70 || code == 71 {
      if segments.length() >= 4096 {
        break
      }
      let end = Vec3::add(state.position, Vec3::scale(state.forward, distance))
      segments.push({
        start: state.position,
        end,
        width: state.width,
        depth: state.depth,
      })
      state.position = end
      state.width = if state.width * 0.74 < 0.18 {
        0.18
      } else {
        state.width * 0.74
      }
      turtle_tropism(state, bend)
      let hash = turtle_hash(symbol_index + seed * 65599)
      if state.depth >= 2 && hash % 5 == 0 {
        leaves.push({
          position: end,
          size: 0.8 + state.depth.to_double() * 0.18,
          angle: (hash & 1023).to_double() * 0.006135923151542565,
          depth: state.depth,
        })
      }
    } else if code == 102 {
      state.position = Vec3::add(
        state.position,
        Vec3::scale(state.forward, distance),
      )
      turtle_tropism(state, bend)
    } else if code == 43 {
      turtle_yaw(state, angle)
    } else if code == 45 {
      turtle_yaw(state, -angle)
    } else if code == 94 {
      turtle_pitch(state, angle)
    } else if code == 38 {
      turtle_pitch(state, -angle)
    } else if code == 92 {
      turtle_roll(state, angle)
    } else if code == 124 {
      state.forward = Vec3::scale(state.forward, -1.0)
      state.right = Vec3::scale(state.right, -1.0)
    } else if code == 91 {
      stack.push({ ..state, })
      state.depth += 1
      if state.depth > 32 {
        state.depth = 32
      }
    } else if code == 93 {
      match stack.pop() {
        Some(saved) => state = saved
        None => ()
      }
    } else if code == 76 {
      if leaves.length() < 4096 {
        leaves.push({
          position: state.position,
          size: 1.0 + state.depth.to_double() * 0.2,
          angle: (symbol_index & 1023).to_double() * 0.006135923151542565,
          depth: state.depth,
        })
      }
    }
    symbol_index += 1
  }
  { segments, leaves, source, derivation_step: 0, }
}

///|
/// Expand to an explicit derivation step, then interpret. No time or random
/// source is consulted, so the same arguments always produce identical geometry.
pub fn generate_grammar_3d(
  axiom : String,
  rules : FixedArray[(String, String)],
  derivation_step : Int32,
  angle_degrees : Double,
  step : Double,
  seed : Int32,
  tropism : Double,
) -> GrammarPlant {
  let source = lsystem_expand(axiom, rules, derivation_step, 131072)
  let plant = interpret_grammar_3d(source, angle_degrees, step, seed, tropism)
  { ..plant, derivation_step, }
}

///|
pub fn GrammarPlant::segment_count(self : GrammarPlant) -> Int32 {
  self.segments.length()
}

///|
pub fn GrammarPlant::leaf_count(self : GrammarPlant) -> Int32 {
  self.leaves.length()
}

///|
/// Flat SDK layout: x0,y0,z0,x1,y1,z1,width,depth per segment.
pub fn GrammarPlant::segment_data(self : GrammarPlant) -> FixedArray[Double] {
  let output = FixedArray::make(self.segments.length() * 8, 0.0)
  for i in 0..<self.segments.length() {
    let segment = self.segments[i]
    let base = i * 8
    output[base] = segment.start.x
    output[base + 1] = segment.start.y
    output[base + 2] = segment.start.z
    output[base + 3] = segment.end.x
    output[base + 4] = segment.end.y
    output[base + 5] = segment.end.z
    output[base + 6] = segment.width
    output[base + 7] = segment.depth.to_double()
  }
  output
}

///|
/// Flat SDK layout: x,y,z,size,angle,depth per leaf.
pub fn GrammarPlant::leaf_data(self : GrammarPlant) -> FixedArray[Double] {
  let output = FixedArray::make(self.leaves.length() * 6, 0.0)
  for i in 0..<self.leaves.length() {
    let leaf = self.leaves[i]
    let base = i * 6
    output[base] = leaf.position.x
    output[base + 1] = leaf.position.y
    output[base + 2] = leaf.position.z
    output[base + 3] = leaf.size
    output[base + 4] = leaf.angle
    output[base + 5] = leaf.depth.to_double()
  }
  output
}
