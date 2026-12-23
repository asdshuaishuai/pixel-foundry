///|
/// Pure, seekable VFX effects. Effects use a 30 fps clock and named events so
/// previews, acceptance tools and future chains can align on release/impact.
pub const CREATURE_EFFECT_WIDTH : Int32 = 160

///|
pub const CREATURE_EFFECT_HEIGHT : Int32 = 120

///|
pub const CREATURE_EFFECT_FPS : Int32 = 30

///|
pub struct CreatureEffectEvent {
  name : String
  time_ms : Int32
}

///|
pub fn CreatureEffectEvent::make(name : String, time_ms : Int32) -> CreatureEffectEvent {
  { name, time_ms }
}

///|
pub struct CreatureEffect {
  kind : Int32
  name : String
  duration_ms : Int32
  fps : Int32
  events : FixedArray[CreatureEffectEvent]
}

///|
pub fn CreatureEffect::make(
  kind : Int32,
  name : String,
  duration_ms : Int32,
  fps : Int32,
  events : FixedArray[CreatureEffectEvent],
) -> CreatureEffect {
  { kind, name, duration_ms, fps, events }
}

///|
/// One rendered pure effect frame.
pub struct CreatureEffectFrame {
  field : CreatureField
  effect : CreatureEffect
  tick : Int32
  seed : Int32
}
