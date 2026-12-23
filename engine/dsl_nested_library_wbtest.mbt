///|
test "pxs nested library: dependencies are flattened and reusable" {
  let base_source =
    #|library base
    #|palette p { k #1a1c2c r #b13e53 }
    #|material shiny {
    #|  specular=0.4
    #|  shine=12
    #|  rim=0.1
    #|  bands=0
    #|}
    #|model base_orb {
    #|  sphere size=5 slices=5 colors=(r,r,r,r)
    #|  material=shiny
    #|}
    #|
  let derived_source =
    #|library derived
    #|import base
    #|model derived_orb {
    #|  sphere size=4 slices=4 colors=(k,r,k,r)
    #|  material=shiny
    #|}
    #|
  let scene_source =
    #|import derived
    #|scene demo 40x32 space=3d {
    #|  camera orbit origin=20,26 yaw=0 elevation=0.7 zoom=1 target=0,0
    #|  light dir=(0,0,1) ambient=1
    #|  backdrop gradient from=k to=k
    #|  entity a model=base_orb at=(-3,0,1) scale=1 spacing=1 outline=false
    #|  entity b model=derived_orb at=(3,0,1) scale=1 spacing=1 outline=false
    #|}
    #|
  match dsl_compile_library(base_source) {
    Err(error) => {
      assert_eq(error.text(), "expected base library success")
      ignore(error)
    }
    Ok(base) =>
      match
        dsl_compile_library_with_libraries(
          derived_source,
          FixedArray::from_array([base]),
        ) {
        Err(error) => {
          assert_true(false)
          ignore(error)
        }
        Ok(derived) => {
          assert_eq(derived.name, "derived")
          match dsl_compile_source_with_library(scene_source, derived, 0, 0) {
            Err(error) => {
              assert_true(false)
              ignore(error)
            }
            Ok(scene) => {
              dsl_render_scene(scene, 0.0)
              let mut changed = 0
              for y in 0..<32 {
                for x in 0..<40 {
                  if scene.surface.get_pixel(x, y) != rgb(26, 28, 44) {
                    changed += 1
                  }
                }
              }
              assert_true(changed > 20)
            }
          }
        }
      }
  }
}

///|
test "pxs nested library: self and unknown imports are diagnosed" {
  let self_import =
    #|library loop
    #|import loop
    #|palette p { k #1a1c2c }
    #|
  match dsl_compile_library(self_import) {
    Err(error) => assert_true(error.text().contains("cannot import itself"))
    Ok(_) => assert_true(false)
  }
  let unknown =
    #|library derived
    #|import missing
    #|palette p { k #1a1c2c }
    #|
  match dsl_compile_library(unknown) {
    Err(error) =>
      assert_true(error.text().contains("unknown library 'missing'"))
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs diagnostics: independent duplicate declarations aggregate" {
  let source =
    #|palette p { k #1a1c2c }
    #|palette p { r #b13e53 }
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|scene s 16x12 space=3d { backdrop gradient from=k to=k }
    #|
  match dsl_compile_source(source, 0, 0) {
    Err(error) => {
      let text = error.text()
      assert_true(text.contains("duplicate palette 'p'"))
      assert_true(text.contains("duplicate model 'orb'"))
      assert_true(text.contains("\n"))
    }
    Ok(_) => assert_true(false)
  }
}

///|
test "pxs diagnostics: imported and local name collisions are rejected" {
  let library_source =
    #|library common
    #|palette p { k #1a1c2c }
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|
  let scene_source =
    #|import common
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|scene s 16x12 space=3d { backdrop gradient from=k to=k }
    #|
  match dsl_compile_library(library_source) {
    Err(_) => assert_true(false)
    Ok(library) =>
      match dsl_compile_source_with_library(scene_source, library, 0, 0) {
        Err(error) =>
          assert_true(error.text().contains("duplicate model 'orb'"))
        Ok(_) => assert_true(false)
      }
  }
}

///|
test "pxs nested library: diamond dependencies deduplicate by origin" {
  let base_source =
    #|library base
    #|palette p { k #1a1c2c r #b13e53 }
    #|model base_orb { sphere size=3 slices=3 colors=(r,r,r,r) }
    #|
  let left_source =
    #|library left
    #|import base
    #|model left_orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|
  let right_source =
    #|library right
    #|import base
    #|model right_orb { sphere size=3 slices=3 colors=(r,k,r,k) }
    #|
  let scene_source =
    #|import left
    #|import right
    #|scene s 32x24 space=3d {
    #|  camera orbit origin=16,18 yaw=0 elevation=0.7 zoom=1 target=0,0
    #|  backdrop gradient from=k to=k
    #|  entity a model=base_orb at=(-4,0,1) outline=false
    #|  entity b model=left_orb at=(0,0,1) outline=false
    #|  entity c model=right_orb at=(4,0,1) outline=false
    #|}
    #|
  match dsl_compile_library(base_source) {
    Err(_) => assert_true(false)
    Ok(base) =>
      match
        dsl_compile_library_with_libraries(
          left_source,
          FixedArray::from_array([base]),
        ) {
        Err(_) => assert_true(false)
        Ok(left) =>
          match
            dsl_compile_library_with_libraries(
              right_source,
              FixedArray::from_array([base]),
            ) {
            Err(_) => assert_true(false)
            Ok(right) =>
              match
                dsl_compile_document_with_libraries(
                  scene_source,
                  0,
                  0,
                  0,
                  FixedArray::from_array([left, right]),
                ) {
                Err(_) => assert_true(false)
                Ok(scene) => {
                  assert_eq(scene.entities.length(), 3)
                  assert_true(scene.alloc_bytes > 0L)
                }
              }
          }
      }
  }
}

///|
test "pxs nested library: same name from different origins is still rejected" {
  let left_source =
    #|library left
    #|model shared { sphere size=3 slices=3 colors=(#1a1c2c,#1a1c2c,#1a1c2c,#1a1c2c) }
    #|
  let right_source =
    #|library right
    #|model shared { sphere size=3 slices=3 colors=(#1a1c2c,#1a1c2c,#1a1c2c,#1a1c2c) }
    #|
  let scene_source =
    #|import left
    #|import right
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=#1a1c2c to=#1a1c2c
    #|}
    #|
  match dsl_compile_library(left_source) {
    Err(_) => assert_true(false)
    Ok(left) =>
      match dsl_compile_library(right_source) {
        Err(_) => assert_true(false)
        Ok(right) =>
          match
            dsl_compile_document_with_libraries(
              scene_source,
              0,
              0,
              0,
              FixedArray::from_array([left, right]),
            ) {
            Err(error) =>
              assert_true(error.text().contains("duplicate model 'shared'"))
            Ok(_) => assert_true(false)
          }
      }
  }
}

///|
test "pxs diagnostics: import and asset errors do not mask scene errors" {
  let source =
    #|import missing
    #|sprite broken palette=p { "k" "kk" }
    #|model bad { sphere size=3 slices=3 colors=(missing) }
    #|scene s 16x12 space=2d {
    #|  backdrop gradient from=missing to=missing
    #|  particle dust {
    #|    count=0
    #|    color=k
    #|  }
    #|  track nobody events { 0 "X" 1 }
    #|}
    #|
  match dsl_compile_source(source, 0, 0) {
    Err(error) => {
      let text = error.text()
      assert_true(text.contains("not loaded"))
      assert_true(text.contains("wrong width"))
      assert_true(text.contains("unknown colour 'missing'"))
      assert_true(text.contains("particle count"))
      assert_true(text.contains("track target entity 'nobody' not found"))
    }
    Ok(_) => assert_true(false)
  }
}
