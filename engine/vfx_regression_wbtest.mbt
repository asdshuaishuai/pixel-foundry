///| JS-backend Holy golden loader for the versioned VFX coverage policy.
///| Pixel authorization lives in the reviewed change manifest, never in this
// loader or in the sampling policy.

///|
/// The JavaScript FFI used to load the frozen manifest and hash raw buffers is
///| only valid on MoonBit's JS backend. The WASM gate exercises the same frozen
///| contract through scripts/vfx-regression.mjs; keep these helpers off WASM.
#cfg(target="js")
priv struct VfxRegressionCapture {
  width : Int32
  height : Int32
  hashes : String
}

///|
#cfg(target="js")
#borrow(path)
extern "js" fn vfx_regression_load_holy_js(path : String) -> FixedArray[String] =
  #| (path) => {
  #|   const fs = require("node:fs");
  #|   const crypto = require("node:crypto");
  #|   const manifest = JSON.parse(fs.readFileSync(path, "utf8"));
  #|   if (manifest.schema !== "pixel-foundry.vfx-regression.v2" ||
  #|       manifest.hashAlgorithm !== "sha256" || manifest.effectCount !== 244 ||
  #|       manifest.seed !== 17 || manifest.scales.join(",") !== "1,2" ||
  #|       !Array.isArray(manifest.effects) || manifest.effects.length !== 244 ||
  #|       manifest.coverageContract !== "raw per-pixel CreatureField.coverage bytes from pf_vfx_coverage") {
  #|     throw new Error("unexpected VFX golden contract");
  #|   }
  #|   const canonical = (value) => {
  #|     if (Array.isArray(value)) return value.map(canonical);
  #|     if (value && typeof value === "object") {
  #|       return Object.fromEntries(Object.keys(value).sort().map((key) => [key, canonical(value[key])]));
  #|     }
  #|     return value;
  #|   };
  #|   const policy = manifest.coveragePolicy;
  #|   const expectedChannels = ["index", "rgba", "light", "display", "fieldDisplay", "coverage", "palette", "materials", "generation"];
  #|   if (!policy || policy.schema !== "pixel-foundry.vfx-coverage-policy.v2" ||
  #|       policy.id !== "vfx-raw-frame-v2" || policy.version !== 2 ||
  #|       policy.effectCount !== 244 || policy.expectedFrames !== 2054 || policy.seed !== 17 ||
  #|       policy.scales.join(",") !== "1,2" || policy.frameChannels.join(",") !== expectedChannels.join(",") ||
  #|       policy.eventTimes !== "exact" ||
  #|       policy.activeEvent !== "exact plus ceil-aligned canonical tick" ||
  #|       !Array.isArray(policy.extraFractions) || !Array.isArray(policy.extraFractionEffectIds) ||
  #|       !Array.isArray(policy.holyIds) || policy.holyIds.length !== 10 ||
  #|       policy.approvedChangeIds !== undefined ||
  #|       !policy.focusTimes || typeof policy.focusTimes !== "object" || Array.isArray(policy.focusTimes) ||
  #|       !policy.focusTimes["122"] || !policy.focusTimes["122"].includes(1100) || !policy.focusTimes["122"].includes(1200) ||
  #|       Object.values(policy.focusTimes).some((values) => !Array.isArray(values) ||
  #|         values.some((value) => typeof value !== "number" || !Number.isFinite(value)))) {
  #|     throw new Error("unexpected VFX coverage policy");
  #|   }
  #|   const policyHash = crypto.createHash("sha256").update(JSON.stringify(canonical(policy))).digest("hex");
  #|   if (manifest.coveragePolicySha256 !== policyHash || manifest.summary?.frames !== 2054) {
  #|     throw new Error("unexpected VFX coverage policy hash or frame count");
  #|   }
  #|   const lines = [];
  #|   let holy = 0;
  #|   for (const effect of manifest.effects) {
  #|     if (effect.kind !== 12) continue;
  #|     holy += 1;
  #|     if (!Array.isArray(effect.events) || effect.events.length !== 3) {
  #|       throw new Error("Holy golden effect must contain three events");
  #|     }
  #|     const expected = new Set();
  #|     for (const scale of manifest.scales) {
  #|       for (const event of effect.events) expected.add(`${scale}:${event.timeMs}`);
  #|       const activeTick = Math.ceil(effect.events[1].timeMs * effect.fps / 1000 - 1e-7);
  #|       expected.add(`${scale}:${activeTick * 1000 / effect.fps}`);
  #|       if (policy.holyIds.includes(effect.id)) {
  #|         for (const fraction of policy.extraFractions) expected.add(`${scale}:${Math.round(effect.durationMs * fraction)}`);
  #|         for (const timeMs of policy.focusTimes[String(effect.id)] || []) expected.add(`${scale}:${timeMs}`);
  #|       }
  #|     }
  #|     const actual = new Set();
  #|     for (const frame of effect.frames) {
  #|       const key = `${frame.scale}:${frame.timeMs}`;
  #|       if (actual.has(key)) throw new Error(`duplicate Holy golden frame ${effect.id}/${key}`);
  #|       if (!expected.has(key)) throw new Error(`unexpected Holy golden frame ${effect.id}/${key}`);
  #|       const cycleMs = effect.looping ? frame.timeMs % effect.durationMs : frame.timeMs;
  #|       const tick = Math.floor(cycleMs * effect.fps / 1000 + 1e-7);
  #|       if (frame.effect !== effect.id || frame.canonicalTick !== tick || frame.seed !== 17 ||
  #|           frame.channels.join(",") !== expectedChannels.join(",")) {
  #|         throw new Error(`Holy golden frame identity mismatch ${effect.id}/${key}`);
  #|       }
  #|       actual.add(key);
  #|       lines.push([
  #|         effect.id, frame.scale, frame.canonicalTick, frame.seed, frame.timeMs, frame.width, frame.height,
  #|         frame.indexHash, frame.rgbaHash, frame.lightHash,
  #|         frame.displayHash, frame.coverageHash
  #|       ].join("|"));
  #|     }
  #|     for (const key of expected) {
  #|       if (!actual.has(key)) throw new Error(`missing Holy golden frame ${effect.id}/${key}`);
  #|     }
  #|   }
  #|   if (holy !== 10) throw new Error("incomplete Holy golden coverage");
  #|   return lines;
  #| }

///|
#cfg(target="js")
#borrow(indices, rgba, light, display, coverage)
extern "js" fn vfx_regression_hash_frame_js(
  indices : Bytes,
  rgba : Bytes,
  light : Bytes,
  display : Bytes,
  coverage : Bytes,
) -> String =
  #| (indices, rgba, light, display, coverage) => {
  #|   const crypto = require("node:crypto");
  #|   const hash = (bytes) => crypto.createHash("sha256").update(bytes).digest("hex");
  #|   return [
  #|     hash(indices), hash(rgba), hash(light), hash(display), hash(coverage)
  #|   ].join("|");
  #| }

///|
#cfg(target="js")
fn vfx_regression_color_bytes(values : FixedArray[Int32]) -> Bytes {
  let bytes : FixedArray[Byte] = FixedArray::make(values.length() * 4, b'\x00')
  for i in 0..<values.length() {
    let word = values[i].reinterpret_as_uint()
    let offset = i * 4
    bytes[offset] = word.to_byte()
    bytes[offset + 1] = (word >> 8).to_byte()
    bytes[offset + 2] = (word >> 16).to_byte()
    bytes[offset + 3] = (word >> 24).to_byte()
  }
  Bytes::from_array(bytes)
}

///|
#cfg(target="js")
fn vfx_regression_capture(effect : VfxEffect, time : Double, seed : Int32, scale : Int32) -> VfxRegressionCapture {
  let frame = render_vfx_at(effect, time, seed, scale).unwrap()
  // Match scripts/vfx-regression.mjs: materialize the ABI display buffer, then
  // hash all five legacy views before any later render can reuse field.
  vfx_store_frame(frame)
  let hashes = vfx_regression_hash_frame_js(
    Bytes::from_array(pf_vfx_indices()),
    vfx_regression_color_bytes(pf_vfx_pixels()),
    Bytes::from_array(pf_vfx_light()),
    vfx_regression_color_bytes(pf_vfx_display_pixels()),
    Bytes::from_array(pf_vfx_coverage()),
  )
  { width: frame.field.width, height: frame.field.height, hashes }
}

///|
#cfg(target="js")
fn vfx_regression_split_record(line : String) -> Array[String] {
  line.split("|").map(part => part.to_owned()).collect()
}

///|
#cfg(target="js")
fn vfx_regression_parse_int(text : String) -> Int32 {
  let chars = text.to_array()
  if chars.length() == 0 { abort("empty integer in VFX golden record") }
  let mut index = 0
  let mut sign = 1
  if chars[0] == '-' { sign = -1; index = 1 }
  let mut value = 0
  while index < chars.length() {
    let digit = chars[index].to_int() - 48
    if digit < 0 || digit > 9 { abort("invalid integer in VFX golden record") }
    value = value * 10 + digit
    index += 1
  }
  value * sign
}

///|
#cfg(target="js")
fn vfx_regression_parse_double(text : String) -> Double {
  let chars = text.to_array()
  if chars.length() == 0 { abort("empty number in VFX golden record") }
  let mut index = 0
  let mut sign = 1.0
  if chars[0] == '-' { sign = -1.0; index = 1 }
  else if chars[0] == '+' { index = 1 }
  let mut value = 0.0
  while index < chars.length() && chars[index].to_int() >= 48 && chars[index].to_int() <= 57 {
      value = value * 10.0 + ((chars[index].to_int()) - 48).to_double()
    index += 1
  }
  if index < chars.length() && chars[index].to_int() == 46 {
    index += 1
    let mut place = 0.1
    while index < chars.length() && chars[index].to_int() >= 48 && chars[index].to_int() <= 57 {
      value += ((chars[index].to_int()) - 48).to_double() * place
      place *= 0.1
      index += 1
    }
  }
  let mut exponent = 0
  if index < chars.length() && (chars[index].to_int() == 101 || chars[index].to_int() == 69) {
    index += 1
    if index >= chars.length() { abort("invalid exponent in VFX golden record") }
    let mut exponent_sign = 1
    if chars[index].to_int() == 45 { exponent_sign = -1; index += 1 }
    else if chars[index].to_int() == 43 { index += 1 }
    while index < chars.length() && chars[index].to_int() >= 48 && chars[index].to_int() <= 57 {
      exponent = exponent * 10 + chars[index].to_int() - 48
      index += 1
    }
    exponent *= exponent_sign
  }
  if index != chars.length() { abort("invalid number in VFX golden record") }
  value * @math.pow(10.0, exponent.to_double()) * sign
}

///|
#cfg(target="js")
fn vfx_regression_assert_hash(actual : String, expected : String, channel : String, id : Int32, scale : Int32, time : Double) -> Unit {
  if actual != expected {
    abort("Holy \{channel} hash mismatch: effect=\{id} scale=\{scale} time=\{time}ms")
  }
}

///|
/// Every frozen Holy sample is checked at its authored 1x/2x scale. The capture
/// helper hashes immediately, so pooled CreatureField reuse cannot contaminate
/// one sample with a later render.
#cfg(target="js")
test "vfx holy variants match every frozen 1x and 2x raw buffer hash" {
  let records = vfx_regression_load_holy_js("scripts/vfx-golden.json")
  let effects = vfx_library()
  let seen = FixedArray::make(effects.length(), false)
  let mut holy_effects = 0
  for record in records {
    let fields = vfx_regression_split_record(record)
    assert_eq(fields.length(), 12)
    let id = vfx_regression_parse_int(fields[0])
    let scale = vfx_regression_parse_int(fields[1])
    let canonical_tick = vfx_regression_parse_int(fields[2])
    let seed = vfx_regression_parse_int(fields[3])
    let time = vfx_regression_parse_double(fields[4])
    let width = vfx_regression_parse_int(fields[5])
    let height = vfx_regression_parse_int(fields[6])
    assert_true(id >= 0 && id < effects.length())
    assert_true(scale == 1 || scale == 2)
    assert_eq(seed, 17)
    let effect = effects[id]
    assert_eq(effect.kind, 12)
    let cycle_ms = if effect.looping { time % effect.duration_ms.to_double() } else { time }
    let expected_tick = (cycle_ms * effect.fps.to_double() / 1000.0 + 0.0000001).floor().to_int()
    assert_eq(canonical_tick, expected_tick)
    if !seen[id] { seen[id] = true; holy_effects += 1 }
    let actual = vfx_regression_capture(effect, time, 17, scale)
    assert_eq(actual.width, width)
    assert_eq(actual.height, height)
    let hashes = vfx_regression_split_record(actual.hashes)
    assert_eq(hashes.length(), 5)
    vfx_regression_assert_hash(hashes[0], fields[7], "index", id, scale, time)
    vfx_regression_assert_hash(hashes[1], fields[8], "rgba", id, scale, time)
    vfx_regression_assert_hash(hashes[2], fields[9], "light", id, scale, time)
    vfx_regression_assert_hash(hashes[3], fields[10], "display", id, scale, time)
    vfx_regression_assert_hash(hashes[4], fields[11], "coverage", id, scale, time)
  }
  assert_eq(holy_effects, 10)
}
