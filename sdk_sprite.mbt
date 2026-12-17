///|
/// Handle-based WASM SDK — Sprite2D and Animation pools.
let sdk_sprites : FixedArray[Sprite2D?] = FixedArray::make(SDK_CAP, None)

///|
let sdk_anims : FixedArray[Animation?] = FixedArray::make(SDK_CAP, None)

///|
let sdk_durations : FixedArray[Double] = FixedArray::make(64, 0.1)

///|
fn sdk_sprite_register(s : Sprite2D) -> Int32 {
  let mut i = 0
  while i < SDK_CAP {
    match sdk_sprites[i] {
      None => {
        sdk_sprites[i] = Some(s)
        return i + 1
      }
      Some(_) => i += 1
    }
  }
  0
}

///|
fn sdk_sprite_lookup(handle : Int32) -> Sprite2D? {
  if handle <= 0 || handle > SDK_CAP {
    None
  } else {
    sdk_sprites[handle - 1]
  }
}

///|
fn sdk_anim_register(a : Animation) -> Int32 {
  let mut i = 0
  while i < SDK_CAP {
    match sdk_anims[i] {
      None => {
        sdk_anims[i] = Some(a)
        return i + 1
      }
      Some(_) => i += 1
    }
  }
  0
}

///|
fn sdk_anim_lookup(handle : Int32) -> Animation? {
  if handle <= 0 || handle > SDK_CAP {
    None
  } else {
    sdk_anims[handle - 1]
  }
}

///|
#export_name("pf_sprite_new")
pub fn sdk_sprite_new(width : Int32, height : Int32) -> Int32 {
  if width <= 0 || height <= 0 {
    return 0
  }
  sdk_sprite_register(Sprite2D::new(width, height))
}

///|
#export_name("pf_sprite_from_surface")
pub fn sdk_sprite_from_surface(surface_handle : Int32) -> Int32 {
  match sdk_surface_lookup(surface_handle) {
    Some(s) => sdk_sprite_register(Sprite2D::from_surface(s))
    None => 0
  }
}

///|
#export_name("pf_sprite_destroy")
pub fn sdk_sprite_destroy(handle : Int32) -> Unit {
  if handle > 0 && handle <= SDK_CAP {
    sdk_sprites[handle - 1] = None
  }
}

///|
#export_name("pf_sprite_width")
pub fn sdk_sprite_width(handle : Int32) -> Int32 {
  match sdk_sprite_lookup(handle) {
    Some(s) => s.width
    None => 0
  }
}

///|
#export_name("pf_sprite_height")
pub fn sdk_sprite_height(handle : Int32) -> Int32 {
  match sdk_sprite_lookup(handle) {
    Some(s) => s.height
    None => 0
  }
}

///|
/// Pointer to the sprite's raw 0xAABBGGRR pixel words (Int32Array on the JS side).
#export_name("pf_sprite_pixels")
pub fn sdk_sprite_pixels(handle : Int32) -> FixedArray[Int32] {
  match sdk_sprite_lookup(handle) {
    Some(s) => s.pixels
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_sprite_set_pixel")
pub fn sdk_sprite_set_pixel(
  handle : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  match sdk_sprite_lookup(handle) {
    Some(s) => s.set(x, y, color)
    None => ()
  }
}

///|
#export_name("pf_sprite_get_pixel")
pub fn sdk_sprite_get_pixel(handle : Int32, x : Int32, y : Int32) -> Int32 {
  match sdk_sprite_lookup(handle) {
    Some(s) => s.get(x, y)
    None => 0
  }
}

///|
#export_name("pf_sprite_draw")
pub fn sdk_sprite_draw(
  surface_handle : Int32,
  sprite_handle : Int32,
  x : Int32,
  y : Int32,
  scale : Int32,
  flip_x : Int32,
  flip_y : Int32,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_sprite_lookup(sprite_handle)) {
    (Some(surf), Some(sp)) =>
      draw_sprite(surf, sp, x, y, scale, flip_x != 0, flip_y != 0)
    _ => ()
  }
}

///|
/// Cut one frame out of a sprite sheet (row-major grid of frame_width x frame_height
/// cells) into a new sprite handle. Returns 0 for invalid indices.
#export_name("pf_sprite_sheet_frame")
pub fn sdk_sprite_sheet_frame(
  sheet_handle : Int32,
  index : Int32,
  frame_width : Int32,
  frame_height : Int32,
) -> Int32 {
  match sdk_sprite_lookup(sheet_handle) {
    Some(sheet) => {
      if frame_width <= 0 ||
        frame_height <= 0 ||
        sheet.width % frame_width != 0 ||
        sheet.height % frame_height != 0 {
        return 0
      }
      let cols = sheet.width / frame_width
      let rows = sheet.height / frame_height
      if index < 0 || index >= cols * rows {
        return 0
      }
      let cx = index % cols
      let cy = index / cols
      let out = Sprite2D::new(frame_width, frame_height)
      for y in 0..<frame_height {
        for x in 0..<frame_width {
          out.set(x, y, sheet.get(cx * frame_width + x, cy * frame_height + y))
        }
      }
      sdk_sprite_register(out)
    }
    None => 0
  }
}

///|
/// Scratch buffer (up to 64 doubles) where JS writes frame durations before
/// calling `pf_anim_new` / `pf_clip_new`.
#export_name("pf_anim_durations")
pub fn sdk_anim_durations() -> FixedArray[Double] {
  sdk_durations
}

///|
/// Create an Animation from the first `count` durations in the scratch buffer.
#export_name("pf_anim_new")
pub fn sdk_anim_new(count : Int32, loop_mode : Int32) -> Int32 {
  if count <= 0 || count > 64 {
    return 0
  }
  let durs = FixedArray::make(count, 0.1)
  for i in 0..<count {
    let d = sdk_durations[i]
    if d <= 0.0 {
      return 0
    }
    durs[i] = d
  }
  sdk_anim_register(Animation::new(durs, loop_mode))
}

///|
/// Convenience: equal frame durations at a given fps.
#export_name("pf_anim_new_equal")
pub fn sdk_anim_new_equal(
  frame_count : Int32,
  fps : Double,
  loop_mode : Int32,
) -> Int32 {
  if frame_count <= 0 || fps <= 0.0 {
    return 0
  }
  let durs = FixedArray::make(frame_count, 1.0 / fps)
  sdk_anim_register(Animation::new(durs, loop_mode))
}

///|
#export_name("pf_anim_destroy")
pub fn sdk_anim_destroy(handle : Int32) -> Unit {
  if handle > 0 && handle <= SDK_CAP {
    sdk_anims[handle - 1] = None
  }
}

///|
#export_name("pf_anim_frame_count")
pub fn sdk_anim_frame_count(handle : Int32) -> Int32 {
  match sdk_anim_lookup(handle) {
    Some(a) => a.frame_count()
    None => 0
  }
}

///|
#export_name("pf_anim_total_duration")
pub fn sdk_anim_total_duration(handle : Int32) -> Double {
  match sdk_anim_lookup(handle) {
    Some(a) => a.total_duration()
    None => 0.0
  }
}

///|
#export_name("pf_anim_index")
pub fn sdk_anim_index(handle : Int32) -> Int32 {
  match sdk_anim_lookup(handle) {
    Some(a) => a.index
    None => 0
  }
}

///|
#export_name("pf_anim_frame_time")
pub fn sdk_anim_frame_time(handle : Int32) -> Double {
  match sdk_anim_lookup(handle) {
    Some(a) => a.frame_time
    None => 0.0
  }
}

///|
#export_name("pf_anim_playing")
pub fn sdk_anim_playing(handle : Int32) -> Int32 {
  match sdk_anim_lookup(handle) {
    Some(a) => if a.playing { 1 } else { 0 }
    None => 0
  }
}

///|
#export_name("pf_anim_done")
pub fn sdk_anim_done(handle : Int32) -> Int32 {
  match sdk_anim_lookup(handle) {
    Some(a) => if a.done { 1 } else { 0 }
    None => 0
  }
}

///|
#export_name("pf_anim_loop_mode")
pub fn sdk_anim_loop_mode(handle : Int32) -> Int32 {
  match sdk_anim_lookup(handle) {
    Some(a) => a.loop_mode
    None => -1
  }
}

///|
#export_name("pf_anim_advance")
pub fn sdk_anim_advance(handle : Int32, dt : Double) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.advance(dt)
    None => ()
  }
}

///|
#export_name("pf_anim_play")
pub fn sdk_anim_play(handle : Int32) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.play()
    None => ()
  }
}

///|
#export_name("pf_anim_pause")
pub fn sdk_anim_pause(handle : Int32) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.pause()
    None => ()
  }
}

///|
#export_name("pf_anim_reset")
pub fn sdk_anim_reset(handle : Int32) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.reset()
    None => ()
  }
}

///|
#export_name("pf_anim_step")
pub fn sdk_anim_step(handle : Int32, delta : Int32) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.step(delta)
    None => ()
  }
}

///|
#export_name("pf_anim_set_speed")
pub fn sdk_anim_set_speed(handle : Int32, speed : Double) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.set_speed(speed)
    None => ()
  }
}

///|
#export_name("pf_anim_set_loop_mode")
pub fn sdk_anim_set_loop_mode(handle : Int32, mode : Int32) -> Unit {
  match sdk_anim_lookup(handle) {
    Some(a) => a.set_loop_mode(mode)
    None => ()
  }
}

///|
#export_name("pf_anim_index_at")
pub fn sdk_anim_index_at(handle : Int32, time : Double) -> Int32 {
  match sdk_anim_lookup(handle) {
    Some(a) => frame_at(time, a.durations, a.loop_mode)
    None => 0
  }
}
