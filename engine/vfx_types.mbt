///|
/// VFX Foundry: a compiled, palette-local registry of procedural effects.
/// Every frame is a pure function of effect id, canonical tick and seed.
pub const VFX_WIDTH : Int32 = 160

///|
pub const VFX_HEIGHT : Int32 = 120

///|
pub const VFX_FPS : Int32 = 30

///|
pub struct VfxEvent {
  name : String
  time_ms : Int32
}

///|
pub fn VfxEvent::make(name : String, time_ms : Int32) -> VfxEvent {
  { name, time_ms }
}

///|
/// Stable registry entry. `kind` selects the procedural family and `variant`
/// selects the authored preset inside that family.
pub struct VfxEffect {
  id : Int32
  kind : Int32
  variant : Int32
  name : String
  category : String
  duration_ms : Int32
  fps : Int32
  looping : Bool
  source_width : Int32
  source_height : Int32
}

///|
pub fn VfxEffect::make(
  id : Int32,
  kind : Int32,
  variant : Int32,
  name : String,
  category : String,
  duration_ms : Int32,
  fps : Int32,
  looping : Bool,
  source_width : Int32,
  source_height : Int32,
) -> VfxEffect {
  {
    id,
    kind,
    variant,
    name,
    category,
    duration_ms,
    fps,
    looping,
    source_width,
    source_height,
  }
}

///|
/// One rendered VFX frame. The field is pooled and valid until the next render.
pub struct VfxFrame {
  field : CreatureField
  effect : VfxEffect
  tick : Int32
  seed : Int32
}

///|
/// Three canonical timeline samples: start, an active mid-point, and the loop/end boundary.
/// The mid-point is a sampling marker, not a measured visual peak or hit frame.
pub fn vfx_events(effect : VfxEffect) -> FixedArray[VfxEvent] {
  let mid = if effect.looping {
    effect.duration_ms / 2
  } else {
    (effect.duration_ms.to_double() * 0.38).to_int()
  }
  FixedArray::from_array([
    VfxEvent::make(if effect.looping { "loop" } else { "release" }, 0),
    VfxEvent::make(if effect.looping { "mid" } else { "active" }, mid),
    VfxEvent::make(if effect.looping { "wrap" } else { "end" }, effect.duration_ms),
  ])
}
