///|
/// Shared 1-based handle pool. Handle 0 is invalid; registration reuses the first
/// free slot and returns 0 when the pool is full.
priv struct HandlePool[T] {
  slots : FixedArray[T?]
}

///|
fn[T] HandlePool::new(capacity : Int32) -> HandlePool[T] {
  { slots: FixedArray::make(capacity, None), }
}

///|
/// Preflight check for SDK constructors: call before allocating an object so a
/// full pool fails without doing work or consuming a handle.
fn[T] HandlePool::has_capacity(self : HandlePool[T]) -> Bool {
  for i in 0..<self.slots.length() {
    match self.slots[i] {
      None => return true
      Some(_) => ()
    }
  }
  false
}

///|
fn[T] HandlePool::register(self : HandlePool[T], value : T) -> Int32 {
  for i in 0..<self.slots.length() {
    match self.slots[i] {
      None => {
        self.slots[i] = Some(value)
        return i + 1
      }
      Some(_) => ()
    }
  }
  0
}

///|
fn[T] HandlePool::lookup(self : HandlePool[T], handle : Int32) -> T? {
  if handle <= 0 || handle > self.slots.length() {
    None
  } else {
    self.slots[handle - 1]
  }
}

///|
fn[T] HandlePool::destroy(self : HandlePool[T], handle : Int32) -> Unit {
  if handle > 0 && handle <= self.slots.length() {
    self.slots[handle - 1] = None
  }
}
