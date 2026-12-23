///|
/// A named event attached to one frame of an animation track. When playback
/// enters that frame, `Timeline` queues a `TriggeredEvent` and invokes every
/// registered callback with `(track_name, event_name, value)`.
pub struct FrameEvent {
  frame : Int32
  name : String
  value : Int32
}

///|
pub fn FrameEvent::new(
  frame : Int32,
  name : String,
  value : Int32,
) -> FrameEvent {
  { frame, name, value, }
}

///|
/// An event that fired during `Timeline::advance`, in chronological order.
pub struct TriggeredEvent {
  track : String
  name : String
  value : Int32
  frame : Int32
}

///|
/// One stateful animation track: variable frame durations, loop/once/pingpong,
/// speed, and frame events. Mirrors `Animation` but adds event delivery.
pub struct AnimTrack {
  name : String
  durations : FixedArray[Double]
  loop_mode : Int32
  events : FixedArray[FrameEvent]
  mut index : Int32
  mut frame_time : Double
  mut direction : Int32
  mut playing : Bool
  mut done : Bool
  mut speed : Double
}

///|
pub fn AnimTrack::new(
  name : String,
  durations : FixedArray[Double],
  loop_mode : Int32,
  events : FixedArray[FrameEvent],
) -> AnimTrack {
  {
    name,
    durations,
    loop_mode,
    events,
    index: 0,
    frame_time: 0.0,
    direction: 1,
    playing: true,
    done: false,
    speed: 1.0,
  }
}

///|
pub fn AnimTrack::play(self : AnimTrack) -> Unit {
  if self.done {
    self.index = 0
    self.frame_time = 0.0
    self.direction = 1
    self.done = false
  }
  self.playing = true
}

///|
pub fn AnimTrack::pause(self : AnimTrack) -> Unit {
  self.playing = false
}

///|
pub fn AnimTrack::reset(self : AnimTrack) -> Unit {
  self.index = 0
  self.frame_time = 0.0
  self.direction = 1
  self.done = false
}

///|
pub fn AnimTrack::set_speed(self : AnimTrack, speed : Double) -> Unit {
  if speed < 0.0 {
    self.speed = 0.0
  } else {
    self.speed = speed
  }
}

///|
/// Multi-track timeline: add tracks, advance them together (global speed x
/// per-track speed), receive frame events as a queue and/or callbacks.
pub struct Timeline {
  tracks : Array[AnimTrack]
  callbacks : Array[(String, String, Int32) -> Unit]
  events : Array[TriggeredEvent]
  mut speed : Double
  mut playing : Bool
}

///|
pub fn Timeline::new() -> Timeline {
  { tracks: [], callbacks: [], events: [], speed: 1.0, playing: true, }
}

///|
pub fn Timeline::add_track(self : Timeline, track : AnimTrack) -> Int32 {
  self.tracks.push(track)
  (self.tracks.length() - 1).to_int()
}

///|
pub fn Timeline::track_count(self : Timeline) -> Int32 {
  self.tracks.length()
}

///|
pub fn Timeline::index(self : Timeline, track_index : Int32) -> Int32 {
  self.tracks[track_index].index
}

///|
pub fn Timeline::frame_time(self : Timeline, track_index : Int32) -> Double {
  self.tracks[track_index].frame_time
}

///|
pub fn Timeline::play(self : Timeline) -> Unit {
  self.playing = true
  for i in 0..<self.tracks.length() {
    self.tracks[i].play()
  }
}

///|
pub fn Timeline::pause(self : Timeline) -> Unit {
  self.playing = false
  for i in 0..<self.tracks.length() {
    self.tracks[i].pause()
  }
}

///|
pub fn Timeline::reset(self : Timeline) -> Unit {
  for i in 0..<self.tracks.length() {
    self.tracks[i].reset()
  }
  self.events.clear()
}

///|
pub fn Timeline::set_speed(self : Timeline, speed : Double) -> Unit {
  if speed < 0.0 {
    self.speed = 0.0
  } else {
    self.speed = speed
  }
}

///|
pub fn Timeline::set_track_speed(
  self : Timeline,
  track_index : Int32,
  speed : Double,
) -> Unit {
  self.tracks[track_index].set_speed(speed)
}

///|
pub fn Timeline::on_event(
  self : Timeline,
  callback : (String, String, Int32) -> Unit,
) -> Unit {
  self.callbacks.push(callback)
}

///|
/// Drain the queued events triggered since the last call (oldest first).
pub fn Timeline::take_events(self : Timeline) -> Array[TriggeredEvent] {
  let out : Array[TriggeredEvent] = []
  for i in 0..<self.events.length() {
    out.push(self.events[i])
  }
  self.events.clear()
  out
}

///|
fn timeline_emit_event(
  tl : Timeline,
  track : AnimTrack,
  ev : FrameEvent,
) -> Unit {
  tl.events.push({
    track: track.name,
    name: ev.name,
    value: ev.value,
    frame: track.index,
  })
  for i in 0..<tl.callbacks.length() {
    tl.callbacks[i](track.name, ev.name, ev.value)
  }
}

///|
fn timeline_fire_frame(tl : Timeline, track : AnimTrack) -> Unit {
  for i in 0..<track.events.length() {
    let ev = track.events[i]
    if ev.frame == track.index {
      timeline_emit_event(tl, track, ev)
    }
  }
}

///|
fn timeline_advance_track(
  track : AnimTrack,
  elapsed : Double,
  tl : Timeline,
) -> Unit {
  if !track.playing || elapsed <= 0.0 {
    return
  }
  let n = track.durations.length()
  if n == 0 {
    return
  }
  let mut remaining = elapsed * track.speed
  if remaining <= 0.0 {
    return
  }
  let eps = 0.000000001
  let mut steps = 0
  while remaining > 0.0 && steps < 100000 {
    steps += 1
    let cur = track.durations[track.index]
    let left = cur - track.frame_time
    if remaining < left - eps {
      track.frame_time += remaining
      return
    }
    remaining = remaining - left
    if remaining < 0.0 {
      remaining = 0.0
    }
    track.frame_time = 0.0
    if track.loop_mode == LOOP_ONCE {
      if track.index < n - 1 {
        track.index += 1
        timeline_fire_frame(tl, track)
      } else {
        track.frame_time = cur
        track.playing = false
        track.done = true
        return
      }
    } else if track.loop_mode == LOOP_PINGPONG {
      if n == 1 {
        timeline_fire_frame(tl, track)
        return
      }
      let mut next = track.index + track.direction
      if next < 0 || next >= n {
        track.direction = -track.direction
        next = track.index + track.direction
      }
      track.index = next
      timeline_fire_frame(tl, track)
    } else {
      let next = if track.index + 1 >= n { 0 } else { track.index + 1 }
      track.index = next
      timeline_fire_frame(tl, track)
      if n == 1 {
        return
      }
    }
  }
}

///|
/// Advance every track by `dt` seconds. Events fire only when a track crosses
/// into a frame boundary (including loop wrap / pingpong bounce), in order.
pub fn Timeline::advance(self : Timeline, dt : Double) -> Unit {
  if !self.playing || dt <= 0.0 {
    return
  }
  let elapsed = dt * self.speed
  if elapsed <= 0.0 {
    return
  }
  for i in 0..<self.tracks.length() {
    timeline_advance_track(self.tracks[i], elapsed, self)
  }
}

///|
/// Straight-alpha crossfade between two packed colours. Alpha is interpolated
/// linearly while RGB is weighted by alpha so transparent pixels do not bleed
/// black into the result.
pub fn blend_rgba_linear(a : Int32, b : Int32, t : Double) -> Int32 {
  let k = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
  let aa = alpha_of(a).to_double() / 255.0
  let ba = alpha_of(b).to_double() / 255.0
  let wa = aa * (1.0 - k)
  let wb = ba * k
  let total = wa + wb
  if total <= 0.000001 {
    return TRANSPARENT
  }
  let r = round_int(
    (red_of(a).to_double() * wa + red_of(b).to_double() * wb) / total,
  )
  let g = round_int(
    (green_of(a).to_double() * wa + green_of(b).to_double() * wb) / total,
  )
  let bl = round_int(
    (blue_of(a).to_double() * wa + blue_of(b).to_double() * wb) / total,
  )
  rgba(r, g, bl, round_int(total * 255.0))
}

///|
/// Crossfade two same-sized sprites into preallocated `out` (weight 0 => a,
/// 1 => b). No allocation: safe for per-frame rendering loops. `out` must match
/// `a`'s dimensions; mismatched a/b dimensions fall back to copying `a`.
pub fn blend_sprites_into(
  out : Sprite2D,
  a : Sprite2D,
  b : Sprite2D,
  weight : Double,
) -> Unit {
  if out.width != a.width || out.height != a.height {
    return
  }
  if a.width != b.width || a.height != b.height {
    for i in 0..<a.pixels.length() {
      out.pixels[i] = a.pixels[i]
    }
    return
  }
  for i in 0..<a.pixels.length() {
    out.pixels[i] = blend_rgba_linear(a.pixels[i], b.pixels[i], weight)
  }
}

///|
/// Crossfade two same-sized sprites into a new sprite (weight 0 => a, 1 => b).
/// Mismatched dimensions fall back to a copy of `a`.
pub fn blend_sprites(a : Sprite2D, b : Sprite2D, weight : Double) -> Sprite2D {
  let out = Sprite2D::new(a.width, a.height)
  blend_sprites_into(out, a, b, weight)
  out
}

///|
/// Crossfade two compatible slice stacks voxel-by-voxel into a new stack
/// (lighting/emissive maps are not carried over). Mismatched dimensions or slice
/// counts fall back to a copy of `a.data`.
pub fn blend_stacks(
  a : SliceStack,
  b : SliceStack,
  weight : Double,
) -> SliceStack {
  let out = SliceStack::new(a.width, a.height, a.count)
  if a.width != b.width || a.height != b.height || a.count != b.count {
    for i in 0..<a.data.length() {
      out.data[i] = a.data[i]
    }
    return out
  }
  for i in 0..<a.data.length() {
    out.data[i] = blend_rgba_linear(a.data[i], b.data[i], weight)
  }
  out
}
