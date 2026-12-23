///|
/// Clips and forward kinematics: a loop phase picks harmonic keys for every
/// bone, the tree carries each joint along its parent's rotated frame, and
/// blinks flatten eyes through the radius gain.

///|
/// Loop length in seconds.
pub fn CreatureClip::loop_seconds(self : CreatureClip) -> Double {
  if self.duration > 0.0 {
    self.duration
  } else {
    self.frames.to_double() / 12.0
  }
}

///|
/// Loop phase (0..1) of a wall-clock time in milliseconds.
pub fn CreatureClip::phase_at(self : CreatureClip, time_ms : Double) -> Double {
  if !time_ms.is_finite() || time_ms <= 0.0 {
    0.0
  } else {
    creature_loop_phase(time_ms / 1000.0 / self.loop_seconds())
  }
}

///|
pub fn Creature::bone_count(self : Creature) -> Int32 {
  self.bones.length()
}

///|
pub fn Creature::clip_count(self : Creature) -> Int32 {
  self.clips.length()
}

///|
pub fn Creature::clip_frames(self : Creature, clip : Int32) -> Int32 {
  if clip < 0 || clip >= self.clips.length() {
    1
  } else {
    self.clips[clip].frames
  }
}

///|
/// Wrap a loop phase into [0, 1); non-finite input maps to the rest pose.
fn creature_loop_phase(phase : Double) -> Double {
  if !phase.is_finite() {
    0.0
  } else {
    phase - @math.floor(phase)
  }
}

///|
/// Solve the bone tree for one loop phase. Angles accumulate down the tree so
/// a leaning torso carries its head and arms; gains scale bone radii (blinks,
/// breathing, squash and stretch).
pub fn Creature::pose(
  self : Creature,
  clip : Int32,
  phase : Double,
) -> CreaturePose {
  let count = self.bones.length()
  let angle_off = FixedArray::make(count, 0.0)
  let gain_off = FixedArray::make(count, 0.0)
  self.pose_with_offsets(clip, phase, angle_off, gain_off, 0.0, 0.0, 0.0)
}

///|
/// Solve the bone tree with caller-supplied angle/gain offsets and root motion.
/// Actions use this seam so a contact pose can be sampled without a second FK
/// implementation; ordinary clips pass zero offsets and keep their old output.
pub fn Creature::pose_with_offsets(
  self : Creature,
  clip : Int32,
  phase : Double,
  angle_off : FixedArray[Double],
  gain_off : FixedArray[Double],
  root_x : Double,
  root_y : Double,
  root_z : Double,
) -> CreaturePose {
  let count = self.bones.length()
  let cycle = creature_loop_phase(phase)
  let mut bob = 0.0
  let mut sway = 0.0
  let mut blink = 0.0
  if clip >= 0 && clip < self.clips.length() {
    let motion = self.clips[clip]
    let turn = cycle * 6.283185307179586
    bob = motion.bob * @math.sin(turn * motion.bob_rate + motion.bob_phase * 6.283185307179586)
    sway = motion.sway * @math.sin(turn)
    if motion.blink_at >= 0.0 {
      let distance = (creature_loop_phase(cycle - motion.blink_at + 0.5) - 0.5).abs()
      blink = 1.0 - distance / creature_clip_width(motion)
      if blink < 0.0 {
        blink = 0.0
      }
    }
    for key in motion.keys {
      if key.bone < 0 || key.bone >= count {
        continue
      }
      let value = key.amplitude *
        @math.sin(turn * key.rate + key.phase * 6.283185307179586)
      if key.channel == CREATURE_CHANNEL_GAIN {
        gain_off[key.bone] = gain_off[key.bone] + value
      } else {
        angle_off[key.bone] = angle_off[key.bone] + value
      }
    }
  }
  let px = FixedArray::make(count, 0.0)
  let py = FixedArray::make(count, 0.0)
  let pz = FixedArray::make(count, 0.0)
  let angles = FixedArray::make(count, 0.0)
  let gains = FixedArray::make(count, 1.0)
  for i in 0..<count {
    let bone = self.bones[i]
    let has_parent = bone.parent >= 0 && bone.parent < i
    let parent_angle = if has_parent { angles[bone.parent] } else { 0.0 }
    let total = parent_angle + bone.angle + angle_off[i]
    if has_parent {
      let cos_a = @math.cos(parent_angle)
      let sin_a = @math.sin(parent_angle)
      let along = if bone.attached { self.bones[bone.parent].length } else { 0.0 }
      let forward = along + bone.offset_x
      px[i] = px[bone.parent] + cos_a * forward - sin_a * bone.offset_y
      py[i] = py[bone.parent] + sin_a * forward + cos_a * bone.offset_y
      // A child at its parent's tip inherits the tilt the parent built up.
      let tilt = if bone.attached { self.bones[bone.parent].splay } else { 0.0 }
      pz[i] = pz[bone.parent] + tilt + bone.lift
    } else {
      px[i] = self.ground_x + sway + root_x + bone.offset_x
      py[i] = self.ground_y + bob + root_y + bone.offset_y
      pz[i] = root_z + bone.lift
    }
    let mut gain = 1.0 + gain_off[i]
    if creature_pattern(bone) == CREATURE_EYE {
      gain = gain * (1.0 - blink) + 0.28 * blink
    }
    if gain < 0.05 {
      gain = 0.05
    }
    angles[i] = total
    gains[i] = gain
  }
  { x: px, y: py, z: pz, angle: angles, gain: gains, }
}

///|
fn creature_clip_width(clip : CreatureClip) -> Double {
  if clip.blink_width > 0.0001 {
    clip.blink_width
  } else {
    0.02
  }
}
