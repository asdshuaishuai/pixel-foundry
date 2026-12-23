///|
test "pxs rig: parse/compile, animated part yaw, and diagnostics" {
  let src =
    #|palette p { k #1a1c2c o #ef7d57 y #ffcd75 w #f4f4f4 g #38b764 }
    #|model base {
    #|  box w=5 h=5 slices=2 colors=(k,o,y,w)
    #|  normals
    #|  material specular=0.1 shine=6 rim=0.1
    #|}
    #|model head {
    #|  sphere size=5 slices=5 colors=(o,y,w,w) style=metal
    #|  normals
    #|}
    #|rig bot {
    #|  part body model=base offset=(0,0,0) pivot=(0,0) yaw=0
    #|  part cap model=head parent=body offset=(0,0,2) pivot=(0,0) yaw="t*2"
    #|}
    #|scene s 64x48 space=3d {
    #|  camera orbit origin=32,34 yaw=0.3 elevation=0.72 zoom=1 target=0,0
    #|  light dir=(-0.4,-0.3,0.86) ambient=0.45
    #|  backdrop gradient from=k to=k
    #|  entity bot rig=bot at=(0,0,0) scale=2 spacing=1 shadow=4 outline=true
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      assert_eq(scene.space, SPACE_3D)
      assert_eq(scene.entities.length(), 1)
      dsl_render_scene(scene, 0.0)
      let mut lit0 = 0
      for y in 0..<48 {
        for x in 0..<64 {
          if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
            lit0 += 1
          }
        }
      }
      assert_true(lit0 > 20)
      dsl_render_scene(scene, 0.7)
      // re-render t=0 into a second compile to confirm determinism + animation delta
      let mut changed = 0
      match dsl_compile_source(src, 0, 0) {
        Ok(scene0) => {
          dsl_render_scene(scene0, 0.0)
          dsl_render_scene(scene, 0.7)
          for y in 0..<48 {
            for x in 0..<64 {
              if scene0.surface.get_pixel(x, y) != scene.surface.get_pixel(x, y) {
                changed += 1
              }
            }
          }
          assert_true(changed > 10)
        }
        Err(_) => assert_true(false)
      }
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }

  let bad_parent =
    #|palette p { k #1a1c2c }
    #|model m { box w=2 h=2 slices=1 colors=(k,k,k,k) }
    #|rig r {
    #|  part a model=m parent=missing offset=(0,0,0) pivot=(0,0) yaw=0
    #|}
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=k to=k
    #|  entity e rig=r at=(0,0,0)
    #|}
    #|
  match dsl_compile_source(bad_parent, 0, 0) {
    Err(e) => assert_true(e.text().contains("must be declared before"))
    Ok(_) => assert_true(false)
  }

  let bad_model =
    #|palette p { k #1a1c2c }
    #|rig r {
    #|  part a model=nope offset=(0,0,0) pivot=(0,0) yaw=0
    #|}
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=k to=k
    #|  entity e rig=r at=(0,0,0)
    #|}
    #|
  match dsl_compile_source(bad_model, 0, 0) {
    Err(e) => assert_true(e.text().contains("unknown model 'nope'"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs backdrop clouds/water: parse, render, deterministic" {
  let src =
    #|palette p { ink #1a1c2c sky #29346f cloud #f4f4f4 dusk #5d275d sea #25797f foam #73eff7 }
    #|scene s 64x48 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|  layer far parallax=0.4 {
    #|    backdrop clouds x=0 y=4 w=64 h=18 color=cloud color2=dusk count=4 seed=3 speed=6 amp=4 alpha=220
    #|  }
    #|  backdrop water x=0 y=28 w=64 h=20 color=sea color2=foam speed=1.2 amp=2 step=5 alpha=255
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.0)
      let mut non_bg = 0
      let mut has_cloud = false
      let mut has_water = false
      for y in 0..<48 {
        for x in 0..<64 {
          let px = scene.surface.get_pixel(x, y)
          if px != rgb(26, 28, 44) {
            non_bg += 1
          }
          if y >= 6 &&
            y <= 18 &&
            px != rgb(26, 28, 44) &&
            px != rgb(41, 52, 111) {
            has_cloud = true
          }
          if y >= 30 && y <= 46 {
            let r = red_of(px)
            let g = green_of(px)
            let b = blue_of(px)
            if g > r && b > 40 {
              has_water = true
            }
          }
        }
      }
      assert_true(non_bg > 500)
      assert_true(has_cloud)
      assert_true(has_water)
      // determinism
      dsl_render_scene(scene, 1.25)
      let p1 = scene.surface.get_pixel(10, 34)
      dsl_render_scene(scene, 1.25)
      let p2 = scene.surface.get_pixel(10, 34)
      assert_eq(p1, p2)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs backdrop rain/snow: parse, render, deterministic" {
  let src =
    #|palette p { ink #1a1c2c sky #29346f rain #94b0c2 snow #f4f4f4 }
    #|scene s 64x48 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|  backdrop rain count=80 speed=90 amp=20 step=3 color=rain alpha=180
    #|  backdrop snow count=40 speed=18 amp=10 step=1 color=snow alpha=220
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.5)
      let mut bright = 0
      for y in 0..<48 {
        for x in 0..<64 {
          let px = scene.surface.get_pixel(x, y)
          let luma = red_of(px) + green_of(px) + blue_of(px)
          if luma > 220 {
            bright += 1
          }
        }
      }
      assert_true(bright > 20)
      dsl_render_scene(scene, 1.25)
      let p1 = scene.surface.get_pixel(10, 10)
      dsl_render_scene(scene, 1.25)
      let p2 = scene.surface.get_pixel(10, 10)
      assert_eq(p1, p2)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs backdrop rain: huge step stays bounded to visible rows" {
  let src =
    #|palette p { ink #1a1c2c sky #29346f rain #94b0c2 }
    #|scene s 64x48 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|  backdrop rain count=4096 speed=90 amp=20 step=1000000000 color=rain alpha=180
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => dsl_render_scene(scene, 0.5)
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs backdrop count zero disables stars and weather" {
  let base =
    #|palette p { ink #1a1c2c sky #29346f rain #94b0c2 snow #f4f4f4 cloud #f4f4f4 }
    #|scene s 32x24 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|}
    #|
  let disabled =
    #|palette p { ink #1a1c2c sky #29346f rain #94b0c2 snow #f4f4f4 cloud #f4f4f4 }
    #|scene s 32x24 space=2d {
    #|  backdrop gradient from=ink to=sky
    #|  backdrop stars count=0 color=snow
    #|  backdrop rain count=0 color=rain
    #|  backdrop snow count=0 color=snow
    #|  backdrop clouds count=0 color=cloud
    #|}
    #|
  match (dsl_compile_source(base, 0, 0), dsl_compile_source(disabled, 0, 0)) {
    (Ok(a), Ok(b)) => {
      dsl_render_scene(a, 0.75)
      dsl_render_scene(b, 0.75)
      for i in 0..<a.surface.pixels.length() {
        assert_eq(a.surface.pixels[i], b.surface.pixels[i])
      }
    }
    _ => assert_true(false)
  }
}

///|
test "pxs backdrop: huge geometry is clipped before raster work" {
  let src =
    #|palette p { ink #1a1c2c sky #29346f rain #94b0c2 snow #f4f4f4 cloud #f4f4f4 sea #25797f foam #73eff7 }
    #|scene s 32x24 space=2d {
    #|  backdrop line x=-1000000000 y=-1000000000 x2=1000000000 y2=1000000000 thick=1000000000 color=cloud alpha=255
    #|  backdrop gradient x=0 y=0 w=2147483647 h=2147483647 colors=(ink,sky)
    #|  backdrop glow cx=16 cy=12 rx=1000000000 ry=1000000000 color=cloud alpha=40
    #|  backdrop ellipse cx=16 cy=12 rx=1000000000 ry=1000000000 color=cloud alpha=30
    #|  backdrop clouds x=0 y=0 w=2147483647 h=2147483647 count=2 color=cloud alpha=180
    #|  backdrop water x=0 y=0 w=2147483647 h=2147483647 color=sea color2=foam alpha=180
    #|  backdrop pattern kind=checker x=0 y=0 w=2147483647 h=2147483647 scale=4 color=ink color2=sky alpha=180
    #|  backdrop rain count=4 step=1000000000 color=rain alpha=180
    #|  backdrop snow count=4 step=1000000000 color=snow alpha=180
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.5)
      let mut changed = 0
      for i in 0..<scene.surface.pixels.length() {
        if scene.surface.pixels[i] != rgb(8, 10, 16) {
          changed += 1
        }
      }
      assert_true(changed > 100)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "pxs gradient: multi-stop colors list" {
  let src =
    #|palette p { r #ff0000 g #00ff00 b #0000ff }
    #|scene s 1x5 space=2d {
    #|  backdrop gradient colors=(r,g,b)
    #|}
    #|
  match dsl_compile_source(src, 0, 0) {
    Ok(scene) => {
      dsl_render_scene(scene, 0.0)
      assert_eq(scene.surface.get_pixel(0, 0), rgb(255, 0, 0))
      assert_eq(scene.surface.get_pixel(0, 2), rgb(0, 255, 0))
      assert_eq(scene.surface.get_pixel(0, 4), rgb(0, 0, 255))
      // midpoint between red and green
      let mid = scene.surface.get_pixel(0, 1)
      assert_true(red_of(mid) > 100 && green_of(mid) > 100 && blue_of(mid) == 0)
    }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
