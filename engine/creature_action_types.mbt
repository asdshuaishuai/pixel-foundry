///|
/// Deterministic creature actions. Actions are separate from looping clips:
/// integer ticks, sparse bone/root keys, one contact event and a short freeze.
pub const CREATURE_ACTION_EASE_LINE : Int32 = 0

///|
pub const CREATURE_ACTION_EASE_IN : Int32 = 1

///|
pub const CREATURE_ACTION_EASE_OUT : Int32 = 2

///|
pub const CREATURE_ACTION_EASE_SNAP : Int32 = 3

///|
pub const CREATURE_ACTION_VFX_NONE : Int32 = 0

///|
pub const CREATURE_ACTION_VFX_DUST : Int32 = 1

///|
pub const CREATURE_ACTION_VFX_SPARK : Int32 = 2

///|
pub const CREATURE_ACTION_VFX_DEBRIS : Int32 = 3

///|
pub const CREATURE_ACTION_VFX_IMPACT : Int32 = 4

///|
pub const CREATURE_ACTION_VFX_WATER : Int32 = 5

///|
pub struct CreatureActionKey {
  tick : Int32
  bone : Int32
  channel : Int32
  value : Double
  ease : Int32
}

///|
pub fn CreatureActionKey::make(
  tick : Int32,
  bone : Int32,
  channel : Int32,
  value : Double,
  ease : Int32,
) -> CreatureActionKey {
  { tick, bone, channel, value, ease }
}

///|
pub struct CreatureRootKey {
  tick : Int32
  x : Double
  y : Double
  z : Double
  ease : Int32
}

///|
pub fn CreatureRootKey::make(
  tick : Int32,
  x : Double,
  y : Double,
  z : Double,
  ease : Int32,
) -> CreatureRootKey {
  { tick, x, y, z, ease }
}

///|
/// Target reaction sampled from the same raw action clock.
pub struct CreatureTargetSample {
  age : Int32
  push : Double
  angle : Double
  flash : Double
  shiver : Int32
}

///|
/// One authored performance. `contact_tick` is the snap/hit frame and
/// `freeze_ticks` includes the contact drawing itself.
pub struct CreatureAction {
  name : String
  creature : Int32
  ticks : Int32
  contact_tick : Int32
  freeze_ticks : Int32
  keys : FixedArray[CreatureActionKey]
  roots : FixedArray[CreatureRootKey]
  vfx_kind : Int32
  seed : Int32
  anchor_bone : Int32
  anchor_t : Double
  anchor_side : Double
  vfx_material : Int32
  light_material : Int32
}

///|
pub fn CreatureAction::make(
  name : String,
  creature : Int32,
  ticks : Int32,
  contact_tick : Int32,
  freeze_ticks : Int32,
  keys : FixedArray[CreatureActionKey],
  roots : FixedArray[CreatureRootKey],
  vfx_kind : Int32,
  seed : Int32,
  anchor_bone : Int32,
  anchor_t : Double,
  anchor_side : Double,
  vfx_material : Int32,
  light_material : Int32,
) -> CreatureAction {
  {
    name,
    creature,
    ticks,
    contact_tick,
    freeze_ticks,
    keys,
    roots,
    vfx_kind,
    seed,
    anchor_bone,
    anchor_t,
    anchor_side,
    vfx_material,
    light_material,
  }
}
