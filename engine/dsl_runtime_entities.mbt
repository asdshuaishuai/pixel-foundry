///|
fn dsl_render_entities_2d(scene : DslScene, time : Double) -> Bool {
  for i in 0..<scene.entities.length() {
    let e = scene.entities[i]
    match e.art {
      Some(art) =>
        if !dsl_render_art_entity(scene, e, art, time) {
          return false
        }
      None => ()
    }
    match e.sprite_frames {
      Some(frames) => {
        if frames.length() == 0 {
          continue
        }
        let fi = dsl_entity_frame_index(e, time)
        let sp = frames[fi]
        let tick = @math.floor(time * 60.0)
        let env = scene.param_env()
        let sx = round_int(dsl_eval_with_env(e.x, time, tick, env))
        let sy = round_int(dsl_eval_with_env(e.y, time, tick, env))
        let mut sc = round_int(dsl_eval_with_env(e.scale, time, tick, env))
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
  true
}

///|
fn dsl_update_camera(scene : DslScene, time : Double) -> Unit {
  let tick = @math.floor(time * 60.0)
  let env = scene.param_env()
  let cam = scene.camera
  scene.camera_state.set_origin(
    dsl_eval_with_env(cam.origin_x, time, tick, env),
    dsl_eval_with_env(cam.origin_y, time, tick, env),
  )
  scene.camera_state.set_orbit(
    dsl_eval_with_env(cam.yaw, time, tick, env),
    dsl_eval_with_env(cam.elevation, time, tick, env),
  )
  scene.camera_state.set_zoom(dsl_eval_with_env(cam.zoom, time, tick, env))
  scene.camera_state.set_target(
    dsl_eval_with_env(cam.target_x, time, tick, env),
    dsl_eval_with_env(cam.target_y, time, tick, env),
  )
}

///|
fn dsl_render_entities_stage(scene : DslScene, time : Double) -> Unit {
  let tick = @math.floor(time * 60.0)
  let env = scene.param_env()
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
                dsl_eval_with_env(e.x, time, tick, env),
                dsl_eval_with_env(e.y, time, tick, env),
                dsl_eval_with_env(e.z, time, tick, env),
              )
          }
        } else {
          stage.set_pos(
            idx,
            dsl_eval_with_env(e.x, time, tick, env),
            dsl_eval_with_env(e.y, time, tick, env),
            dsl_eval_with_env(e.z, time, tick, env),
          )
        }
        stage.set_yaw(idx, dsl_eval_with_env(e.yaw, time, tick, env))
        stage.set_pitch_roll(
          idx,
          dsl_eval_with_env(e.pitch, time, tick, env),
          dsl_eval_with_env(e.roll, time, tick, env),
        )
        let mut sc = round_int(dsl_eval_with_env(e.scale, time, tick, env))
        if sc < 1 {
          sc = 1
        }
        stage.set_scale(idx, sc, dsl_eval_with_env(e.spacing, time, tick, env))
        stage.set_sway(
          idx,
          dsl_eval_with_env(e.sway_x, time, tick, env),
          dsl_eval_with_env(e.sway_phase, time, tick, env),
        )
        let mut sr = dsl_eval_with_env(e.shadow, time, tick, env)
        if sr < 0.0 {
          sr = 0.0
        }
        let sa = @math.floor(
          dsl_eval_with_env(e.shadow_alpha, time, tick, env) + 0.5,
        ).to_int()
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
        stage.set_sort_bias(
          idx,
          dsl_eval_with_env(e.sort_bias, time, tick, env),
        )
        match e.rig_yaws {
          Some(yaws) =>
            for pi in 0..<yaws.length() {
              stage.set_rig_part_yaw(
                idx,
                pi,
                dsl_eval_with_env(yaws[pi], time, tick, env),
              )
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
