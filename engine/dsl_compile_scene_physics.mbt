///|
fn compiler_compile_physics(
  sd : DslSceneDef,
  entities : Array[DslCompiledEntity],
  param_env : DslParamEnv,
) -> Result[DslCompiledPhysics?, DslError] {
  let mut compiled_physics : DslCompiledPhysics? = None
  match sd.physics {
    Some(ph) => {
      if sd.space == SPACE_2D {
        return Err(
          DslError::new(
            ph.line,
            ph.col,
            "physics is only supported in 2.5d/3d scenes",
          ),
        )
      }
      if ph.xmin >= ph.xmax || ph.ymin >= ph.ymax || ph.zmin >= ph.zmax {
        return Err(
          DslError::new(
            ph.line,
            ph.col,
            "physics bounds min must be < max on every axis",
          ),
        )
      }
      if ph.gravity < 0.0 {
        return Err(
          DslError::new(ph.line, ph.col, "physics gravity must be >= 0"),
        )
      }
      let world = PhysicsWorld::new(
        ph.xmin,
        ph.xmax,
        ph.ymin,
        ph.ymax,
        ph.zmin,
        ph.zmax,
        ph.gravity,
      )
      let ball_seeds : Array[DslPhysicsBallSeed] = []
      let mut bi = 0
      while bi < ph.balls.length() {
        let bd = ph.balls[bi]
        bi += 1
        if bd.radius <= 0.0 {
          return Err(
            DslError::new(
              bd.line,
              bd.col,
              "physics ball radius must be positive",
            ),
          )
        }
        let span_x = ph.xmax - ph.xmin
        let span_y = ph.ymax - ph.ymin
        let span_z = ph.zmax - ph.zmin
        let min_span = if span_x < span_y { span_x } else { span_y }
        let smallest_span = if min_span < span_z { min_span } else { span_z }
        if bd.radius * 2.0 >= smallest_span {
          return Err(
            DslError::new(
              bd.line,
              bd.col,
              "physics ball diameter must fit inside bounds",
            ),
          )
        }
        let eidx = compiler_find_entity(entities, bd.entity)
        if eidx < 0 {
          return Err(
            DslError::new(
              bd.line,
              bd.col,
              "physics ball entity '" + bd.entity + "' not found",
            ),
          )
        }
        let ce = entities[eidx]
        if ce.stage_index < 0 {
          return Err(
            DslError::new(
              bd.line,
              bd.col,
              "physics ball entity must be a 2.5d/3d entity",
            ),
          )
        }
        if ce.physics_ball >= 0 {
          return Err(
            DslError::new(
              bd.line,
              bd.col,
              "entity '" + bd.entity + "' already has a physics ball",
            ),
          )
        }
        let px = dsl_eval_with_env(ce.x, 0.0, 0.0, param_env)
        let py = dsl_eval_with_env(ce.y, 0.0, 0.0, param_env)
        let pz = dsl_eval_with_env(ce.z, 0.0, 0.0, param_env)
        let ball = PhysBall::new(px, py, pz, bd.radius, bd.restitution)
        ball.set_velocity(bd.vx, bd.vy, bd.vz)
        let widx = world.add(ball)
        entities[eidx].physics_ball = widx
        ball_seeds.push({
          x: px,
          y: py,
          z: pz,
          vx: bd.vx,
          vy: bd.vy,
          vz: bd.vz,
          radius: bd.radius,
          restitution: bd.restitution,
        })
      }
      compiled_physics = Some({
        world,
        state: FixedArray::make(3, 0.0),
        xmin: ph.xmin,
        xmax: ph.xmax,
        ymin: ph.ymin,
        ymax: ph.ymax,
        zmin: ph.zmin,
        zmax: ph.zmax,
        gravity: ph.gravity,
        balls: FixedArray::from_array(ball_seeds),
      })
    }
    None => ()
  }
  Ok(compiled_physics)
}
