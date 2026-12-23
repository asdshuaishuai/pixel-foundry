///|
const DSL_RAMP_MARKER_PREFIX : String = "\u0000pf_ramp\u0000"

///|
const DSL_RAMP_STOP_PREFIX : String = "\u0000pf_stop\u0000"

///|
const DSL_RAMP_SEP : Int32 = 1

///|
fn dsl_string_has_prefix(value : String, prefix : String) -> Bool {
  let chars = value.to_array()
  let pre = prefix.to_array()
  if chars.length() < pre.length() {
    false
  } else {
    let mut i = 0
    let mut same = true
    while same && i < pre.length() {
      if chars[i] != pre[i] {
        same = false
      } else {
        i += 1
      }
    }
    same
  }
}

///|
fn dsl_string_drop(value : String, count : Int32) -> String {
  let chars = value.to_array()
  let out : Array[Char] = []
  let mut i = if count < 0 { 0 } else { count }
  while i < chars.length() {
    out.push(chars[i])
    i += 1
  }
  String::from_array(out)
}

///|
fn dsl_palette_ramp_marker_key(name : String) -> String {
  DSL_RAMP_MARKER_PREFIX + name
}

///|
fn dsl_palette_ramp_stop_key(
  name : String,
  index : Int32,
  stop : String,
) -> String {
  DSL_RAMP_STOP_PREFIX + name + "\u0001" + index.to_string() + "\u0001" + stop
}

///|
fn dsl_palette_ramp_is_marker(key : String) -> Bool {
  dsl_string_has_prefix(key, DSL_RAMP_MARKER_PREFIX)
}

///|
fn dsl_palette_ramp_is_stop(key : String) -> Bool {
  dsl_string_has_prefix(key, DSL_RAMP_STOP_PREFIX)
}

///|
fn dsl_palette_ramp_marker_name(key : String) -> String {
  dsl_string_drop(key, DSL_RAMP_MARKER_PREFIX.to_array().length())
}

///|
fn dsl_palette_ramp_stop_info(key : String) -> (String, Int32, String)? {
  let rest = dsl_string_drop(key, DSL_RAMP_STOP_PREFIX.to_array().length())
  let chars = rest.to_array()
  let mut i = 0
  let name_chars : Array[Char] = []
  while i < chars.length() && chars[i].to_int() != DSL_RAMP_SEP {
    name_chars.push(chars[i])
    i += 1
  }
  if i >= chars.length() {
    return None
  }
  let name = String::from_array(name_chars)
  i += 1
  let mut index = 0
  let mut digits = 0
  while i < chars.length() && chars[i].to_int() != DSL_RAMP_SEP {
    let v = chars[i].to_int() - 48
    if v < 0 || v > 9 {
      return None
    }
    index = index * 10 + v
    digits += 1
    i += 1
  }
  if digits == 0 || i >= chars.length() {
    return None
  }
  let stop = dsl_string_drop(rest, i + 1)
  Some((name, index, stop))
}

///|
fn dsl_color_to_hex_string(color : Int32) -> String {
  let digits : Array[Char] = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f',
  ]
  let out = StringBuilder()
  out.write_char('#')
  let r = red_of(color)
  let g = green_of(color)
  let b = blue_of(color)
  let a = alpha_of(color)
  out.write_char(digits[(r >> 4) & 15])
  out.write_char(digits[r & 15])
  out.write_char(digits[(g >> 4) & 15])
  out.write_char(digits[g & 15])
  out.write_char(digits[(b >> 4) & 15])
  out.write_char(digits[b & 15])
  out.write_char(digits[(a >> 4) & 15])
  out.write_char(digits[a & 15])
  out.to_string()
}

///|
fn dsl_unique_rgba_colors(colors : Array[Int32]) -> Int32 {
  let unique : Array[Int32] = []
  for color in colors {
    let mut found = false
    for known in unique {
      if known == color {
        found = true
      }
    }
    if !found {
      unique.push(color)
    }
  }
  unique.length()
}

///|
/// Parse `#rrggbb` or `#rrggbbaa`. Invalid input returns 0; callers decide
/// whether that is an error or a fallback value.
fn dsl_parse_hex_string(cref : String) -> Int32 {
  let chars = cref.to_array()
  let n = chars.length()
  if n != 7 && n != 9 {
    return 0
  }
  let mut r = 0
  let mut g = 0
  let mut b = 0
  let mut a = 255
  let mut i = 1
  let mut digits = 0
  while i < n {
    let hv = dsl_hex_val(chars[i].to_int())
    if hv < 0 {
      return 0
    }
    if digits < 2 {
      r = r * 16 + hv
    } else if digits < 4 {
      g = g * 16 + hv
    } else if digits < 6 {
      b = b * 16 + hv
    } else {
      if digits == 6 {
        a = 0
      }
      a = a * 16 + hv
    }
    digits += 1
    i += 1
  }
  rgba(r, g, b, a)
}

///|
fn dsl_color_lookup(colors : Array[DslColorPair], key : String) -> Int32? {
  for i in 0..<colors.length() {
    if colors[i].key == key {
      return Some(colors[i].color)
    }
  }
  None
}

///|
fn dsl_color_value(
  colors : Array[DslColorPair],
  cref : String,
  fallback : Int32,
) -> Int32 {
  if cref == "" {
    return fallback
  }
  let chars = cref.to_array()
  if chars.length() > 0 && chars[0].to_int() == 35 {
    return dsl_parse_hex_string(cref)
  }
  match dsl_color_lookup(colors, cref) {
    Some(color) => color
    None => fallback
  }
}
