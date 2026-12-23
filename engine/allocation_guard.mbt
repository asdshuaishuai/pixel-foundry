///|
/// Maximum number of RGBA words in one pixel allocation. This is a 4096 x 4096
/// framebuffer, or 64 MiB of Int32 pixels on the WASM target.
const MAX_PIXELS : Int64 = 16777216

///|
const INT64_MAX : Int64 = 9223372036854775807

///|
/// Multiply positive Int64 values without allowing wraparound.
fn checked_product(left : Int64, right : Int64) -> Int64? {
  if left <= 0 || right <= 0 {
    None
  } else if left > INT64_MAX / right {
    None
  } else {
    Some(left * right)
  }
}

///|
/// Checked pixel area. Positive Int32 dimensions always fit in Int64, but the
/// result is still computed and multiplied in Int64 rather than Int32.
fn checked_area(width : Int32, height : Int32) -> Int64? {
  checked_product(width.to_int64(), height.to_int64())
}

///|
/// Checked voxel volume. The intermediate area is kept in Int64 and the final
/// multiplication is rejected before it can overflow.
fn checked_volume(width : Int32, height : Int32, count : Int32) -> Int64? {
  match checked_area(width, height) {
    Some(area) => checked_product(area, count.to_int64())
    None => None
  }
}

///|
/// Pixel-budgeted area as a FixedArray length. The explicit upper bound also
/// proves that the subsequent Int64-to-Int conversion is lossless.
fn pixel_area(width : Int32, height : Int32) -> Int32? {
  match checked_area(width, height) {
    Some(area) if area <= MAX_PIXELS => Some(area.to_int())
    _ => None
  }
}

///|
/// Pixel-budgeted voxel volume as a FixedArray length.
fn pixel_volume(width : Int32, height : Int32, count : Int32) -> Int32? {
  match checked_volume(width, height, count) {
    Some(volume) if volume <= MAX_PIXELS => Some(volume.to_int())
    _ => None
  }
}
