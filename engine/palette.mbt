///|
/// A colour-to-colour lookup applied in one simultaneous pass: every pixel is
/// matched against the original colour and replaced by the paired target
/// (so a permutation never cascades). Unmatched pixels and alpha are kept.
pub struct PaletteMap {
  from : FixedArray[Int32]
  to : FixedArray[Int32]
}

///|
pub fn PaletteMap::new(
  from : FixedArray[Int32],
  to : FixedArray[Int32],
) -> PaletteMap {
  { from, to, }
}

///|
pub fn PaletteMap::map_color(self : PaletteMap, color : Int32) -> Int32 {
  let n = if self.from.length() < self.to.length() {
    self.from.length()
  } else {
    self.to.length()
  }
  for i in 0..<n {
    if self.from[i] == color {
      return self.to[i]
    }
  }
  color
}

///|
pub fn PaletteMap::apply_surface(self : PaletteMap, surface : Surface) -> Unit {
  for i in 0..<surface.pixels.length() {
    surface.pixels[i] = self.map_color(surface.pixels[i])
  }
}

///|
pub fn PaletteMap::apply_sprite(self : PaletteMap, sprite : Sprite2D) -> Unit {
  for i in 0..<sprite.pixels.length() {
    sprite.pixels[i] = self.map_color(sprite.pixels[i])
  }
}
