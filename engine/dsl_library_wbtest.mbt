///|
test "pxs library: compile assets and import them into a scene" {
  let library_source =
    #|library common
    #|palette p { k #1a1c2c r #b13e53 }
    #|model orb {
    #|  sphere size=5 slices=5 colors=(r,r,r,r)
    #|  normals
    #|}
    #|
  let scene_source =
    #|import common
    #|scene demo 32x24 space=3d {
    #|  camera orbit origin=16,18 yaw=0 elevation=0.7 zoom=1 target=0,0
    #|  light dir=(0,0,1) ambient=1
    #|  backdrop gradient from=k to=k
    #|  entity orb model=orb at=(0,0,2) scale=1 spacing=1 outline=false
    #|}
    #|
  match dsl_compile_library(library_source) {
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
    Ok(library) => {
      assert_eq(library.name, "common")
      assert_true(library.alloc_bytes() > 0L)
      assert_true(library.alloc_peak_bytes() > 0L)
      match dsl_compile_source_with_library(scene_source, library, 0, 0) {
        Err(e) => {
          assert_true(false)
          ignore(e)
        }
        Ok(scene) => {
          assert_true(scene.alloc_bytes >= library.alloc_bytes())
          assert_true(scene.alloc_peak_bytes > 0L)
          dsl_render_scene(scene, 0.0)
          let mut changed = 0
          for y in 0..<24 {
            for x in 0..<32 {
              if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
                changed += 1
              }
            }
          }
          assert_true(changed > 10)
        }
      }
    }
  }
}

///|
test "pxs library: missing and mismatched imports are diagnosed" {
  let library_source =
    #|library common
    #|palette p { k #1a1c2c }
    #|
  let scene_source =
    #|import common
    #|scene demo 16x12 space=2d {
    #|  backdrop gradient from=k to=k
    #|}
    #|
  match dsl_compile_library(library_source) {
    Ok(library) => {
      match dsl_compile_source(scene_source, 0, 0) {
        Err(e) => assert_true(e.text().contains("not loaded"))
        Ok(_) => assert_true(false)
      }
      let wrong =
        #|import other
        #|scene demo 16x12 space=2d {
        #|  backdrop gradient from=k to=k
        #|}
        #|
      match dsl_compile_source_with_library(wrong, library, 0, 0) {
        Err(e) => assert_true(e.text().contains("unknown library 'other'"))
        Ok(_) => assert_true(false)
      }
    }
    Err(_) => assert_true(false)
  }
  match dsl_compile_library("palette p { k #1a1c2c }\n") {
    Err(e) => assert_true(e.text().contains("missing 'library <name>'"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs scene index is rejected before imports and asset allocation" {
  let source =
    #|import missing
    #|sprite broken palette=p { "k" "kk" }
    #|scene s 16x12 space=2d {
    #|  backdrop gradient from=missing to=missing
    #|}
    #|
  match dsl_compile_source_at(source, 7, 0, 0) {
    Err(error) => {
      let text = error.text()
      assert_true(text.contains("out of range"))
      assert_true(!text.contains("not loaded"))
      assert_true(!text.contains("wrong width"))
    }
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs palette snapshots survive library import and resolve by name" {
  let library_source =
    #|library palettes
    #|palette red_ink { k #ff0000 }
    #|palette blue_ink { k #0000ff }
    #|
  let scene_source =
    #|import palettes
    #|sprite dot palette=red_ink { "kk" "kk" }
    #|scene s 8x8 space=2d {
    #|  backdrop rect x=0 y=0 w=8 h=8 color=#000000
    #|  entity e sprite=dot at=(1,1) scale=1 outline=false
    #|}
    #|
  match dsl_compile_library(library_source) {
    Err(_) => assert_true(false)
    Ok(library) =>
      match dsl_compile_source_with_library(scene_source, library, 0, 0) {
        Err(_) => assert_true(false)
        Ok(scene) => {
          dsl_render_scene(scene, 0.0)
          assert_eq(scene.surface.get_pixel(1, 1), rgb(255, 0, 0))
        }
      }
  }
}
