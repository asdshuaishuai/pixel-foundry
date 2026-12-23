///|
/// The sapling is a botanical base: roots stay below the trunk, leaves carry
/// visible venation, and the plant intentionally has no animal eye bones.
test "sapling keeps botanical structure and leaf venation" {
  let creature = creature_library()[CREATURE_SAPLING]
  let pose = creature.pose(0, 0.0)
  assert_true(pose.y[19] < pose.y[0])
  assert_true(pose.y[20] < pose.y[0])
  assert_true(pose.y[11] > pose.y[2])
  let mut eyes = 0
  for bone in creature.bones {
    if creature_pattern(bone) == CREATURE_EYE {
      eyes += 1
    }
  }
  assert_eq(eyes, 0)
  let frame = render_creature(creature, 0, 0.0, 0.0, 2, CreatureStyle::make(5, 5)).unwrap()
  assert_true(creature_pattern_pixels(creature, frame, CREATURE_LEAF) >= 12)
}
