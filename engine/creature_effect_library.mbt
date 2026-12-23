///|
/// Six palette-local effect ramps: hot core, fire, frost, arcane, smoke and
/// earthy debris. Hard pixels always index these ramps; light stays separate.
let g_creature_effect_ramps : FixedArray[FixedArray[Int32]] = FixedArray::from_array([
  creature_ramp(rgb(255, 244, 198)),
  creature_ramp(rgb(255, 112, 48)),
  creature_ramp(rgb(112, 206, 242)),
  creature_ramp(rgb(174, 138, 255)),
  creature_ramp(rgb(70, 62, 92)),
  creature_ramp(rgb(160, 90, 60)),
])

///|
pub fn creature_effect_palette() -> FixedArray[FixedArray[Int32]] {
  g_creature_effect_ramps
}

///|
let g_creature_effects : Array[CreatureEffect] = []

///|
fn build_creature_effects() -> Unit {
  g_creature_effects.push(
    CreatureEffect::make(
      0,
      "HIT SPARK",
      500,
      CREATURE_EFFECT_FPS,
      FixedArray::from_array([
        CreatureEffectEvent::make("release", 0),
        CreatureEffectEvent::make("impact", 25),
        CreatureEffectEvent::make("cool", 90),
      ]),
    ),
  )
  g_creature_effects.push(
    CreatureEffect::make(
      1,
      "SWORD SLASH",
      750,
      CREATURE_EFFECT_FPS,
      FixedArray::from_array([
        CreatureEffectEvent::make("release", 0),
        CreatureEffectEvent::make("edge", 60),
        CreatureEffectEvent::make("hold", 120),
        CreatureEffectEvent::make("trail", 360),
      ]),
    ),
  )
  g_creature_effects.push(
    CreatureEffect::make(
      2,
      "SHIELD BLOCK",
      1100,
      CREATURE_EFFECT_FPS,
      FixedArray::from_array([
        CreatureEffectEvent::make("impact", 0),
        CreatureEffectEvent::make("ripple", 80),
        CreatureEffectEvent::make("crack", 200),
      ]),
    ),
  )
  g_creature_effects.push(
    CreatureEffect::make(
      3,
      "FROST NOVA",
      3400,
      CREATURE_EFFECT_FPS,
      FixedArray::from_array([
        CreatureEffectEvent::make("charge", 0),
        CreatureEffectEvent::make("release", 420),
        CreatureEffectEvent::make("impact", 900),
        CreatureEffectEvent::make("hold", 1950),
        CreatureEffectEvent::make("melt", 2650),
      ]),
    ),
  )
  g_creature_effects.push(
    CreatureEffect::make(
      4,
      "LIGHTNING STRIKE",
      3000,
      CREATURE_EFFECT_FPS,
      FixedArray::from_array([
        CreatureEffectEvent::make("charge", 0),
        CreatureEffectEvent::make("leader", 1800),
        CreatureEffectEvent::make("stroke", 2100),
        CreatureEffectEvent::make("restrike", 2250),
        CreatureEffectEvent::make("cool", 2600),
      ]),
    ),
  )
  g_creature_effects.push(
    CreatureEffect::make(
      5,
      "FIRE PILLAR",
      4000,
      CREATURE_EFFECT_FPS,
      FixedArray::from_array([
        CreatureEffectEvent::make("ignite", 0),
        CreatureEffectEvent::make("roar", 600),
        CreatureEffectEvent::make("collapse", 3000),
        CreatureEffectEvent::make("smoke", 3600),
      ]),
    ),
  )
}

///|
pub fn creature_effect_library() -> FixedArray[CreatureEffect] {
  if g_creature_effects.length() == 0 {
    build_creature_effects()
  }
  FixedArray::from_array(g_creature_effects)
}

///|
pub fn creature_effect_at(index : Int32) -> CreatureEffect? {
  let effects = creature_effect_library()
  if index < 0 || index >= effects.length() {
    None
  } else {
    Some(effects[index])
  }
}
