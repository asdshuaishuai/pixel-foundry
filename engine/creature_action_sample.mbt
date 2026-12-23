///|
/// Pure fixed-tick action sampler. Pose and effect time stop through the hit
/// freeze while shake keeps moving, so arbitrary seeks replay the same drawing.
pub const CREATURE_ACTION_PHASE_ANTICIPATION : Int32 = 0

///|
pub const CREATURE_ACTION_PHASE_STRIKE : Int32 = 1

///|
pub const CREATURE_ACTION_PHASE_FREEZE : Int32 = 2

///|
pub const CREATURE_ACTION_PHASE_RECOVERY : Int32 = 3

///|
pub struct CreatureActionSample {
  raw_tick : Int32
  pose_tick : Int32
  fx_tick : Int32
  freeze_remaining : Int32
  phase : Int32
  flash : Double
  shake_x : Double
  shake_y : Double
  target : CreatureTargetSample
  pose : CreaturePose
}

///|
fn creature_action_ease(value : Double, ease : Int32) -> Double {
  if ease == CREATURE_ACTION_EASE_IN {
    value * value
  } else if ease == CREATURE_ACTION_EASE_OUT {
    1.0 - (1.0 - value) * (1.0 - value)
  } else if ease == CREATURE_ACTION_EASE_SNAP {
    if value < 1.0 { 0.0 } else { 1.0 }
  } else {
    value * value * (3.0 - 2.0 * value)
  }
}

///|
fn creature_action_key_value(
  keys : FixedArray[CreatureActionKey],
  tick : Int32,
  bone : Int32,
  channel : Int32,
) -> Double {
  let mut result = 0.0
  for i in 0..<keys.length() {
    let key = keys[i]
    if key.bone != bone || key.channel != channel {
      continue
    }
    if tick < key.tick {
      let mut previous = -1
      let mut j = i - 1
      while j >= 0 {
        if keys[j].bone == bone && keys[j].channel == channel {
          previous = j
          break
        }
        j -= 1
      }
      if previous < 0 {
        result = key.value
      } else if key.ease == CREATURE_ACTION_EASE_SNAP {
        result = keys[previous].value
      } else {
        let before = keys[previous]
        let span = (key.tick - before.tick).to_double()
        let u = if span > 0.0 {
          (tick - before.tick).to_double() / span
        } else {
          1.0
        }
        result = before.value +
          (key.value - before.value) * creature_action_ease(u, key.ease)
      }
      return result
    }
    result = key.value
  }
  result
}

///|
fn creature_action_root_value(
  roots : FixedArray[CreatureRootKey],
  tick : Int32,
) -> (Double, Double, Double) {
  if roots.length() == 0 {
    return (0.0, 0.0, 0.0)
  }
  let mut result = roots[0]
  for i in 1..<roots.length() {
    let key = roots[i]
    if tick < key.tick {
      let before = roots[i - 1]
      let span = (key.tick - before.tick).to_double()
      let u = if span > 0.0 {
        (tick - before.tick).to_double() / span
      } else {
        1.0
      }
      let eased = creature_action_ease(u, key.ease)
      return (
        before.x + (key.x - before.x) * eased,
        before.y + (key.y - before.y) * eased,
        before.z + (key.z - before.z) * eased,
      )
    }
    result = key
  }
  (result.x, result.y, result.z)
}

///|
/// Wrap an arbitrary tick into the action loop.
pub fn creature_action_tick(action : CreatureAction, tick : Int32) -> Int32 {
  if action.ticks <= 0 {
    0
  } else {
    ((tick % action.ticks) + action.ticks) % action.ticks
  }
}

///|
pub fn creature_action_sample(
  creature : Creature,
  action : CreatureAction,
  tick : Int32,
) -> CreatureActionSample {
  let raw = creature_action_tick(action, tick)
  let contact = action.contact_tick
  let freeze = if action.freeze_ticks < 0 { 0 } else { action.freeze_ticks }
  let frozen = raw >= contact && raw <= contact + freeze
  let pose_tick = if frozen {
    contact
  } else if raw > contact + freeze {
    raw - freeze
  } else {
    raw
  }
  let count = creature.bones.length()
  let angle_off = FixedArray::make(count, 0.0)
  let gain_off = FixedArray::make(count, 0.0)
  for i in 0..<count {
    angle_off[i] = creature_action_key_value(
      action.keys, pose_tick, i, CREATURE_CHANNEL_ANGLE,
    )
    gain_off[i] = creature_action_key_value(
      action.keys, pose_tick, i, CREATURE_CHANNEL_GAIN,
    )
  }
  let (root_x, root_y, root_z) = creature_action_root_value(action.roots, pose_tick)
  let age = raw - contact
  let mut flash = 0.0
  let mut shake_x = 0.0
  let mut shake_y = 0.0
  if age >= 0 && age <= freeze + 10 {
    let decay = @math.exp(-age.to_double() / 7.0)
    let frame = age.to_double()
    shake_x = @math.sin(frame * 2.4) * 1.8 * decay
    shake_y = @math.cos(frame * 3.7) * 1.1 * decay
    if age < 3 {
      flash = 1.0 - age.to_double() / 3.0
    }
  }
  let target_age = pose_tick - contact
  let mut target_push = 0.0
  let mut target_angle = 0.0
  let mut target_flash = 0.0
  let mut target_shiver = 0
  if target_age >= 0 && target_age < 18 {
    let decay = @math.exp(-target_age.to_double() / 8.0)
    target_push = 3.2 * decay
    target_angle = 0.30 * decay * @math.sin(target_age.to_double() * 0.85)
    if target_age < 3 {
      target_flash = 1.0 - target_age.to_double() / 3.0
    }
    if target_age < 4 {
      target_shiver = if target_age % 2 == 0 { 1 } else { -1 }
    }
  }
  let phase = if raw < contact - 4 {
    CREATURE_ACTION_PHASE_ANTICIPATION
  } else if raw < contact {
    CREATURE_ACTION_PHASE_STRIKE
  } else if frozen {
    CREATURE_ACTION_PHASE_FREEZE
  } else {
    CREATURE_ACTION_PHASE_RECOVERY
  }
  let pose = creature.pose_with_offsets(
    0,
    0.0,
    angle_off,
    gain_off,
    root_x + shake_x,
    root_y + shake_y,
    root_z,
  )
  {
    raw_tick: raw,
    pose_tick,
    fx_tick: pose_tick,
    freeze_remaining: if frozen { contact + freeze - raw + 1 } else { 0 },
    phase,
    flash,
    shake_x,
    shake_y,
    target: {
      age: target_age,
      push: target_push,
      angle: target_angle,
      flash: target_flash,
      shiver: target_shiver,
    },
    pose,
  }
}
