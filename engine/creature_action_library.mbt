///|
/// Authored one-shot actions, kept separate from the looping clip registry.
let g_creature_actions : Array[CreatureAction] = []

///|
fn build_traveler_action() -> CreatureAction {
  CreatureAction::make(
    "STRIKE",
    CREATURE_TRAVELER,
    32,
    10,
    4,
    FixedArray::from_array([
      CreatureActionKey::make(4, 0, CREATURE_CHANNEL_ANGLE, -0.10, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 17, CREATURE_CHANNEL_ANGLE, -0.55, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 20, CREATURE_CHANNEL_ANGLE, 0.20, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(8, 0, CREATURE_CHANNEL_ANGLE, -0.16, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 17, CREATURE_CHANNEL_ANGLE, -0.90, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 18, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(10, 0, CREATURE_CHANNEL_ANGLE, 0.18, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 17, CREATURE_CHANNEL_ANGLE, 1.15, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 18, CREATURE_CHANNEL_ANGLE, 0.45, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 20, CREATURE_CHANNEL_ANGLE, 0.35, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(13, 0, CREATURE_CHANNEL_ANGLE, 0.10, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(13, 17, CREATURE_CHANNEL_ANGLE, 0.85, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(20, 0, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(20, 17, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(20, 18, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(20, 20, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(28, 34, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(28, 35, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(28, 36, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.6, -0.15, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(8, -1.0, -0.25, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(10, 1.8, 0.15, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(13, 2.2, 0.05, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(22, 0.8, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(30, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
    ]),
    CREATURE_ACTION_VFX_IMPACT,
    11,
    19,
    1.0,
    0.0,
    3,
    4,
  )
}

///|
fn build_fox_action() -> CreatureAction {
  CreatureAction::make(
    "POUNCE",
    CREATURE_FOX,
    32,
    14,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(4, 0, CREATURE_CHANNEL_ANGLE, 0.08, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 23, CREATURE_CHANNEL_ANGLE, -0.25, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(4, 26, CREATURE_CHANNEL_ANGLE, -0.25, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(7, 0, CREATURE_CHANNEL_ANGLE, -0.08, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(7, 14, CREATURE_CHANNEL_ANGLE, -0.20, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(10, 0, CREATURE_CHANNEL_ANGLE, -0.18, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 17, CREATURE_CHANNEL_ANGLE, 0.75, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 20, CREATURE_CHANNEL_ANGLE, 0.75, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 23, CREATURE_CHANNEL_ANGLE, -0.45, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 26, CREATURE_CHANNEL_ANGLE, -0.45, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(14, 0, CREATURE_CHANNEL_ANGLE, 0.12, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(14, 17, CREATURE_CHANNEL_ANGLE, 0.45, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(14, 20, CREATURE_CHANNEL_ANGLE, 0.45, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(14, 23, CREATURE_CHANNEL_ANGLE, -0.20, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(14, 26, CREATURE_CHANNEL_ANGLE, -0.20, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(17, 0, CREATURE_CHANNEL_GAIN, -0.08, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(22, 0, CREATURE_CHANNEL_GAIN, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(22, 0, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(22, 17, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(22, 20, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(22, 23, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(22, 26, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.4, -1.1, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(7, -0.8, -1.7, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(10, 0.8, 3.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(14, 2.0, 0.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(17, 2.2, -0.45, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(25, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_DEBRIS,
    23,
    19,
    1.0,
    0.0,
    1,
    3,
  )
}

///|
fn build_bird_action() -> CreatureAction {
  CreatureAction::make(
    "DIVE",
    CREATURE_BIRD,
    32,
    16,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(4, 0, CREATURE_CHANNEL_ANGLE, -0.08, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 12, CREATURE_CHANNEL_ANGLE, 0.45, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(4, 17, CREATURE_CHANNEL_ANGLE, 0.45, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(8, 0, CREATURE_CHANNEL_ANGLE, -0.22, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 12, CREATURE_CHANNEL_ANGLE, 0.75, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 17, CREATURE_CHANNEL_ANGLE, 0.75, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(12, 0, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 12, CREATURE_CHANNEL_ANGLE, -0.55, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 17, CREATURE_CHANNEL_ANGLE, -0.55, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 0, CREATURE_CHANNEL_ANGLE, 0.12, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 12, CREATURE_CHANNEL_ANGLE, 0.65, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 17, CREATURE_CHANNEL_ANGLE, 0.65, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(24, 0, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(24, 12, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(24, 17, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.4, 0.8, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(8, -0.6, 2.2, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(12, 1.2, 1.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(16, 3.0, 0.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(20, 2.2, 0.3, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(29, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_DEBRIS,
    31,
    27,
    1.0,
    0.0,
    1,
    4,
  )
}

///|
fn build_koi_action() -> CreatureAction {
  CreatureAction::make(
    "DASH",
    CREATURE_KOI,
    28,
    12,
    2,
    FixedArray::from_array([
      CreatureActionKey::make(4, 1, CREATURE_CHANNEL_ANGLE, 0.10, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 2, CREATURE_CHANNEL_ANGLE, 0.16, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 5, CREATURE_CHANNEL_ANGLE, -0.20, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(4, 6, CREATURE_CHANNEL_ANGLE, 0.20, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(8, 1, CREATURE_CHANNEL_ANGLE, -0.08, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 2, CREATURE_CHANNEL_ANGLE, -0.12, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 5, CREATURE_CHANNEL_ANGLE, 0.30, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 6, CREATURE_CHANNEL_ANGLE, -0.30, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(12, 1, CREATURE_CHANNEL_ANGLE, 0.04, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 2, CREATURE_CHANNEL_ANGLE, 0.08, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 5, CREATURE_CHANNEL_ANGLE, 0.42, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 6, CREATURE_CHANNEL_ANGLE, -0.42, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 12, CREATURE_CHANNEL_ANGLE, 0.35, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 13, CREATURE_CHANNEL_ANGLE, 0.35, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(18, 1, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(18, 2, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(18, 5, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(18, 6, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(18, 12, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(18, 13, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.5, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(8, -0.8, 0.15, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(12, 2.8, 0.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(17, 2.2, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(26, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_WATER,
    37,
    5,
    1.0,
    0.0,
    4,
    3,
  )
}

///|
fn build_beetle_action() -> CreatureAction {
  CreatureAction::make(
    "CHARGE",
    CREATURE_BEETLE,
    32,
    16,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(4, 0, CREATURE_CHANNEL_ANGLE, -0.05, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(4, 2, CREATURE_CHANNEL_ANGLE, 0.18, CREATURE_ACTION_EASE_LINE),
      CreatureActionKey::make(8, 0, CREATURE_CHANNEL_ANGLE, 0.06, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 9, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 15, CREATURE_CHANNEL_ANGLE, -0.30, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 21, CREATURE_CHANNEL_ANGLE, -0.30, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(12, 0, CREATURE_CHANNEL_ANGLE, -0.04, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 9, CREATURE_CHANNEL_ANGLE, 0.45, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 15, CREATURE_CHANNEL_ANGLE, 0.40, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(12, 21, CREATURE_CHANNEL_ANGLE, 0.40, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 0, CREATURE_CHANNEL_ANGLE, 0.08, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 2, CREATURE_CHANNEL_ANGLE, -0.16, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 6, CREATURE_CHANNEL_ANGLE, 0.25, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(20, 0, CREATURE_CHANNEL_ANGLE, -0.06, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(25, 0, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(25, 2, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(25, 6, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(25, 9, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(25, 15, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(25, 21, CREATURE_CHANNEL_ANGLE, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.5, -0.55, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(8, -1.2, -0.65, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(12, 1.8, 0.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(16, 3.6, 0.0, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(20, 2.6, -0.15, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(29, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_IMPACT,
    41,
    6,
    1.0,
    0.0,
    0,
    4,
  )
}

///|
/// Stable action ids match the roster order for the first authored pass.
pub fn creature_action_library() -> FixedArray[CreatureAction] {
  if g_creature_actions.length() == 0 {
    g_creature_actions.push(build_traveler_action())
    g_creature_actions.push(build_fox_action())
    g_creature_actions.push(build_bird_action())
    g_creature_actions.push(build_koi_action())
    g_creature_actions.push(build_beetle_action())
    g_creature_actions.push(build_sapling_action())
    g_creature_actions.push(build_serpent_action())
    g_creature_actions.push(build_amphibian_action())
    g_creature_actions.push(build_moth_action())
    g_creature_actions.push(build_brute_action())
  }
  FixedArray::from_array(g_creature_actions)
}
