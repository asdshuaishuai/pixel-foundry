///|
fn dsl_render_entities_2d(scene : DslScene, time : Double) -> Unit {
  for i in 0..<scene.entities.length() {
    let e = scene.entities[i]
    match e.sprite_frames {
      Some(frames) => {
        if frames.length() == 0 {
          continue
        }
        let fi = dsl_entity_frame_index(e, time)
        let sp = frames[fi]
        let tick = @math.floor(time * 60.0)
        let sx = round_int(dsl_eval(e.x, time, tick))
        let sy = round_int(dsl_eval(e.y, time, tick))
        let mut sc = round_int(dsl_eval(e.scale, time, tick))
        if sc < 1 {
          sc = 1
        }
        if e.outlined {
          if surface_alias(scene.surface, scene.scratch) {
            draw_sprite(scene.surface, sp, sx, sy, sc, e.flip_x, false)
          } else {
            let bounds = sprite_bounds(sp, sx, sy, sc)
            outline_composite(
              scene.surface,
              scene.scratch,
              bounds,
              e.outline_color,
              fn(s) { draw_sprite(s, sp, sx, sy, sc, e.flip_x, false) },
            )
          }
        } else {
          draw_sprite(scene.surface, sp, sx, sy, sc, e.flip_x, false)
        }
      }
      None => ()
    }
  }
}

///|
fn dsl_update_camera(scene : DslScene, time : Double) -> Unit {
  let tick = @math.floor(time * 60.0)
  let cam = scene.camera
  scene.camera_state.set_origin(
    dsl_eval(cam.origin_x, time, tick),
    dsl_eval(cam.origin_y, time, tick),
  )
  scene.camera_state.set_orbit(
    dsl_eval(cam.yaw, time, tick),
    dsl_eval(cam.elevation, time, tick),
  )
  scene.camera_state.set_zoom(dsl_eval(cam.zoom, time, tick))
  scene.camera_state.set_target(
    dsl_eval(cam.target_x, time, tick),
    dsl_eval(cam.target_y, time, tick),
  )
}

///|
fn dsl_render_entities_stage(scene : DslScene, time : Double) -> Unit {
  let tick = @math.floor(time * 60.0)
  match scene.stage {
    Some(stage) => {
      for i in 0..<scene.entities.length() {
        let e = scene.entities[i]
        if e.stage_index < 0 {
          continue
        }
        let idx = e.stage_index
        if e.physics_ball >= 0 {
          match scene.physics {
            Some(ph) => {
              let b = ph.world.balls[e.physics_ball]
              stage.set_pos(idx, b.x, b.y, b.z - b.r * 0.85)
            }
            None =>
              stage.set_pos(
                idx,
                dsl_eval(e.x, time, tick),
                dsl_eval(e.y, time, tick),
                dsl_eval(e.z, time, tick),
              )
          }
        } else {
          stage.set_pos(
            idx,
            dsl_eval(e.x, time, tick),
            dsl_eval(e.y, time, tick),
            dsl_eval(e.z, time, tick),
          )
        }
        stage.set_yaw(idx, dsl_eval(e.yaw, time, tick))
        stage.set_pitch_roll(
          idx,
          dsl_eval(e.pitch, time, tick),
          dsl_eval(e.roll, time, tick),
        )
        let mut sc = round_int(dsl_eval(e.scale, time, tick))
        if sc < 1 {
          sc = 1
        }
        stage.set_scale(idx, sc, dsl_eval(e.spacing, time, tick))
        stage.set_sway(
          idx,
          dsl_eval(e.sway_x, time, tick),
          dsl_eval(e.sway_phase, time, tick),
        )
        let mut sr = dsl_eval(e.shadow, time, tick)
        if sr < 0.0 {
          sr = 0.0
        }
        let sa = @math.floor(dsl_eval(e.shadow_alpha, time, tick) + 0.5).to_int()
        stage.set_shadow(
          idx,
          sr,
          if sa < 0 {
            0
          } else if sa > 255 {
            255
          } else {
            sa
          },
        )
        stage.set_sort_bias(idx, dsl_eval(e.sort_bias, time, tick))
        match e.rig_yaws {
          Some(yaws) =>
            for pi in 0..<yaws.length() {
              stage.set_rig_part_yaw(idx, pi, dsl_eval(yaws[pi], time, tick))
            }
          None => ()
        }
      }
      render_stage(
        scene.surface,
        scene.scratch,
        stage,
        scene.camera_state,
        time,
        scene.outline_color,
      )
    }
    None => ()
  }
}
