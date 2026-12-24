///|
fn dsl_generator_kind_from_name(name : String) -> DslGeneratorKind? {
  if name == "turntable" ||
    name == "slice_lab" ||
    name == "sprite_tokens" ||
    name == "four_view_forge" ||
    name == "rig_lab" ||
    name == "palette_blend" ||
    name == "pattern_lab" ||
    name == "snapshot_lab" ||
    name == "timeline_lab" ||
    name == "math_graphics" ||
    name == "field_kit" ||
    name == "warp_graph" ||
    name == "curve_core" ||
    name == "sdf_atlas" ||
    name == "slice_pbr" ||
    name == "transmittance" ||
    name == "fourier_contour" ||
    name == "grammar_turtle" ||
    name == "grid_laplacian" ||
    name == "projective_geometry" ||
    name == "fractal_flames" ||
    name == "pixel_hq" {
    Some(DslGeneratorLabs)
  } else if name == "blackhole" {
    Some(DslGeneratorBlackhole)
  } else if name == "creature_lab" {
    Some(DslGeneratorCreature)
  } else if name == "vfx_gallery" {
    Some(DslGeneratorVfxGallery)
  } else if name == "vfx_inspector" {
    Some(DslGeneratorVfxInspector)
  } else if name == "showcase_studio" ||
    name == "showcase_gallery" ||
    name == "showcase_orrery" ||
    name == "showcase_physics" ||
    name == "showcase_atmosphere" ||
    name == "showcase_solar" ||
    name == "showcase_city" {
    Some(DslGeneratorShowcase)
  } else {
    None
  }
}

///|
fn dsl_generator_field_type(
  kind : DslGeneratorKind,
  field : String,
) -> Int32 {
  match kind {
    DslGeneratorLabs =>
      if field == "seed" || field == "speed" {
        DSL_PARAM_NUMBER
      } else {
        -1
      }
    DslGeneratorBlackhole =>
      if field == "mass" || field == "spin" || field == "seed" {
        DSL_PARAM_NUMBER
      } else {
        -1
      }
    DslGeneratorCreature =>
      if field == "view" ||
        field == "creature" ||
        field == "clip" ||
        field == "action" ||
        field == "effect" {
        DSL_PARAM_ENUM
      } else if field == "yaw" ||
        field == "style" ||
        field == "tones" ||
        field == "status" ||
        field == "status_intensity" ||
        field == "seed" {
        DSL_PARAM_NUMBER
      } else {
        -1
      }
    DslGeneratorVfxGallery =>
      if field == "category" {
        DSL_PARAM_ENUM
      } else if field == "page" ||
        field == "selected" ||
        field == "seed" ||
        field == "clarity" {
        DSL_PARAM_NUMBER
      } else {
        -1
      }
    DslGeneratorVfxInspector =>
      if field == "effect" || field == "seed" {
        DSL_PARAM_NUMBER
      } else {
        -1
      }
    DslGeneratorShowcase =>
      if field == "speed" || field == "phase" {
        DSL_PARAM_NUMBER
      } else {
        -1
      }
  }
}

///|
fn dsl_generator_enum_values(
  kind : DslGeneratorKind,
  field : String,
) -> Array[String] {
  if kind.code() == DslGeneratorCreature.code() && field == "view" {
    ["stage", "pipeline", "motion", "palette", "action", "effect"]
  } else if kind.code() == DslGeneratorCreature.code() && field == "creature" {
    [
      "traveler", "fox", "bird", "koi", "beetle", "sapling", "serpent",
      "mirehopper", "veilwing", "gatekeeper",
    ]
  } else if kind.code() == DslGeneratorCreature.code() && field == "clip" {
    ["idle", "walk"]
  } else if kind.code() == DslGeneratorCreature.code() && field == "action" {
    [
      "strike", "pounce", "dive", "dash", "charge", "seed_shot",
      "serpent_strike", "croak", "wing_slash", "ground_slam",
    ]
  } else if kind.code() == DslGeneratorCreature.code() && field == "effect" {
    [
      "hit_spark", "sword_slash", "shield_block", "frost_nova", "lightning",
      "fire_pillar",
    ]
  } else if kind.code() == DslGeneratorVfxGallery.code() && field == "category" {
    [
      "critters", "fire", "water", "weather", "ice", "lightning", "arcane",
      "holy", "shadow", "nature", "scifi", "ui", "transitions", "moves",
      "melee", "impacts", "projectiles", "status", "spawn", "pickups", "all",
    ]
  } else {
    []
  }
}

///|
fn dsl_generator_required_fields(
  kind : DslGeneratorKind,
  view : Int32,
) -> Array[String] {
  match kind {
    DslGeneratorLabs => ["seed", "speed"]
    DslGeneratorBlackhole => ["mass", "spin", "seed"]
    DslGeneratorCreature =>
      if view == 0 || view == 1 {
        ["view", "creature", "clip", "yaw", "style", "tones"]
      } else if view == 2 {
        ["view", "creature", "style", "tones"]
      } else if view == 3 {
        ["view", "creature"]
      } else if view == 4 {
        [
          "view", "creature", "action", "yaw", "style", "tones", "status",
          "status_intensity",
        ]
      } else {
        ["view", "effect", "seed"]
      }
    DslGeneratorVfxGallery => [
      "category", "page", "selected", "seed", "clarity",
    ]
    DslGeneratorVfxInspector => ["effect", "seed"]
    DslGeneratorShowcase => []
  }
}

///|
fn dsl_generator_allowed_fields(
  kind : DslGeneratorKind,
  view : Int32,
) -> Array[String] {
  match kind {
    DslGeneratorCreature =>
      if view == 0 || view == 1 {
        ["view", "creature", "clip", "yaw", "style", "tones"]
      } else if view == 2 {
        ["view", "creature", "style", "tones"]
      } else if view == 3 {
        ["view", "creature"]
      } else if view == 4 {
        [
          "view", "creature", "action", "yaw", "style", "tones", "status",
          "status_intensity",
        ]
      } else {
        ["view", "effect", "seed"]
      }
    _ => dsl_generator_required_fields(kind, view)
  }
}
