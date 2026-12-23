///|
fn stage_draw_entity(
  surface : Surface,
  scratch : Surface,
  stage : Stage,
  idx : Int32,
  camera : OrbitCamera,
  cam_cos : Double,
  cam_sin : Double,
  time : Double,
  global_outline : Int32,
) -> Unit {
  let e = stage.entities[idx]
  if !e.visible {
    return
  }
  let outline_color = e.outline_color.unwrap_or(global_outline)
  let p = orbit_project(camera, cam_cos, cam_sin, e.x, e.y, e.z)
  match e.billboard_frames {
    Some(frames) => {
      if frames.length() == 0 {
        return
      }
      let fi = if frames.length() == 1 {
        0
      } else {
        frame_at(time, e.billboard_durations, e.billboard_loop)
      }
      let sp = frames[fi]
      let sc = if e.scale < 1 { 1 } else { e.scale }
      let sw = if e.sway_x != 0.0 {
        e.sway_x * @math.sin(e.sway_phase) * sc.to_double()
      } else {
        0.0
      }
      let dx = round_int(p.x - (sp.width * sc).to_double() * 0.5 + sw)
      let dy = round_int(p.y - (sp.height * sc).to_double())
      if e.outlined {
        if surface_alias(surface, scratch) ||
          scratch.width != surface.width ||
          scratch.height != surface.height {
          draw_sprite(surface, sp, dx, dy, sc, false, false)
        } else {
          let bounds = sprite_bounds(sp, dx, dy, sc)
          outline_composite(surface, scratch, bounds, outline_color, fn(s) {
            draw_sprite(s, sp, dx, dy, sc, false, false)
          })
        }
      } else {
        draw_sprite(surface, sp, dx, dy, sc, false, false)
      }
      return
    }
    None => ()
  }
  match e.rig {
    Some(rig) => {
      let base_yaw = e.yaw + camera.yaw
      let sq = camera.elevation
      if e.lit {
        if e.outlined {
          draw_rig_shaded_outlined(
            surface,
            scratch,
            rig,
            p.x,
            p.y,
            base_yaw,
            sq,
            e.spacing,
            e.scale,
            stage.light,
            outline_color,
          )
        } else {
          draw_rig_shaded(
            surface,
            rig,
            p.x,
            p.y,
            base_yaw,
            sq,
            e.spacing,
            e.scale,
            stage.light,
          )
        }
      } else if e.outlined {
        draw_rig_outlined(
          surface,
          scratch,
          rig,
          p.x,
          p.y,
          base_yaw,
          sq,
          e.spacing,
          e.scale,
          outline_color,
        )
      } else {
        draw_rig(surface, rig, p.x, p.y, base_yaw, sq, e.spacing, e.scale)
      }
      return
    }
    None => ()
  }
  let stack = e.current_stack(time)
  let yaw = e.yaw + camera.yaw
  let sq = camera.elevation
  if e.lit {
    match e.transmittance {
      Some(settings) =>
        if e.outlined {
          draw_stack_transmittance_outlined(
            surface,
            scratch,
            stack,
            p.x,
            p.y,
            yaw,
            sq,
            e.spacing,
            e.scale,
            e.sway_x,
            e.sway_phase,
            e.pitch,
            e.roll,
            stage.light,
            e.pbr.unwrap_or(StackPbrMaterial::none()),
            settings,
            outline_color,
          )
        } else {
          draw_stack_transmittance(
            surface,
            stack,
            p.x,
            p.y,
            yaw,
            sq,
            e.spacing,
            e.scale,
            e.sway_x,
            e.sway_phase,
            e.pitch,
            e.roll,
            stage.light,
            e.pbr.unwrap_or(StackPbrMaterial::none()),
            settings,
          )
        }
      None =>
        match e.pbr {
          Some(material) =>
            if e.outlined {
              draw_stack_pbr_outlined(
                surface,
                scratch,
                stack,
                p.x,
                p.y,
                yaw,
                sq,
                e.spacing,
                e.scale,
                e.sway_x,
                e.sway_phase,
                e.pitch,
                e.roll,
                stage.light,
                material,
                outline_color,
              )
            } else {
              draw_stack_pbr(
                surface,
                stack,
                p.x,
                p.y,
                yaw,
                sq,
                e.spacing,
                e.scale,
                e.sway_x,
                e.sway_phase,
                e.pitch,
                e.roll,
                stage.light,
                material,
              )
            }
          None =>
            if e.outlined {
              draw_stack_shaded_outlined(
                surface,
                scratch,
                stack,
                p.x,
                p.y,
                yaw,
                sq,
                e.spacing,
                e.scale,
                e.sway_x,
                e.sway_phase,
                e.pitch,
                e.roll,
                stage.light,
                e.material,
                outline_color,
              )
            } else {
              draw_stack_shaded(
                surface,
                stack,
                p.x,
                p.y,
                yaw,
                sq,
                e.spacing,
                e.scale,
                e.sway_x,
                e.sway_phase,
                e.pitch,
                e.roll,
                stage.light,
                e.material,
              )
            }
        }
    }
  } else {
    let tilt_on = e.pitch != 0.0 || e.roll != 0.0
    if e.outlined {
      if tilt_on {
        draw_stack_tilt_outlined(
          surface,
          scratch,
          stack,
          p.x,
          p.y,
          yaw,
          sq,
          e.spacing,
          e.scale,
          e.sway_x,
          e.sway_phase,
          e.pitch,
          e.roll,
          outline_color,
        )
      } else {
        draw_stack_outlined(
          surface,
          scratch,
          stack,
          p.x,
          p.y,
          yaw,
          sq,
          e.spacing,
          e.scale,
          e.sway_x,
          e.sway_phase,
          outline_color,
        )
      }
    } else if tilt_on {
      draw_stack_tilt(
        surface,
        stack,
        p.x,
        p.y,
        yaw,
        sq,
        e.spacing,
        e.scale,
        e.sway_x,
        e.sway_phase,
        e.pitch,
        e.roll,
      )
    } else {
      draw_stack(
        surface,
        stack,
        p.x,
        p.y,
        yaw,
        sq,
        e.spacing,
        e.scale,
        e.sway_x,
        e.sway_phase,
      )
    }
  }
}
