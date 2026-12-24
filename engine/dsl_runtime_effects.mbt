///|
const DSL_PHYS_DT : Double = 0.016666666666666666

///|
fn dsl_physics_reset_world(ph : DslCompiledPhysics) -> Unit {
  let world = PhysicsWorld::new(
    ph.xmin,
    ph.xmax,
    ph.ymin,
    ph.ymax,
    ph.zmin,
    ph.zmax,
    ph.gravity,
  )
  for seed in ph.balls {
    let ball = PhysBall::new(
      seed.x,
      seed.y,
      seed.z,
      seed.radius,
      seed.restitution,
    )
    ball.set_velocity(seed.vx, seed.vy, seed.vz)
    ignore(world.add(ball))
  }
  ph.world = world
}

///|
/// Advance the optional fixed-step physics world in a compiled scene. The first
/// render pre-rolls 2 seconds (120 ticks) so the first visible frame is lively;
/// subsequent calls consume wall-clock delta in fixed 1/60s steps (capped).
fn dsl_advance_physics(scene : DslScene, time : Double) -> Unit {
  match scene.physics {
    Some(ph) => {
      let st = ph.state
      if st[2] < 0.5 {
        for i in 0..<120 {
          ignore(i)
          ph.world.step(DSL_PHYS_DT)
        }
        st[0] = time
        st[1] = 0.0
        st[2] = 1.0
        return
      }
      if time < st[0] {
        // Rewinds rebuild the immutable initial world, repeat the native
        // two-second pre-roll, then replay absolute fixed steps. Repeated
        // backward seeks therefore do not depend on the preceding frame path.
        dsl_physics_reset_world(ph)
        for i in 0..<120 {
          ignore(i)
          ph.world.step(DSL_PHYS_DT)
        }
        let replay_time = if time > 0.0 { time } else { 0.0 }
        let replay_steps = @math.floor(replay_time / DSL_PHYS_DT).to_int()
        for i in 0..<replay_steps {
          ignore(i)
          ph.world.step(DSL_PHYS_DT)
        }
        st[0] = time
        st[1] = replay_time - replay_steps.to_double() * DSL_PHYS_DT
        st[2] = 1.0
        return
      }
      if time == st[0] {
        return
      }
      let mut dt = time - st[0]
      if dt > 0.1 {
        dt = 0.1
      }
      st[0] = time
      st[1] += dt
      let mut steps = 0
      while st[1] >= DSL_PHYS_DT && steps < 8 {
        ph.world.step(DSL_PHYS_DT)
        st[1] -= DSL_PHYS_DT
        steps += 1
      }
    }
    None => ()
  }
}

///|
/// Deterministic, stateless looping particle emitters declared by `particle`
/// blocks. Each particle has its own phase offset (life cycles), spawn jitter,
/// velocity + spread, acceleration, fade envelope and two-colour gradient.
/// In 2D space positions are screen pixels; in 2.5D/3D they are projected
/// through the active OrbitCamera. `front=false` layers draw before entities,
/// `front=true` layers draw after entities.
fn dsl_draw_particles(scene : DslScene, time : Double, front : Bool) -> Unit {
  if scene.particles.length() == 0 {
    return
  }
  let tick = @math.floor(time * 60.0)
  let env = scene.param_env()
  let surf = scene.surface
  let pi_count = scene.particles.length()
  for pi in 0..<pi_count {
    let p = scene.particles[pi]
    if p.front != front {
      continue
    }
    let ox = dsl_eval_with_env(p.origin_x, time, tick, env)
    let oy = dsl_eval_with_env(p.origin_y, time, tick, env)
    let oz = dsl_eval_with_env(p.origin_z, time, tick, env)
    let base_alpha = dsl_alpha_value(p.alpha, time, scene)
    if base_alpha <= 0 {
      continue
    }
    for i in 0..<p.count {
      let fi = i + 1
      let phase = showcase_hash(fi, p.seed + 1, 1)
      let raw = time + phase * p.life
      let age = raw - @math.floor(raw / p.life) * p.life
      let u = if p.life > 0.0 { age / p.life } else { 0.0 }
      let jx = showcase_hash(fi, p.seed + 7, 2) * 2.0 - 1.0
      let jy = showcase_hash(fi, p.seed + 11, 3) * 2.0 - 1.0
      let jz = showcase_hash(fi, p.seed + 13, 4) * 2.0 - 1.0
      let vx = showcase_hash(fi, p.seed + 17, 5) * 2.0 - 1.0
      let vy = showcase_hash(fi, p.seed + 19, 6) * 2.0 - 1.0
      let vz = showcase_hash(fi, p.seed + 23, 7) * 2.0 - 1.0
      let x = ox +
        jx * p.spawn_x +
        (p.vel_x + vx * p.spread_x) * age +
        0.5 * p.grav_x * age * age
      let y = oy +
        jy * p.spawn_y +
        (p.vel_y + vy * p.spread_y) * age +
        0.5 * p.grav_y * age * age
      let z = oz +
        jz * p.spawn_z +
        (p.vel_z + vz * p.spread_z) * age +
        0.5 * p.grav_z * age * age
      let px = if scene.space == SPACE_2D {
        round_int(x)
      } else {
        round_int(scene.camera_state.project(x, y, z).x)
      }
      let py = if scene.space == SPACE_2D {
        round_int(y)
      } else {
        round_int(scene.camera_state.project(x, y, z).y)
      }
      let env = @math.sin(u * 3.141592653589793)
      if env <= 0.001 {
        continue
      }
      let a = round_int(
        base_alpha.to_double() * (if env > 1.0 { 1.0 } else { env }),
      )
      if a <= 0 {
        continue
      }
      let col = mix(p.color, p.color2, u)
      if p.halo > 0 {
        let hr = p.halo.to_double()
        draw_pixel_glow(surf, px, py, hr, hr, col, a)
      }
      let sz = p.size
      if sz <= 1 {
        surf.set_pixel(px, py, with_alpha(col, a))
      } else {
        let off = (sz - 1) / 2
        surf.fill_rect(px - off, py - off, sz, sz, with_alpha(col, a))
      }
    }
  }
}

///|
/// Screen-space post effect declared by a scene `effect { ... }` block:
/// optional tint, CRT-style every-other-row scanline darkening and radial
/// vignette darkening. Values are 0..255 strengths evaluated as expressions.
fn dsl_apply_effect(scene : DslScene, time : Double) -> Unit {
  match scene.effect {
    Some(fx) => {
      let tick = @math.floor(time * 60.0)
      let env = scene.param_env()
      let mut vig = dsl_eval_with_env(fx.vignette, time, tick, env) / 255.0
      if vig < 0.0 {
        vig = 0.0
      } else if vig > 1.0 {
        vig = 1.0
      }
      let mut scan = dsl_eval_with_env(fx.scanlines, time, tick, env) / 255.0
      if scan < 0.0 {
        scan = 0.0
      } else if scan > 1.0 {
        scan = 1.0
      }
      let mut ta = dsl_eval_with_env(fx.tint_alpha, time, tick, env) / 255.0
      if ta < 0.0 {
        ta = 0.0
      } else if ta > 1.0 {
        ta = 1.0
      }
      if vig <= 0.0 && scan <= 0.0 && ta <= 0.0 {
        return
      }
      let surf = scene.surface
      let w = surf.width
      let h = surf.height
      if w <= 0 || h <= 0 {
        return
      }
      let tr = red_of(fx.tint).to_double()
      let tg = green_of(fx.tint).to_double()
      let tb = blue_of(fx.tint).to_double()
      let hw = w.to_double() * 0.5
      let hh = h.to_double() * 0.5
      for y in 0..<h {
        let ny = (y.to_double() - hh) / hh
        let scan_f = if scan > 0.0 && (y & 1) == 1 {
          1.0 - scan * 0.55
        } else {
          1.0
        }
        for x in 0..<w {
          let c = surf.pixels[y * w + x]
          let a = alpha_of(c)
          if a == 0 {
            continue
          }
          let mut r = red_of(c).to_double()
          let mut g = green_of(c).to_double()
          let mut b = blue_of(c).to_double()
          if ta > 0.0 {
            r = r + (tr - r) * ta
            g = g + (tg - g) * ta
            b = b + (tb - b) * ta
          }
          let mut f = scan_f
          if vig > 0.0 {
            let nx = (x.to_double() - hw) / hw
            let r2 = nx * nx + ny * ny
            let mut edge = (r2 - 0.35) / 0.9
            if edge < 0.0 {
              edge = 0.0
            } else if edge > 1.0 {
              edge = 1.0
            }
            f *= 1.0 - vig * edge * 0.85
          }
          surf.pixels[y * w + x] = rgba(
            round_int(r * f),
            round_int(g * f),
            round_int(b * f),
            a,
          )
        }
      }
    }
    None => ()
  }
}
