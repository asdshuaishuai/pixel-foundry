///|
/// Minimal 5x7 bitmap font for printable ASCII 32..95 plus { | } ~.
/// Lowercase a-z is folded to uppercase; unknown characters render as '?'.
/// Each glyph is 7 rows of 5 pixels, '#' = on, '.' = off, '/' separates rows.

///|
let font_glyphs : Array[String] = [
  "...../...../...../...../...../...../.....", "..#../..#../..#../..#../..#../...../..#..",
  ".#.#./.#.#./.#.#./...../...../...../.....", ".#.#./.#.#./#####/.#.#./#####/.#.#./.#.#.",
  "..#../.####/#.#../.###./..#.#/####./..#..", "##..#/##..#/...#./..#../.#.../#..##/#..##",
  ".##../#..#./#.#../.#.../#.#.#/#..#./.##.#", "..#../..#../...../...../...../...../.....",
  "...#./..#../.#.../.#.../.#.../..#../...#.", ".#.../..#../...#./...#./...#./..#../.#...",
  "...../..#../#.#.#/.###./#.#.#/..#../.....", "...../..#../..#../#####/..#../..#../.....",
  "...../...../...../...../...../..#../.#...", "...../...../...../#####/...../...../.....",
  "...../...../...../...../...../..#../..#..", "....#/...#./...#./..#../.#.../.#.../#....",
  ".###./#...#/#..##/#.#.#/##..#/#...#/.###.", "..#../.##../..#../..#../..#../..#../.###.",
  ".###./#...#/....#/...#./..#../.#.../#####", "####./....#/....#/.###./....#/....#/####.",
  "...#./..##./.#.#./#..#./#####/...#./...#.", "#####/#..../####./....#/....#/#...#/.###.",
  ".###./#..../#..../####./#...#/#...#/.###.", "#####/....#/...#./..#../.#.../.#.../.#...",
  ".###./#...#/#...#/.###./#...#/#...#/.###.", ".###./#...#/#...#/.####/....#/....#/.###.",
  "...../..#../...../...../...../..#../.....", "...../..#../...../...../...../..#../.#...",
  "...#./..#../.#.../#..../.#.../..#../...#.", "...../...../#####/...../#####/...../.....",
  ".#.../..#../...#./....#/...#./..#../.#...", ".###./#...#/....#/...#./..#../...../..#..",
  ".###./#...#/....#/#.###/#.#.#/#.###/.###.", ".###./#...#/#...#/#####/#...#/#...#/#...#",
  "####./#...#/#...#/####./#...#/#...#/####.", ".###./#...#/#..../#..../#..../#...#/.###.",
  "###../#..#./#...#/#...#/#...#/#..#./###..", "#####/#..../#..../####./#..../#..../#####",
  "#####/#..../#..../####./#..../#..../#....", ".###./#...#/#..../#.###/#...#/#...#/.###.",
  "#...#/#...#/#...#/#####/#...#/#...#/#...#", ".###./..#../..#../..#../..#../..#../.###.",
  "..###/...#./...#./...#./...#./#..#./.##..", "#...#/#..#./#.#../##.../#.#../#..#./#...#",
  "#..../#..../#..../#..../#..../#..../#####", "#...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#",
  "#...#/##..#/#.#.#/#..##/#...#/#...#/#...#", ".###./#...#/#...#/#...#/#...#/#...#/.###.",
  "####./#...#/#...#/####./#..../#..../#....", ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#",
  "####./#...#/#...#/####./#.#../#..#./#...#", ".####/#..../#..../.###./....#/....#/####.",
  "#####/..#../..#../..#../..#../..#../..#..", "#...#/#...#/#...#/#...#/#...#/#...#/.###.",
  "#...#/#...#/#...#/#...#/#...#/.#.#./..#..", "#...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#",
  "#...#/#...#/.#.#./..#../.#.#./#...#/#...#", "#...#/#...#/.#.#./..#../..#../..#../..#..",
  "#####/....#/...#./..#../.#.../#..../#####", ".###./.#.../.#.../.#.../.#.../.#.../.###.",
  "#..../.#.../.#.../..#../...#./...#./....#", ".###./...#./...#./...#./...#./...#./.###.",
  "..#../.#.#./#...#/...../...../...../.....", "...../...../...../...../...../...../#####",
  "...#./..#../..#../.#.../..#../..#../...#.", "..#../..#../..#../..#../..#../..#../..#..",
  ".#.../..#../..#../...#./..#../..#../.#...", "...../...../.#.../#.#.#/...#./...../.....",
]

///|
/// Flatten the glyph table into 7 row bitmasks per glyph (5 bits, MSB = left).
fn build_font_rows() -> FixedArray[Int32] {
  let n = font_glyphs.length()
  let rows = FixedArray::make(n * 7, 0)
  for g in 0..<n {
    let chars = font_glyphs[g].to_array()
    let mut r = 0
    let mut c = 0
    let mut mask = 0
    for ch in chars {
      if ch == '/' {
        if r < 7 {
          rows[g * 7 + r] = mask
        }
        r += 1
        c = 0
        mask = 0
      } else if c < 5 {
        mask = (mask << 1) | (if ch == '#' { 1 } else { 0 })
        c += 1
      }
    }
    if r < 7 {
      rows[g * 7 + r] = mask
    }
  }
  rows
}

///|
let font_rows : FixedArray[Int32] = build_font_rows()

///|
fn font_index(code : Int32) -> Int32 {
  if code >= 32 && code <= 95 {
    code - 32
  } else if code >= 97 && code <= 122 {
    // lowercase folds to uppercase: a(97) -> A index 33
    code - 64
  } else if code == 96 {
    7 // backtick -> apostrophe
  } else if code >= 123 && code <= 126 {
    code - 59
  } else {
    31 // '?'
  }
}

///|
/// Draw one glyph and return its advance in pixels (`6 * scale`).
pub fn draw_glyph(
  surface : Surface,
  x : Int32,
  y : Int32,
  code : Int32,
  color : Int32,
  scale : Int32,
) -> Int32 {
  let sc = if scale < 1 { 1 } else { scale }
  let idx = font_index(code)
  let mut r = 0
  while r < 7 {
    let row = font_rows[idx * 7 + r]
    let mut c = 0
    while c < 5 {
      if ((row >> (4 - c)) & 1) != 0 {
        surface.fill_rect(x + c * sc, y + r * sc, sc, sc, color)
      }
      c += 1
    }
    r += 1
  }
  sc * 6
}

///|
/// Draw a single line (or several lines separated by \n) of pixel text at
/// integer top-left (x, y). Monospace cell: 5x7 glyph + 1px gap, line height
/// 9px, all multiplied by `scale`. Returns the x position after the last glyph.
pub fn draw_text(
  surface : Surface,
  x : Int32,
  y : Int32,
  text : String,
  color : Int32,
  scale : Int32,
) -> Int32 {
  let sc = if scale < 1 { 1 } else { scale }
  let mut pen_x = x
  let mut pen_y = y
  for ch in text.to_array() {
    let code = ch.to_int()
    if code == 10 {
      pen_x = x
      pen_y += 9 * sc
    } else {
      if code != 32 {
        ignore(draw_glyph(surface, pen_x, pen_y, code, color, sc))
      }
      pen_x += 6 * sc
    }
  }
  pen_x
}

///|
/// Width of the ink box of `text` in pixels (trailing inter-glyph gap removed,
/// newlines respected; returns 0 for an empty string).
pub fn text_width(text : String, scale : Int32) -> Int32 {
  let sc = if scale < 1 { 1 } else { scale }
  let mut max_w = 0
  let mut line_w = 0
  let mut has = false
  for ch in text.to_array() {
    if ch.to_int() == 10 {
      if has {
        let w = line_w - sc
        if w > max_w {
          max_w = w
        }
      }
      line_w = 0
      has = false
    } else {
      line_w += 6 * sc
      has = true
    }
  }
  if has {
    let w = line_w - sc
    if w > max_w {
      max_w = w
    }
  }
  max_w
}

///|
/// Draw `text` horizontally centred around `center_x` at top `y`.
pub fn draw_text_centered(
  surface : Surface,
  center_x : Int32,
  y : Int32,
  text : String,
  color : Int32,
  scale : Int32,
) -> Unit {
  let w = text_width(text, scale)
  ignore(draw_text(surface, center_x - w / 2, y, text, color, scale))
}
