///|
test "handle pool: first-free reuse, invalid handles and exhaustion" {
  let pool = HandlePool::new(2)
  let first = pool.register(10)
  let second = pool.register(20)
  assert_eq(first, 1)
  assert_eq(second, 2)
  assert_eq(pool.register(30), 0)
  assert_eq(pool.lookup(0), None)
  assert_eq(pool.lookup(-1), None)
  assert_eq(pool.lookup(3), None)
  pool.destroy(first)
  pool.destroy(first)
  assert_eq(pool.lookup(first), None)
  assert_eq(pool.register(40), first)
  assert_eq(pool.lookup(first), Some(40))
  assert_eq(pool.lookup(second), Some(20))
}
