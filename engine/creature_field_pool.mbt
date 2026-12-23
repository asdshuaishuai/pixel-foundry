///|
/// Four-slot pool keyed by size: the lab renders several scales in sequence,
/// so the most recent fields stay allocated and nothing is freed per frame.
let g_creature_field_pool : Array[CreatureField] = []

///|
/// The caller finishes a frame before requesting the next one, so the pool
/// only needs to keep the last few distinct sizes warm.
fn creature_acquire_field(width : Int32, height : Int32) -> CreatureField? {
  for field in g_creature_field_pool {
    if field.width == width && field.height == height {
      return Some(field)
    }
  }
  match CreatureField::try_new(width, height) {
    None => None
    Some(field) => {
      if g_creature_field_pool.length() >= 6 {
        g_creature_field_pool.clear()
      }
      g_creature_field_pool.push(field)
      Some(field)
    }
  }
}

///|
/// Target fields use a separate pool so rendering the target cannot overwrite
/// the attacker's same-sized field.
let g_creature_target_pool : Array[CreatureField] = []

///|
fn creature_acquire_target_field(width : Int32, height : Int32) -> CreatureField? {
  for field in g_creature_target_pool {
    if field.width == width && field.height == height {
      return Some(field)
    }
  }
  match CreatureField::try_new(width, height) {
    None => None
    Some(field) => {
      if g_creature_target_pool.length() >= 4 {
        g_creature_target_pool.clear()
      }
      g_creature_target_pool.push(field)
      Some(field)
    }
  }
}
