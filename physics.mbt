///|
/// One equal-mass sphere in the deterministic pixel physics sandbox. Positions
/// and velocities are in stage world units; radius is the collision radius.
pub struct PhysBall {
  mut x : Double
  mut y : Double
  mut z : Double
  mut vx : Double
  mut vy : Double
  mut vz : Double
  r : Double
  restitution : Double
}

///|
pub fn PhysBall::new(
  x : Double,
  y : Double,
  z : Double,
  r : Double,
  restitution : Double,
) -> PhysBall {
  {
    x,
    y,
    z,
    vx: 0.0,
    vy: 0.0,
    vz: 0.0,
    r,
    restitution: if restitution < 0.0 { 0.0 } else if restitution > 1.0 { 1.0 } else { restitution },
  }
}

///|
pub fn PhysBall::set_velocity(
  self : PhysBall,
  vx : Double,
  vy : Double,
  vz : Double,
) -> Unit {
  self.vx = vx
  self.vy = vy
  self.vz = vz
}

///|
/// Axis-aligned box container + equal-mass sphere collisions stepped at a
/// caller-supplied fixed dt. The order is deterministic (array order, i<j)
/// and tick count makes replays/state hashing easy to reason about.
pub struct PhysicsWorld {
  balls : Array[PhysBall]
  xmin : Double
  xmax : Double
  ymin : Double
  ymax : Double
  zmin : Double
  zmax : Double
  gravity : Double
  mut ticks : Int32
}

///|
pub fn PhysicsWorld::new(
  xmin : Double,
  xmax : Double,
  ymin : Double,
  ymax : Double,
  zmin : Double,
  zmax : Double,
  gravity : Double,
) -> PhysicsWorld {
  {
    balls: [],
    xmin,
    xmax,
    ymin,
    ymax,
    zmin,
    zmax,
    gravity,
    ticks: 0,
  }
}

///|
pub fn PhysicsWorld::add(self : PhysicsWorld, ball : PhysBall) -> Int32 {
  self.balls.push(ball)
  (self.balls.length() - 1).to_int()
}

///|
pub fn PhysicsWorld::ball_count(self : PhysicsWorld) -> Int32 {
  self.balls.length()
}

///|
pub fn PhysicsWorld::tick_count(self : PhysicsWorld) -> Int32 {
  self.ticks
}

///|
fn phys_clamp(v : Double, lo : Double, hi : Double) -> Double {
  if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
/// Advance one fixed step: gravity, integration, container wall/floor/ceiling
/// bounces with per-ball restitution, then pairwise sphere separation and
/// equal-mass normal impulses.
pub fn PhysicsWorld::step(self : PhysicsWorld, dt : Double) -> Unit {
  if dt <= 0.0 {
    return
  }
  let n = self.balls.length()
  for i in 0..<n {
    let b = self.balls[i]
    b.vz -= self.gravity * dt
    b.x += b.vx * dt
    b.y += b.vy * dt
    b.z += b.vz * dt
    let r = b.r
    if b.x - r < self.xmin {
      b.x = self.xmin + r
      if b.vx < 0.0 {
        b.vx = -b.vx * b.restitution
      }
    } else if b.x + r > self.xmax {
      b.x = self.xmax - r
      if b.vx > 0.0 {
        b.vx = -b.vx * b.restitution
      }
    }
    if b.y - r < self.ymin {
      b.y = self.ymin + r
      if b.vy < 0.0 {
        b.vy = -b.vy * b.restitution
      }
    } else if b.y + r > self.ymax {
      b.y = self.ymax - r
      if b.vy > 0.0 {
        b.vy = -b.vy * b.restitution
      }
    }
    if b.z - r < self.zmin {
      b.z = self.zmin + r
      if b.vz < 0.0 {
        b.vz = -b.vz * b.restitution
        if b.vz < 3.0 {
          b.vz = 0.0
        }
      }
    } else if b.z + r > self.zmax {
      b.z = self.zmax - r
      if b.vz > 0.0 {
        b.vz = -b.vz * b.restitution
      }
    }
  }
  // Pairwise collisions (equal mass, deterministic i<j order).
  for i in 0..<n {
    for j in (i + 1)..<n {
      let a = self.balls[i]
      let b = self.balls[j]
      let dx = b.x - a.x
      let dy = b.y - a.y
      let dz = b.z - a.z
      let min_d = a.r + b.r
      let d2 = dx * dx + dy * dy + dz * dz
      if d2 > 0.000001 && d2 < min_d * min_d {
        let d = d2.sqrt()
        let nx = dx / d
        let ny = dy / d
        let nz = dz / d
        let overlap = min_d - d
        let push = overlap * 0.5
        a.x -= nx * push
        a.y -= ny * push
        a.z -= nz * push
        b.x += nx * push
        b.y += ny * push
        b.z += nz * push
        let rvx = b.vx - a.vx
        let rvy = b.vy - a.vy
        let rvz = b.vz - a.vz
        let along = rvx * nx + rvy * ny + rvz * nz
        if along < 0.0 {
          let e = (a.restitution + b.restitution) * 0.5
          let impulse = -(1.0 + e) * along * 0.5
          a.vx -= nx * impulse
          a.vy -= ny * impulse
          a.vz -= nz * impulse
          b.vx += nx * impulse
          b.vy += ny * impulse
          b.vz += nz * impulse
        }
      }
    }
  }
  self.ticks += 1
}

///|
pub fn PhysBall::speed(self : PhysBall) -> Double {
  (self.vx * self.vx + self.vy * self.vy + self.vz * self.vz).sqrt()
}

///|
pub fn PhysBall::clamp_inside(
  self : PhysBall,
  xmin : Double,
  xmax : Double,
  ymin : Double,
  ymax : Double,
  zmin : Double,
  zmax : Double,
) -> Unit {
  self.x = phys_clamp(self.x, xmin + self.r, xmax - self.r)
  self.y = phys_clamp(self.y, ymin + self.r, ymax - self.r)
  self.z = phys_clamp(self.z, zmin + self.r, zmax - self.r)
}
