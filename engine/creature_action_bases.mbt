///|
/// One-shot performances for the botanical and animal base wave. These use
/// the same fixed-tick contact/freeze contract as the original roster.
fn build_sapling_action() -> CreatureAction {
  CreatureAction::make(
    "SEED SHOT",
    CREATURE_SAPLING,
    30,
    12,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(2, 0, CREATURE_CHANNEL_ANGLE, -0.18, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(2, 12, CREATURE_CHANNEL_ANGLE, 0.32, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(2, 18, CREATURE_CHANNEL_ANGLE, 0.08, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(11, 0, CREATURE_CHANNEL_ANGLE, 0.12, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(11, 12, CREATURE_CHANNEL_ANGLE, -0.42, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(15, 0, CREATURE_CHANNEL_ANGLE, -0.08, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(15, 12, CREATURE_CHANNEL_ANGLE, 0.38, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(23, 0, CREATURE_CHANNEL_GAIN, -0.20, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(23, 12, CREATURE_CHANNEL_GAIN, 0.35, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(23, 18, CREATURE_CHANNEL_GAIN, 0.00, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(28, 0, CREATURE_CHANNEL_ANGLE, 0.20, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(28, 12, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_SNAP),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(5, -0.4, -0.2, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(12, 0.8, 0.3, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(20, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_DEBRIS,
    71,
    23,
    0.85,
    0.0,
    1,
    4,
  )
}

///|
fn build_serpent_action() -> CreatureAction {
  CreatureAction::make(
    "STRIKE",
    CREATURE_SERPENT,
    32,
    14,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(6, 0, CREATURE_CHANNEL_ANGLE, -0.12, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(6, 14, CREATURE_CHANNEL_ANGLE, 0.24, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(8, 0, CREATURE_CHANNEL_ANGLE, -0.16, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(8, 14, CREATURE_CHANNEL_ANGLE, 0.30, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(10, 0, CREATURE_CHANNEL_ANGLE, -0.22, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(10, 14, CREATURE_CHANNEL_ANGLE, 0.42, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(11, 0, CREATURE_CHANNEL_ANGLE, -0.18, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(11, 14, CREATURE_CHANNEL_ANGLE, 0.55, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(11, 20, CREATURE_CHANNEL_ANGLE, 0.05, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(16, 0, CREATURE_CHANNEL_ANGLE, 0.30, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(16, 14, CREATURE_CHANNEL_ANGLE, -0.45, CREATURE_ACTION_EASE_SNAP),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(5, -1.2, 0.2, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(14, 3.8, 0.6, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(22, 1.2, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(30, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
    ]),
    CREATURE_ACTION_VFX_WATER,
    83,
    12,
    0.9,
    0.0,
    0,
    3,
  )
}

///|
fn build_amphibian_action() -> CreatureAction {
  CreatureAction::make(
    "CROAK",
    CREATURE_AMPHIBIAN,
    28,
    10,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(0, 0, CREATURE_CHANNEL_GAIN, -0.12, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(0, 10, CREATURE_CHANNEL_GAIN, 0.08, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(1, 0, CREATURE_CHANNEL_ANGLE, -0.10, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(1, 10, CREATURE_CHANNEL_ANGLE, 0.22, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(3, 0, CREATURE_CHANNEL_ANGLE, 0.08, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(3, 10, CREATURE_CHANNEL_ANGLE, -0.28, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(7, 0, CREATURE_CHANNEL_GAIN, -0.25, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(7, 10, CREATURE_CHANNEL_GAIN, 0.55, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(7, 18, CREATURE_CHANNEL_GAIN, 0.00, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(8, 0, CREATURE_CHANNEL_ANGLE, 0.18, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(8, 10, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_SNAP),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.3, -0.5, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(10, 0.6, 0.4, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(20, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_WATER,
    97,
    7,
    0.8,
    0.0,
    4,
    3,
  )
}

///|
fn build_moth_action() -> CreatureAction {
  CreatureAction::make(
    "WING SLASH",
    CREATURE_MOTH,
    30,
    12,
    3,
    FixedArray::from_array([
      CreatureActionKey::make(11, 0, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(11, 12, CREATURE_CHANNEL_ANGLE, 0.85, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(11, 20, CREATURE_CHANNEL_ANGLE, 0.10, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(14, 0, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(14, 12, CREATURE_CHANNEL_ANGLE, 0.85, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(14, 20, CREATURE_CHANNEL_ANGLE, 0.10, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(13, 0, CREATURE_CHANNEL_ANGLE, 0.20, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(13, 12, CREATURE_CHANNEL_ANGLE, -0.55, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 0, CREATURE_CHANNEL_ANGLE, 0.20, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(16, 12, CREATURE_CHANNEL_ANGLE, -0.55, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(7, 0, CREATURE_CHANNEL_ANGLE, 0.25, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(7, 12, CREATURE_CHANNEL_ANGLE, -0.40, CREATURE_ACTION_EASE_SNAP),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(4, -0.8, 0.8, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(12, 2.4, 1.6, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(21, 0.4, 0.2, 0.0, CREATURE_ACTION_EASE_OUT),
    ]),
    CREATURE_ACTION_VFX_SPARK,
    109,
    11,
    0.72,
    0.0,
    4,
    3,
  )
}

///|
fn build_brute_action() -> CreatureAction {
  CreatureAction::make(
    "GROUND SLAM",
    CREATURE_BRUTE,
    36,
    16,
    4,
    FixedArray::from_array([
      CreatureActionKey::make(1, 0, CREATURE_CHANNEL_ANGLE, -0.12, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(1, 16, CREATURE_CHANNEL_ANGLE, 0.28, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(2, 0, CREATURE_CHANNEL_ANGLE, -0.18, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(2, 16, CREATURE_CHANNEL_ANGLE, 0.38, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(16, 0, CREATURE_CHANNEL_ANGLE, 0.55, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(16, 16, CREATURE_CHANNEL_ANGLE, -0.75, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(17, 0, CREATURE_CHANNEL_ANGLE, 0.55, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(17, 16, CREATURE_CHANNEL_ANGLE, -0.75, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(18, 0, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(18, 16, CREATURE_CHANNEL_ANGLE, 0.65, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(19, 0, CREATURE_CHANNEL_ANGLE, -0.35, CREATURE_ACTION_EASE_IN),
      CreatureActionKey::make(19, 16, CREATURE_CHANNEL_ANGLE, 0.65, CREATURE_ACTION_EASE_SNAP),
      CreatureActionKey::make(28, 0, CREATURE_CHANNEL_ANGLE, 0.25, CREATURE_ACTION_EASE_OUT),
      CreatureActionKey::make(28, 16, CREATURE_CHANNEL_ANGLE, -0.45, CREATURE_ACTION_EASE_SNAP),
    ]),
    FixedArray::from_array([
      CreatureRootKey::make(0, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
      CreatureRootKey::make(5, -0.5, 1.0, 0.0, CREATURE_ACTION_EASE_IN),
      CreatureRootKey::make(16, 1.8, -1.2, 0.0, CREATURE_ACTION_EASE_SNAP),
      CreatureRootKey::make(24, 0.6, 0.0, 0.0, CREATURE_ACTION_EASE_OUT),
      CreatureRootKey::make(34, 0.0, 0.0, 0.0, CREATURE_ACTION_EASE_LINE),
    ]),
    CREATURE_ACTION_VFX_IMPACT,
    127,
    20,
    0.8,
    0.0,
    0,
    3,
  )
}
