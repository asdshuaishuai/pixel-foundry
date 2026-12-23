///|
let sdk_grids : HandlePool[GridField] = HandlePool::new(SDK_CAP)

///|
#export_name("pf_grid_new")
pub fn pf_grid_new(width : Int32, height : Int32) -> Int32 {
  if width <= 0 || height <= 0 || width > 256 || height > 256 {
    return 0
  }
  sdk_grids.register(GridField::new(width, height))
}

///|
#export_name("pf_grid_from_polynomial")
pub fn pf_grid_from_polynomial(
  width : Int32,
  height : Int32,
  scale : Double,
  seed : Int32,
) -> Int32 {
  if width <= 0 || height <= 0 || width > 256 || height > 256 {
    return 0
  }
  sdk_grids.register(grid_from_polynomial(width, height, scale, seed))
}

///|
#export_name("pf_grid_from_slice")
pub fn pf_grid_from_slice(stack_handle : Int32, z : Int32) -> Int32 {
  match sdk_stack_lookup(stack_handle) {
    Some(stack) => sdk_grids.register(grid_from_slice(stack, z))
    None => 0
  }
}

///|
#export_name("pf_grid_destroy")
pub fn pf_grid_destroy(handle : Int32) -> Unit {
  sdk_grids.destroy(handle)
}

///|
#export_name("pf_grid_width")
pub fn pf_grid_width(handle : Int32) -> Int32 {
  match sdk_grids.lookup(handle) {
    Some(field) => field.width
    None => 0
  }
}

///|
#export_name("pf_grid_height")
pub fn pf_grid_height(handle : Int32) -> Int32 {
  match sdk_grids.lookup(handle) {
    Some(field) => field.height
    None => 0
  }
}

///|
#export_name("pf_grid_set")
pub fn pf_grid_set(
  handle : Int32,
  x : Int32,
  y : Int32,
  value : Double,
) -> Unit {
  match sdk_grids.lookup(handle) {
    Some(field) => field.set(x, y, value)
    None => ()
  }
}

///|
#export_name("pf_grid_remove")
pub fn pf_grid_remove(handle : Int32, x : Int32, y : Int32) -> Unit {
  match sdk_grids.lookup(handle) {
    Some(field) => field.remove(x, y)
    None => ()
  }
}

///|
#export_name("pf_grid_get")
pub fn pf_grid_get(handle : Int32, x : Int32, y : Int32) -> Double {
  match sdk_grids.lookup(handle) {
    Some(field) => field.get(x, y)
    None => 0.0
  }
}

///|
#export_name("pf_grid_valid")
pub fn pf_grid_valid(handle : Int32, x : Int32, y : Int32) -> Int32 {
  match sdk_grids.lookup(handle) {
    Some(field) => if field.valid(x, y) { 1 } else { 0 }
    None => 0
  }
}

///|
#export_name("pf_grid_smooth")
pub fn pf_grid_smooth(
  handle : Int32,
  iterations : Int32,
  strength : Double,
) -> Unit {
  match sdk_grids.lookup(handle) {
    Some(field) => smooth_grid(field, iterations, strength)
    None => ()
  }
}

///|
#export_name("pf_grid_cleanup")
pub fn pf_grid_cleanup(handle : Int32) -> Int32 {
  match sdk_grids.lookup(handle) {
    Some(field) => cleanup_grid(field)
    None => 0
  }
}

///|
#export_name("pf_grid_laplacian")
pub fn pf_grid_laplacian(handle : Int32, x : Int32, y : Int32) -> Double {
  match sdk_grids.lookup(handle) {
    Some(field) => grid_laplacian(field, x, y).0
    None => 0.0
  }
}

///|
#export_name("pf_grid_curvature")
pub fn pf_grid_curvature(handle : Int32, x : Int32, y : Int32) -> Double {
  match sdk_grids.lookup(handle) {
    Some(field) => grid_curvature(field, x, y)
    None => 0.0
  }
}

///|
#export_name("pf_grid_data_ptr")
pub fn pf_grid_data_ptr(handle : Int32) -> FixedArray[Double] {
  match sdk_grids.lookup(handle) {
    Some(field) => field.data()
    None => FixedArray::make(0, 0.0)
  }
}
