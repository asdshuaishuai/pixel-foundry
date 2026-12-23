///|
/// Sweetie-16 palette.
let c_ink : Int32 = rgb(26, 28, 44)

///|
let c_plum : Int32 = rgb(93, 39, 93)

///|
let c_red : Int32 = rgb(177, 62, 83)

///|
let c_orange : Int32 = rgb(239, 125, 87)

///|
let c_yellow : Int32 = rgb(255, 205, 117)

///|
let c_lime : Int32 = rgb(167, 240, 112)

///|
let c_green : Int32 = rgb(56, 183, 100)

///|
let c_teal : Int32 = rgb(37, 113, 121)

///|
let c_navy : Int32 = rgb(41, 54, 111)

///|
let c_blue : Int32 = rgb(59, 93, 201)

///|
let c_cyan : Int32 = rgb(65, 166, 246)

///|
let c_ice : Int32 = rgb(115, 239, 247)

///|
let c_white : Int32 = rgb(244, 244, 244)

///|
let c_steel : Int32 = rgb(148, 176, 194)

///|
let c_slate : Int32 = rgb(86, 108, 134)

///|
let c_dark : Int32 = rgb(51, 60, 87)

///|
fn hash01(n : Int32) -> Double {
  let v = (n * 73 + 41) % 251
  v.to_double() / 251.0
}
