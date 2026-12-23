///|
/// Shared .pxs SDK state, resident allocation accounting, and the bounded
/// parsed-document LRU. Cache entries own only source bytes and immutable parse
/// results; compiled scenes and framebuffers are never stored here.

///|
const DSL_PARSE_CACHE_CAP : Int32 = 16

///|
const DSL_PARSE_CACHE_BYTES : Int64 = 2097152

///|
let g_dsl_input : FixedArray[Byte] = FixedArray::make(
  DSL_INPUT_CAP,
  (0).to_byte(),
)

///|
let g_dsl_error_buf : FixedArray[Byte] = FixedArray::make(
  DSL_ERROR_CAP,
  (0).to_byte(),
)

///|
let g_dsl_error_len : FixedArray[Int32] = FixedArray::make(1, 0)

///|
let g_dsl_scenes : HandlePool[DslScene] = HandlePool::new(DSL_SCENE_CAP)

///|
let g_dsl_libraries : HandlePool[DslLibrary] = HandlePool::new(DSL_SCENE_CAP)

///|
let g_dsl_library_handles : FixedArray[Int32] = FixedArray::make(
  DSL_SCENE_CAP,
  0,
)

///|
let g_dsl_empty : Surface = Surface::new(1, 1)

///|
let g_dsl_resident_bytes : FixedArray[Int64] = FixedArray::make(1, 0L)

///|
priv enum DslParseCacheValue {
  DslParseCacheDocument(DslDocument)
  DslParseCacheError(DslError)
}

///|
priv struct DslParseCacheEntry {
  source : String
  key : FixedArray[Byte]
  bytes : Int64
  result : DslParseCacheValue
}

///|
let g_dsl_parse_cache : Array[DslParseCacheEntry] = []

///|
let g_dsl_parse_cache_bytes : FixedArray[Int64] = FixedArray::make(1, 0L)

///|
fn dsl_resident_can_alloc(bytes : Int64) -> Bool {
  bytes >= 0L &&
  bytes <= DSL_ALLOC_BUDGET_BYTES &&
  g_dsl_resident_bytes[0] <= DSL_ALLOC_BUDGET_BYTES - bytes
}

///|
fn dsl_resident_charge(bytes : Int64) -> Unit {
  if bytes > 0L {
    g_dsl_resident_bytes[0] += bytes
  }
}

///|
fn dsl_resident_release(bytes : Int64) -> Unit {
  if bytes > g_dsl_resident_bytes[0] {
    g_dsl_resident_bytes[0] = 0L
  } else {
    g_dsl_resident_bytes[0] -= bytes
  }
}

///|
fn dsl_store_resident_budget_error() -> Unit {
  dsl_store_error_text(
    "1:1: resident .pxs allocation budget exceeded (max " +
    DSL_ALLOC_BUDGET_BYTES.to_string() +
    " bytes)",
  )
}

///|
fn dsl_parse_cache_insert(entry : DslParseCacheEntry) -> Unit {
  if entry.bytes > DSL_PARSE_CACHE_BYTES {
    return
  }
  while g_dsl_parse_cache.length() > 0 &&
        (
          g_dsl_parse_cache.length() >= DSL_PARSE_CACHE_CAP ||
          g_dsl_parse_cache_bytes[0] > DSL_PARSE_CACHE_BYTES - entry.bytes
        ) {
    let oldest = g_dsl_parse_cache.remove(0)
    g_dsl_parse_cache_bytes[0] -= oldest.bytes
  }
  g_dsl_parse_cache.push(entry)
  g_dsl_parse_cache_bytes[0] += entry.bytes
}

///|
/// Cache only immutable parse results. Every caller still creates a fresh
/// compiler, scene, stage, physics world and framebuffer from the cached AST.
fn dsl_parse_cached(
  source : String,
  byte_len : Int32,
) -> Result[DslDocument, DslError] {
  let mut i = g_dsl_parse_cache.length() - 1
  while i >= 0 {
    let entry = g_dsl_parse_cache[i]
    if entry.source == source && entry.key.length() == byte_len {
      let mut same = true
      let mut j = 0
      while same && j < byte_len {
        if entry.key[j] != g_dsl_input[j] {
          same = false
        } else {
          j += 1
        }
      }
      if same {
        let hit = g_dsl_parse_cache.remove(i)
        g_dsl_parse_cache.push(hit)
        return match hit.result {
          DslParseCacheDocument(doc) => Ok(doc)
          DslParseCacheError(error) => Err(error)
        }
      }
    }
    i -= 1
  }
  let parsed = dsl_parse(source)
  let charged = byte_len.to_int64() * 3L + 256L
  let key_bytes : Array[Byte] = []
  for j in 0..<byte_len {
    key_bytes.push(g_dsl_input[j])
  }
  let key = FixedArray::from_array(key_bytes)
  match parsed {
    Ok(doc) => {
      dsl_parse_cache_insert({
        source,
        key,
        bytes: charged,
        result: DslParseCacheDocument(doc),
      })
      Ok(doc)
    }
    Err(error) => {
      dsl_parse_cache_insert({
        source,
        key,
        bytes: charged,
        result: DslParseCacheError(error),
      })
      Err(error)
    }
  }
}
