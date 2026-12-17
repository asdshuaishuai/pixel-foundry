///|
/// Resolved colour key/value pair collected from all `palette` blocks.
priv struct DslColorPair {
  key : String
  color : Int32
}

///|
priv struct DslNamedSprite {
  name : String
  sprite : Sprite2D
}

///|
priv struct DslCompiledModel {
  name : String
  stack : SliceStack
  material : StackMaterial
}

///|
priv struct DslCompiledRig {
  name : String
  rig : Rig
  yaws : FixedArray[DslExpr]
}

///|
priv enum DslClipFrames {
  DslClipSprites(FixedArray[Sprite2D])
  DslClipModels(FixedArray[SliceStack])
}

///|
priv struct DslCompiledClip {
  name : String
  frames : DslClipFrames
  durations : FixedArray[Double]
  loop_mode : Int32
  default_material : StackMaterial
}

///|
priv struct DslCompiledTrack {
  entity_index : Int32
  events : FixedArray[DslEventDef]
}

///|
/// One compiled scene entity: either a sprite billboard clip (2D or 2.5D/3D)
/// or a slice-stack model (single or Clip frames), plus transform expressions
/// evaluated deterministically every frame.
priv struct DslCompiledEntity {
  name : String
  model_frames : FixedArray[SliceStack]?
  sprite_frames : FixedArray[Sprite2D]?
  durations : FixedArray[Double]
  loop_mode : Int32
  stage_index : Int32
  x : DslExpr
  y : DslExpr
  z : DslExpr
  yaw : DslExpr
  pitch : DslExpr
  roll : DslExpr
  sway_x : DslExpr
  sway_phase : DslExpr
  scale : DslExpr
  spacing : DslExpr
  shadow : DslExpr
  shadow_alpha : DslExpr
  sort_bias : DslExpr
  outlined : Bool
  flip_x : Bool
  outline_color : Int32
  mut physics_ball : Int32
  rig_yaws : FixedArray[DslExpr]?
}

///|
priv struct DslCompiledPhysics {
  world : PhysicsWorld
  // [last_time, accumulator, started(0/1)] in a shared array so handle copies stay live
  state : FixedArray[Double]
}

///|
/// A fully compiled, immediately renderable .pxs scene. Owns its framebuffer,
/// scratch surface, optional Stage (2.5D/3D) and camera state.
priv struct DslScene {
  width : Int32
  height : Int32
  space : Int32
  colors : Array[DslColorPair]
  camera : DslCameraDef
  backdrops : Array[DslBackdropOp]
  entities : Array[DslCompiledEntity]
  tracks : Array[DslCompiledTrack]
  physics : DslCompiledPhysics?
  stage : Stage?
  camera_state : OrbitCamera
  surface : Surface
  scratch : Surface
  outline_color : Int32
}

///|
priv struct Compiler {
  doc : DslDocument
  colors : Array[DslColorPair]
  sprites : Array[DslNamedSprite]
  models : Array[DslCompiledModel]
  rigs : Array[DslCompiledRig]
  clips : Array[DslCompiledClip]
  mut err : DslError?
}

///|
fn compiler_has_err(c : Compiler) -> Bool {
  match c.err {
    Some(_) => true
    None => false
  }
}

///|
fn compiler_fail(
  c : Compiler,
  line : Int32,
  col : Int32,
  msg : String,
) -> Unit {
  match c.err {
    Some(_) => ()
    None => c.err = Some(DslError::new(line, col, msg))
  }
}

///|
fn dsl_char_key(ch : Char) -> String {
  let sb = StringBuilder()
  sb.write_char(ch)
  sb.to_string()
}

///|
fn dsl_parse_hex_string(cref : String) -> Int32 {
  let chars = cref.to_array()
  let n = chars.length()
  if n != 7 && n != 9 {
    return 0
  }
  let mut r = 0
  let mut g = 0
  let mut b = 0
  let mut a = 255
  let mut i = 1
  let mut digits = 0
  while i < n {
    let hv = dsl_hex_val(chars[i].to_int())
    if hv < 0 {
      return 0
    }
    if digits < 2 {
      r = r * 16 + hv
    } else if digits < 4 {
      g = g * 16 + hv
    } else if digits < 6 {
      b = b * 16 + hv
    } else {
      if digits == 6 {
        a = 0
      }
      a = a * 16 + hv
    }
    digits += 1
    i += 1
  }
  rgba(r, g, b, a)
}

///|
fn compiler_resolve_color(
  c : Compiler,
  cref : String,
  line : Int32,
  col : Int32,
) -> Int32 {
  if cref == "" {
    return 0
  }
  let chars = cref.to_array()
  if chars.length() > 0 && chars[0].to_int() == 35 {
    return dsl_parse_hex_string(cref)
  }
  for i in 0..<c.colors.length() {
    if c.colors[i].key == cref {
      return c.colors[i].color
    }
  }
  compiler_fail(c, line, col, "unknown colour '" + cref + "'")
  0
}

///|
fn compiler_optional_color(c : Compiler, cref : String) -> Int32 {
  let chars = cref.to_array()
  if chars.length() > 0 && chars[0].to_int() == 35 {
    return dsl_parse_hex_string(cref)
  }
  for i in 0..<c.colors.length() {
    if c.colors[i].key == cref {
      return c.colors[i].color
    }
  }
  rgba(26, 28, 44, 255)
}

///|
fn compiler_build_colors(c : Compiler) -> Unit {
  for p in c.doc.palettes {
    for i in 0..<p.colors.length() {
      c.colors.push({ key: p.colors[i].name, color: p.colors[i].color })
    }
  }
}

///|
fn compiler_palette_color(
  palette : DslPaletteDef,
  key : String,
) -> Int32? {
  for i in 0..<palette.colors.length() {
    if palette.colors[i].name == key {
      return Some(palette.colors[i].color)
    }
  }
  None
}

///|
fn compiler_build_sprites(c : Compiler) -> Unit {
  let mut si = 0
  while si < c.doc.sprites.length() && !compiler_has_err(c) {
    let sd = c.doc.sprites[si]
    si += 1
    if sd.rows.length() == 0 {
      compiler_fail(c, sd.line, sd.col, "sprite '" + sd.name + "' has no rows")
      continue
    }
    let w = sd.rows[0].to_array().length()
    if w <= 0 {
      compiler_fail(c, sd.line, sd.col, "sprite '" + sd.name + "' row is empty")
      continue
    }
    let mut bad = false
    for y in 0..<sd.rows.length() {
      if sd.rows[y].to_array().length() != w {
        compiler_fail(
          c, sd.line, sd.col,
          "sprite '" + sd.name + "' row " + y.to_string() + " has wrong width",
        )
        bad = true
        break
      }
    }
    if bad {
      continue
    }
    let mut palette_opt : DslPaletteDef? = None
    for pi in 0..<c.doc.palettes.length() {
      if c.doc.palettes[pi].name == sd.palette {
        palette_opt = Some(c.doc.palettes[pi])
      }
    }
    let surf = Surface::new(w, sd.rows.length())
    for y in 0..<sd.rows.length() {
      let chars = sd.rows[y].to_array()
      for x in 0..<w {
        let ch = chars[x]
        let code = ch.to_int()
        if code != 46 && code != 32 {
          let key = dsl_char_key(ch)
          let mut found = false
          let mut col = 0
          match palette_opt {
            Some(pal) => {
              match compiler_palette_color(pal, key) {
                Some(v) => {
                  found = true
                  col = v
                }
                None => ()
              }
            }
            None => ()
          }
          if !found {
            // fall back to globally merged key map for palette-less sprites
            for ci in 0..<c.colors.length() {
              if !found && c.colors[ci].key == key {
                found = true
                col = c.colors[ci].color
              }
            }
          }
          if !found {
            compiler_fail(
              c, sd.line, sd.col,
              "sprite '" + sd.name + "' uses undefined colour key '" + key + "'",
            )
            break
          }
          surf.set_pixel(x, y, col)
        }
      }
      if compiler_has_err(c) {
        break
      }
    }
    if compiler_has_err(c) {
      continue
    }
    c.sprites.push({ name: sd.name, sprite: Sprite2D::from_surface(surf) })
  }
}

///|
fn compiler_get_sprite(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> Sprite2D {
  for i in 0..<c.sprites.length() {
    if c.sprites[i].name == name {
      return c.sprites[i].sprite
    }
  }
  compiler_fail(c, line, col, "unknown sprite '" + name + "'")
  Sprite2D::new(1, 1)
}

///|
fn compiler_get_model_index(c : Compiler, name : String) -> Int32 {
  for i in 0..<c.models.length() {
    if c.models[i].name == name {
      return i
    }
  }
  -1
}

///|
fn compiler_get_model(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> DslCompiledModel {
  let idx = compiler_get_model_index(c, name)
  if idx >= 0 {
    c.models[idx]
  } else {
    compiler_fail(c, line, col, "unknown model '" + name + "'")
    {
      name: "",
      stack: SliceStack::new(1, 1, 1),
      material: StackMaterial::none(),
    }
  }
}

///|
fn compiler_get_clip_index(c : Compiler, name : String) -> Int32 {
  for i in 0..<c.clips.length() {
    if c.clips[i].name == name {
      return i
    }
  }
  -1
}

///|
fn compiler_get_material(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> StackMaterial {
  for i in 0..<c.doc.materials.length() {
    if c.doc.materials[i].name == name {
      let m = c.doc.materials[i].material
      return StackMaterial::new(m.specular, m.shine, m.rim, m.bands)
    }
  }
  compiler_fail(c, line, col, "unknown material '" + name + "'")
  StackMaterial::none()
}

///|
fn compiler_build_models(c : Compiler) -> Unit {
  let mut mi = 0
  while mi < c.doc.models.length() && !compiler_has_err(c) {
    let md = c.doc.models[mi]
    mi += 1
    let mut stack = SliceStack::new(1, 1, 1)
    let mut ok = true
    if md.kind == MODEL_SLICES {
      if md.slices.length() == 0 {
        compiler_fail(c, md.line, md.col, "model '" + md.name + "' slices list is empty")
        ok = false
      } else {
        let layers : Array[Sprite2D] = []
        let first = compiler_get_sprite(c, md.slices[0], md.line, md.col)
        if compiler_has_err(c) {
          ok = false
        } else {
          layers.push(first)
          for i in 1..<md.slices.length() {
            let sp = compiler_get_sprite(c, md.slices[i], md.line, md.col)
            if sp.width != first.width || sp.height != first.height {
              compiler_fail(
                c, md.line, md.col,
                "model '" + md.name + "' slice sprites must share dimensions",
              )
              ok = false
              break
            }
            layers.push(sp)
          }
          if ok {
            stack = stack_from_slice_sprites(FixedArray::from_array(layers))
          }
        }
      }
    } else if md.kind == MODEL_CARVE {
      let top = compiler_get_sprite(c, md.carve_top, md.line, md.col)
      let side = compiler_get_sprite(c, md.carve_side, md.line, md.col)
      let front = compiler_get_sprite(c, md.carve_front, md.line, md.col)
      let back = compiler_get_sprite(c, md.carve_back, md.line, md.col)
      if compiler_has_err(c) {
        ok = false
      } else {
        stack = carve_four_views({ top, side, front, back })
        if stack.width <= 0 || stack.height <= 0 || stack.count <= 0 {
          compiler_fail(
            c, md.line, md.col,
            "model '" + md.name + "' carve views have incompatible dimensions",
          )
          ok = false
        }
      }
    } else {
      // shape generator
      let cols : Array[Int32] = []
      for i in 0..<md.shape_colors.length() {
        cols.push(compiler_resolve_color(c, md.shape_colors[i], md.line, md.col))
      }
      if cols.length() == 0 {
        compiler_fail(c, md.line, md.col, "model '" + md.name + "' shape needs colors=(...)")
        ok = false
      }
      if compiler_has_err(c) {
        ok = false
      }
      if ok {
        let cfix = FixedArray::from_array(cols)
        if md.kind == MODEL_SPHERE {
          if md.shape_size <= 0 || md.shape_count <= 0 {
            compiler_fail(c, md.line, md.col, "sphere needs positive size and slices")
            ok = false
          } else {
            stack = slice_sphere(md.shape_size, md.shape_count, cfix, md.shape_style)
          }
        } else if md.kind == MODEL_TORUS {
          if md.shape_size <= 0 || md.shape_count <= 0 || md.shape_minor <= 0.0 {
            compiler_fail(c, md.line, md.col, "torus needs positive size, slices and minor")
            ok = false
          } else {
            stack = slice_torus(
              md.shape_size, md.shape_count, md.shape_major, md.shape_minor, cfix,
            )
          }
        } else if md.kind == MODEL_CYLINDER {
          if md.shape_size <= 0 || md.shape_count <= 0 {
            compiler_fail(c, md.line, md.col, "cylinder needs positive size and slices")
            ok = false
          } else {
            stack = slice_column(md.shape_size, md.shape_count, cfix)
          }
        } else if md.kind == MODEL_BOX {
          if md.shape_w <= 0 || md.shape_h <= 0 || md.shape_count <= 0 {
            compiler_fail(c, md.line, md.col, "box needs positive w, h and slices")
            ok = false
          } else {
            stack = slice_box(md.shape_w, md.shape_h, md.shape_count, cfix)
          }
        } else {
          if md.shape_size <= 0 || md.shape_count <= 0 {
            compiler_fail(c, md.line, md.col, "cone needs positive size and slices")
            ok = false
          } else {
            stack = slice_cone(md.shape_size, md.shape_count, cfix)
          }
        }
      }
    }
    if !ok || compiler_has_err(c) {
      continue
    }
    if md.normals {
      stack.build_normals()
    }
    if md.emissive_mode == 1 && md.emissive_strength > 0 {
      showcase_emissive_all(stack, md.emissive_strength)
    } else if md.emissive_mode == 2 && md.emissive_strength > 0 {
      let ecol = compiler_resolve_color(c, md.emissive_color, md.line, md.col)
      if !compiler_has_err(c) {
        showcase_emissive_color(stack, ecol, md.emissive_strength)
      }
    }
    if compiler_has_err(c) {
      continue
    }
    let mat = if md.material_ref != "" {
      compiler_get_material(c, md.material_ref, md.line, md.col)
    } else {
      StackMaterial::new(
        md.material.specular, md.material.shine, md.material.rim, md.material.bands,
      )
    }
    if compiler_has_err(c) {
      continue
    }
    c.models.push({ name: md.name, stack, material: mat })
  }
}

///|
fn compiler_get_rig_index(c : Compiler, name : String) -> Int32 {
  for i in 0..<c.rigs.length() {
    if c.rigs[i].name == name {
      return i.to_int()
    }
  }
  -1
}

///|
fn compiler_build_rigs(c : Compiler) -> Unit {
  let mut ri = 0
  while ri < c.doc.rigs.length() && !compiler_has_err(c) {
    let rd = c.doc.rigs[ri]
    ri += 1
    if rd.parts.length() == 0 {
      compiler_fail(c, rd.line, rd.col, "rig '" + rd.name + "' has no parts")
      continue
    }
    let n = rd.parts.length()
    let parts = FixedArray::make(
      n,
      RigPart::new(SliceStack::new(1, 1, 1), -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
    )
    let yaws : Array[DslExpr] = []
    let mut ok = true
    let mut i = 0
    while i < n && ok && !compiler_has_err(c) {
      let pd = rd.parts[i]
      if pd.name == "" {
        compiler_fail(c, pd.line, pd.col, "rig part needs a name")
        ok = false
        break
      }
      let mut j = 0
      while j < i {
        if rd.parts[j].name == pd.name {
          compiler_fail(
            c, pd.line, pd.col,
            "rig '" + rd.name + "' has duplicate part '" + pd.name + "'",
          )
          ok = false
        }
        j += 1
      }
      if !ok {
        break
      }
      let m = compiler_get_model(c, pd.model, pd.line, pd.col)
      if compiler_has_err(c) {
        ok = false
        break
      }
      let mut parent_idx = -1
      if pd.parent != "" {
        let mut j2 = 0
        while j2 < i {
          if rd.parts[j2].name == pd.parent {
            parent_idx = j2.to_int()
          }
          j2 += 1
        }
        if parent_idx < 0 {
          compiler_fail(
            c, pd.line, pd.col,
            "rig '" + rd.name + "' parent '" + pd.parent +
            "' must be declared before part '" + pd.name + "'",
          )
          ok = false
          break
        }
      }
      let part = RigPart::new(
        m.stack, parent_idx, pd.offset_x, pd.offset_y, pd.offset_z, pd.pivot_x,
        pd.pivot_y, 0.0,
      )
      part.set_material(m.material)
      parts[i] = part
      yaws.push(pd.yaw)
      i += 1
    }
    if ok && !compiler_has_err(c) {
      c.rigs.push({ name: rd.name, rig: Rig::new(parts), yaws: FixedArray::from_array(yaws) })
    }
  }
}

///|
fn compiler_build_clips(c : Compiler) -> Unit {
  let mut ci = 0
  while ci < c.doc.clips.length() && !compiler_has_err(c) {
    let cd = c.doc.clips[ci]
    ci += 1
    if cd.frames.length() == 0 {
      compiler_fail(c, cd.line, cd.col, "clip '" + cd.name + "' has no frames")
      continue
    }
    if cd.durations.length() != cd.frames.length() {
      compiler_fail(
        c, cd.line, cd.col,
        "clip '" + cd.name + "' needs one duration per frame",
      )
      continue
    }
    let mut dur_ok = true
    for i in 0..<cd.durations.length() {
      if cd.durations[i] <= 0.0 {
        compiler_fail(c, cd.line, cd.col, "clip durations must be positive")
        dur_ok = false
        break
      }
    }
    if !dur_ok {
      continue
    }
    let durs = FixedArray::from_array(cd.durations)
    // is frame 0 a sprite or a model?
    let mut sprite_idx = -1
    for i in 0..<c.sprites.length() {
      if c.sprites[i].name == cd.frames[0] {
        sprite_idx = i.to_int()
      }
    }
    let model_idx = compiler_get_model_index(c, cd.frames[0])
    if sprite_idx >= 0 {
      let frames = FixedArray::make(cd.frames.length(), Sprite2D::new(1, 1))
      for i in 0..<cd.frames.length() {
        let sp = compiler_get_sprite(c, cd.frames[i], cd.line, cd.col)
        frames[i] = sp
      }
      if !compiler_has_err(c) {
        c.clips.push({
          name: cd.name,
          frames: DslClipSprites(frames),
          durations: durs,
          loop_mode: cd.loop_mode,
          default_material: StackMaterial::none(),
        })
      }
    } else if model_idx >= 0 {
      let frames = FixedArray::make(cd.frames.length(), SliceStack::new(1, 1, 1))
      let first_model = c.models[model_idx]
      for i in 0..<cd.frames.length() {
        let m = compiler_get_model(c, cd.frames[i], cd.line, cd.col)
        frames[i] = m.stack
      }
      if !compiler_has_err(c) {
        c.clips.push({
          name: cd.name,
          frames: DslClipModels(frames),
          durations: durs,
          loop_mode: cd.loop_mode,
          default_material: first_model.material,
        })
      }
    } else {
      compiler_fail(
        c, cd.line, cd.col,
        "clip '" + cd.name + "' frame '" + cd.frames[0] + "' not found",
      )
    }
  }
}

///|
fn compiler_apply_material(
  c : Compiler,
  base : StackMaterial,
  e : DslEntityDef,
  line : Int32,
  col : Int32,
) -> StackMaterial {
  let mut mat = base
  if e.material_ref != "" {
    mat = compiler_get_material(c, e.material_ref, line, col)
  }
  if e.material_custom {
    mat = StackMaterial::new(
      e.material.specular, e.material.shine, e.material.rim, e.material.bands,
    )
  }
  mat
}

///|
fn compiler_find_entity(entities : Array[DslCompiledEntity], name : String) -> Int32 {
  for i in 0..<entities.length() {
    if entities[i].name == name {
      return i.to_int()
    }
  }
  -1
}

///|
fn dsl_compile_scene(
  c : Compiler,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslError] {
  if c.doc.scenes.length() == 0 {
    return Err(DslError::new(1, 1, "no scene declaration found in .pxs source"))
  }
  if c.doc.scenes.length() > 1 {
    let s2 = c.doc.scenes[1]
    return Err(
      DslError::new(
        s2.line, s2.col,
        "v0 .pxs supports one scene per source (found " +
        c.doc.scenes.length().to_string() + ")",
      ),
    )
  }
  let sd = c.doc.scenes[0]
  let width = if override_w > 0 { override_w } else { sd.width }
  let height = if override_h > 0 { override_h } else { sd.height }
  if width <= 0 || height <= 0 || width > 2048 || height > 2048 {
    return Err(
      DslError::new(sd.line, sd.col, "scene size must be 1..2048 pixels"),
    )
  }
  // outline colour default: palette key "ink" or engine ink
  let outline_color = compiler_optional_color(c, "ink")
  let mut stage_opt : Stage? = None
  if sd.space != SPACE_2D {
    let light : StackLight = {
      x: sd.light.x,
      y: sd.light.y,
      z: sd.light.z,
      ambient: sd.light.ambient,
    }
    stage_opt = Some(Stage::new(light))
  }
  let entities : Array[DslCompiledEntity] = []
  let mut ei = 0
  while ei < sd.entities.length() && !compiler_has_err(c) {
    let e = sd.entities[ei]
    ei += 1
    let out_color = if !e.outlined || e.outline_key == "" {
      outline_color
    } else {
      compiler_resolve_color(c, e.outline_key, e.line, e.col)
    }
    if compiler_has_err(c) {
      continue
    }
    let mut model_frames : FixedArray[SliceStack]? = None
    let mut sprite_frames : FixedArray[Sprite2D]? = None
    let mut rig_opt : Rig? = None
    let mut rig_yaws_opt : FixedArray[DslExpr]? = None
    let mut durations = FixedArray::from_array([1.0])
    let mut loop_mode = LOOP_LOOP
    let mut base_mat = StackMaterial::none()
    if sd.space == SPACE_2D {
      if e.rig != "" {
        compiler_fail(c, e.line, e.col, "2d scene does not support rig entities")
        continue
      }
      if e.clip != "" {
        let ci = compiler_get_clip_index(c, e.clip)
        if ci < 0 {
          compiler_fail(c, e.line, e.col, "unknown clip '" + e.clip + "'")
          continue
        }
        let cl = c.clips[ci]
        match cl.frames {
          DslClipSprites(f) => sprite_frames = Some(f)
          DslClipModels(_) => {
            compiler_fail(c, e.line, e.col, "2d entity clip must contain sprites")
            continue
          }
        }
        durations = cl.durations
        loop_mode = cl.loop_mode
      } else if e.sprite != "" {
        let sp = compiler_get_sprite(c, e.sprite, e.line, e.col)
        if compiler_has_err(c) {
          continue
        }
        sprite_frames = Some(FixedArray::from_array([sp]))
      } else {
        compiler_fail(c, e.line, e.col, "2d entity '" + e.name + "' needs sprite or clip")
        continue
      }
    } else {
      if e.rig != "" {
        let ri = compiler_get_rig_index(c, e.rig)
        if ri < 0 {
          compiler_fail(c, e.line, e.col, "unknown rig '" + e.rig + "'")
          continue
        }
        let cr = c.rigs[ri]
        let rig_copy = cr.rig.clone()
        if e.material_ref != "" || e.material_custom {
          let mat = compiler_apply_material(c, StackMaterial::none(), e, e.line, e.col)
          if compiler_has_err(c) {
            continue
          }
          for pi in 0..<rig_copy.parts.length() {
            rig_copy.parts[pi].set_material(mat)
          }
        }
        rig_opt = Some(rig_copy)
        rig_yaws_opt = Some(cr.yaws)
      } else if e.clip != "" {
        let ci = compiler_get_clip_index(c, e.clip)
        if ci < 0 {
          compiler_fail(c, e.line, e.col, "unknown clip '" + e.clip + "'")
          continue
        }
        let cl = c.clips[ci]
        durations = cl.durations
        loop_mode = cl.loop_mode
        base_mat = cl.default_material
        match cl.frames {
          DslClipSprites(f) => sprite_frames = Some(f)
          DslClipModels(f) => model_frames = Some(f)
        }
      } else if e.model != "" {
        let m = compiler_get_model(c, e.model, e.line, e.col)
        if compiler_has_err(c) {
          continue
        }
        model_frames = Some(FixedArray::from_array([m.stack]))
        base_mat = m.material
      } else if e.sprite != "" {
        let sp = compiler_get_sprite(c, e.sprite, e.line, e.col)
        if compiler_has_err(c) {
          continue
        }
        sprite_frames = Some(FixedArray::from_array([sp]))
      } else {
        compiler_fail(
          c, e.line, e.col,
          "entity '" + e.name + "' needs model, sprite or clip",
        )
        continue
      }
    }
    let mut stage_idx = -1
    if sd.space != SPACE_2D {
      let mat = compiler_apply_material(c, base_mat, e, e.line, e.col)
      if compiler_has_err(c) {
        continue
      }
      let se = match rig_opt {
        Some(rig) => StageEntity::from_rig(rig)
        None => match model_frames {
          Some(frames) => {
            let clip = StackClip::new(frames, durations, loop_mode)
            StageEntity::from_clip(clip)
          }
          None => match sprite_frames {
            Some(frames) => StageEntity::from_sprite_clip(frames, durations, loop_mode)
            None => StageEntity::new(SliceStack::new(1, 1, 1))
          }
        }
      }
      se.set_material(mat)
      se.set_outlined(e.outlined)
      se.set_lit(e.lit)
      match stage_opt {
        Some(st) => {
          stage_idx = st.add(se)
          if stage_idx < 0 {
            compiler_fail(c, e.line, e.col, "too many entities for Stage")
            continue
          }
        }
        None => ()
      }
    }
    let ce : DslCompiledEntity = {
      name: e.name,
      model_frames,
      sprite_frames,
      durations,
      loop_mode,
      stage_index: stage_idx,
      x: e.x,
      y: e.y,
      z: e.z,
      yaw: e.yaw,
      pitch: e.pitch,
      roll: e.roll,
      sway_x: e.sway_x,
      sway_phase: e.sway_phase,
      scale: e.scale,
      spacing: e.spacing,
      shadow: e.shadow,
      shadow_alpha: e.shadow_alpha,
      sort_bias: e.sort_bias,
      outlined: e.outlined,
      flip_x: e.flip_x,
      outline_color: out_color,
      physics_ball: -1,
      rig_yaws: rig_yaws_opt,
    }
    entities.push(ce)
  }
  if compiler_has_err(c) {
    return Err(c.err.unwrap_or(DslError::new(1, 1, "compile error")))
  }
  let tracks : Array[DslCompiledTrack] = []
  let mut ti = 0
  while ti < sd.tracks.length() {
    let td = sd.tracks[ti]
    ti += 1
    let idx = compiler_find_entity(entities, td.target)
    if idx < 0 {
      return Err(
        DslError::new(
          td.line, td.col,
          "track target entity '" + td.target + "' not found",
        ),
      )
    }
    tracks.push({ entity_index: idx, events: FixedArray::from_array(td.events) })
  }
  let mut compiled_physics : DslCompiledPhysics? = None
  match sd.physics {
    Some(ph) => {
      if sd.space == SPACE_2D {
        return Err(
          DslError::new(ph.line, ph.col, "physics is only supported in 2.5d/3d scenes"),
        )
      }
      if ph.xmin >= ph.xmax || ph.ymin >= ph.ymax || ph.zmin >= ph.zmax {
        return Err(
          DslError::new(ph.line, ph.col, "physics bounds min must be < max on every axis"),
        )
      }
      if ph.gravity < 0.0 {
        return Err(DslError::new(ph.line, ph.col, "physics gravity must be >= 0"))
      }
      let world = PhysicsWorld::new(
        ph.xmin, ph.xmax, ph.ymin, ph.ymax, ph.zmin, ph.zmax, ph.gravity,
      )
      let mut bi = 0
      while bi < ph.balls.length() {
        let bd = ph.balls[bi]
        bi += 1
        if bd.radius <= 0.0 {
          return Err(DslError::new(bd.line, bd.col, "physics ball radius must be positive"))
        }
        let eidx = compiler_find_entity(entities, bd.entity)
        if eidx < 0 {
          return Err(
            DslError::new(
              bd.line, bd.col, "physics ball entity '" + bd.entity + "' not found",
            ),
          )
        }
        let ce = entities[eidx]
        if ce.stage_index < 0 {
          return Err(
            DslError::new(
              bd.line, bd.col, "physics ball entity must be a 2.5d/3d entity",
            ),
          )
        }
        if ce.physics_ball >= 0 {
          return Err(
            DslError::new(
              bd.line, bd.col, "entity '" + bd.entity + "' already has a physics ball",
            ),
          )
        }
        let px = dsl_eval(ce.x, 0.0, 0.0)
        let py = dsl_eval(ce.y, 0.0, 0.0)
        let pz = dsl_eval(ce.z, 0.0, 0.0)
        let ball = PhysBall::new(px, py, pz, bd.radius, bd.restitution)
        ball.set_velocity(bd.vx, bd.vy, bd.vz)
        let widx = world.add(ball)
        entities[eidx].physics_ball = widx
      }
      compiled_physics = Some({
        world,
        state: FixedArray::make(3, 0.0),
      })
    }
    None => ()
  }
  let cam = sd.camera
  let cam0 = OrbitCamera::new(
    dsl_eval(cam.origin_x, 0.0, 0.0),
    dsl_eval(cam.origin_y, 0.0, 0.0),
    dsl_eval(cam.yaw, 0.0, 0.0),
    dsl_eval(cam.elevation, 0.0, 0.0),
    dsl_eval(cam.zoom, 0.0, 0.0),
  )
  cam0.set_target(dsl_eval(cam.target_x, 0.0, 0.0), dsl_eval(cam.target_y, 0.0, 0.0))
  let backdrops : Array[DslBackdropOp] = []
  for i in 0..<sd.backdrops.length() {
    backdrops.push(sd.backdrops[i])
  }
  let scene : DslScene = {
    width,
    height,
    space: sd.space,
    colors: c.colors,
    camera: sd.camera,
    backdrops,
    entities,
    tracks,
    physics: compiled_physics,
    stage: stage_opt,
    camera_state: cam0,
    surface: Surface::new(width, height),
    scratch: Surface::new(width, height),
    outline_color,
  }
  Ok(scene)
}

///|
fn dsl_compile_source(
  source : String,
  override_w : Int32,
  override_h : Int32,
) -> Result[DslScene, DslError] {
  match dsl_parse(source) {
    Err(e) => Err(e)
    Ok(doc) => {
      let c : Compiler = {
        doc,
        colors: [],
        sprites: [],
        models: [],
        rigs: [],
        clips: [],
        err: None,
      }
      compiler_build_colors(c)
      compiler_build_sprites(c)
      if !compiler_has_err(c) {
        compiler_build_models(c)
      }
      if !compiler_has_err(c) {
        compiler_build_rigs(c)
      }
      if !compiler_has_err(c) {
        compiler_build_clips(c)
      }
      match c.err {
        Some(e) => Err(e)
        None => dsl_compile_scene(c, override_w, override_h)
      }
    }
  }
}
