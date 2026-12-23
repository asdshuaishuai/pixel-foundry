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
fn compiler_find_rig(c : Compiler, name : String) -> DslCompiledRig? {
  let idx = compiler_get_rig_index(c, name)
  if idx >= 0 {
    Some(c.rigs[idx])
  } else {
    None
  }
}

///|
fn compiler_declares_rig(c : Compiler, name : String) -> Bool {
  for rig in c.doc.rigs {
    if rig.name == name {
      return true
    }
  }
  match compiler_find_rig(c, name) {
    Some(_) => true
    None => false
  }
}

///|
fn compiler_try_get_rig(
  c : Compiler,
  name : String,
  line : Int32,
  col : Int32,
) -> DslCompiledRig? {
  match compiler_find_rig(c, name) {
    Some(rig) => Some(rig)
    None => {
      if !compiler_declares_rig(c, name) {
        compiler_fail(c, line, col, "unknown rig '" + name + "'")
      }
      None
    }
  }
}

///|
fn compiler_build_rigs(c : Compiler) -> Unit {
  let mut ri = 0
  while ri < c.doc.rigs.length() {
    let rd = c.doc.rigs[ri]
    ri += 1
    compiler_generation_begin(c)
    let alloc_start = c.alloc_bytes
    let error_start = compiler_error_count(c)
    if rd.parts.length() == 0 {
      compiler_fail(c, rd.line, rd.col, "rig '" + rd.name + "' has no parts")
      continue
    }
    let n = rd.parts.length()
    // Placeholder stacks, yaw expressions and RigPart slots.
    let alloc = n.to_int64() * 76L
    if !compiler_charge_alloc(
        c,
        alloc,
        rd.line,
        rd.col,
        "rig '" + rd.name + "'",
      ) {
      continue
    }
    let parts = FixedArray::make(
      n,
      RigPart::new(SliceStack::new(1, 1, 1), -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
    )
    let yaws : Array[DslExpr] = []
    let mut ok = true
    let mut i = 0
    while i < n && ok {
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
            c,
            pd.line,
            pd.col,
            "rig '" + rd.name + "' has duplicate part '" + pd.name + "'",
          )
          ok = false
        }
        j += 1
      }
      if !ok {
        break
      }
      let m = compiler_try_get_model(c, pd.model, pd.line, pd.col)
      match m {
        None => {
          ok = false
          break
        }
        Some(model) => {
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
                c,
                pd.line,
                pd.col,
                "rig '" +
                rd.name +
                "' parent '" +
                pd.parent +
                "' must be declared before part '" +
                pd.name +
                "'",
              )
              ok = false
              break
            }
          }
          let part = RigPart::new(
            model.stack,
            parent_idx,
            pd.offset_x,
            pd.offset_y,
            pd.offset_z,
            pd.pivot_x,
            pd.pivot_y,
            0.0,
          )
          part.set_material(model.material)
          parts[i] = part
          yaws.push(pd.yaw)
          i += 1
        }
      }
    }
    if ok && !compiler_failed_since(c, error_start) {
      c.rigs.push({
        name: rd.name,
        origin: compiler_source_origin(c),
        rig: Rig::new(parts),
        yaws: FixedArray::from_array(yaws),
        alloc_bytes: c.alloc_bytes - alloc_start,
        alloc_peak_bytes: c.generation_bytes,
      })
    }
  }
}

///|
fn compiler_find_clip(c : Compiler, name : String) -> DslCompiledClip? {
  let idx = compiler_get_clip_index(c, name)
  if idx >= 0 {
    Some(c.clips[idx])
  } else {
    None
  }
}

///|
fn compiler_declares_clip(c : Compiler, name : String) -> Bool {
  for clip in c.doc.clips {
    if clip.name == name {
      return true
    }
  }
  match compiler_find_clip(c, name) {
    Some(_) => true
    None => false
  }
}

///|
fn compiler_build_clips(c : Compiler) -> Unit {
  let mut ci = 0
  while ci < c.doc.clips.length() {
    let cd = c.doc.clips[ci]
    ci += 1
    compiler_generation_begin(c)
    let alloc_start = c.alloc_bytes
    let error_start = compiler_error_count(c)
    if cd.frames.length() == 0 {
      compiler_fail(c, cd.line, cd.col, "clip '" + cd.name + "' has no frames")
      continue
    }
    if cd.durations.length() != cd.frames.length() {
      compiler_fail(
        c,
        cd.line,
        cd.col,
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
    let sprite_idx = match compiler_find_sprite(c, cd.frames[0]) {
      Some(_) => 1
      None => 0
    }
    let model_idx = compiler_get_model_index(c, cd.frames[0])
    if sprite_idx == 0 && model_idx < 0 {
      let declared = compiler_declares_sprite(c, cd.frames[0]) ||
        compiler_declares_model(c, cd.frames[0])
      if !declared {
        compiler_fail(
          c,
          cd.line,
          cd.col,
          "clip '" + cd.name + "' frame '" + cd.frames[0] + "' not found",
        )
      }
      continue
    }
    let frame_count = cd.frames.length()
    let alloc = frame_count.to_int64() * 24L
    if !compiler_charge_alloc(
        c,
        alloc,
        cd.line,
        cd.col,
        "clip '" + cd.name + "'",
      ) {
      continue
    }
    if sprite_idx > 0 {
      let frames = FixedArray::make(frame_count, Sprite2D::new(1, 1))
      let mut frames_ok = true
      for i in 0..<frame_count {
        match compiler_try_get_sprite(c, cd.frames[i], cd.line, cd.col) {
          Some(sp) => frames[i] = sp
          None => {
            frames_ok = false
            break
          }
        }
      }
      if frames_ok && !compiler_failed_since(c, error_start) {
        c.clips.push({
          name: cd.name,
          origin: compiler_source_origin(c),
          frames: DslClipSprites(frames),
          durations: durs,
          loop_mode: cd.loop_mode,
          default_material: StackMaterial::none(),
          alloc_bytes: c.alloc_bytes - alloc_start,
          alloc_peak_bytes: c.generation_bytes,
        })
      }
    } else {
      let frames = FixedArray::make(frame_count, SliceStack::new(1, 1, 1))
      let first_model = c.models[model_idx]
      let mut frames_ok = true
      for i in 0..<frame_count {
        match compiler_try_get_model(c, cd.frames[i], cd.line, cd.col) {
          Some(m) => frames[i] = m.stack
          None => {
            frames_ok = false
            break
          }
        }
      }
      if frames_ok && !compiler_failed_since(c, error_start) {
        c.clips.push({
          name: cd.name,
          origin: compiler_source_origin(c),
          frames: DslClipModels(frames),
          durations: durs,
          loop_mode: cd.loop_mode,
          default_material: first_model.material,
          alloc_bytes: c.alloc_bytes - alloc_start,
          alloc_peak_bytes: c.generation_bytes,
        })
      }
    }
  }
}
