///|
fn wheel_slice_opaque_count(stack : SliceStack, z : Int32) -> Int32 {
  let mut count = 0
  for y in 0..<stack.height {
    for x in 0..<stack.width {
      if alpha_of(stack.get(z, x, y)) != 0 {
        count += 1
      }
    }
  }
  count
}

///|
fn wheel_marker_position(stack : SliceStack) -> (Int32, Int32) {
  for z in 0..<stack.count {
    for y in 0..<stack.height {
      for x in 0..<stack.width {
        if stack.get(z, x, y) == c_red {
          return (y, z)
        }
      }
    }
  }
  (-1, -1)
}

///|
test "car wheel stands in the y/z plane and spins around its x axle" {
  let stack = SliceStack::new(5, 9, 7)
  assert_eq(stack.width, 5)
  assert_eq(stack.height, 9)
  assert_eq(stack.count, 7)
  car_wheel_animate(stack, 0.0)
  let bottom = wheel_slice_opaque_count(stack, 0)
  let middle = wheel_slice_opaque_count(stack, 3)
  let top = wheel_slice_opaque_count(stack, 6)
  assert_true(bottom < middle)
  assert_true(top < middle)
  assert_true(middle > 20)
  let (x0, z0) = wheel_marker_position(stack)
  assert_true(x0 >= 0 && z0 >= 0)
  car_wheel_animate(stack, 1.5707963267948966)
  let (x1, z1) = wheel_marker_position(stack)
  assert_true(x0 != x1 || z0 != z1)
}
