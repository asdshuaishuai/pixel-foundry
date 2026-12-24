///|
/// Raw indexed-art regression oracle. This keeps the historical one-entry key
/// cache and eight reusable output slots, but all rendering is delegated to the
/// same typed Art pipeline used by DSL entities.
priv struct IndexedArtCache {
  mut profile : Int32
  mut variant : Int32
  mut seed : Int32
  mut tick : Int64
  mut generation : Int32
  mut frame : IndexedArtFrame?
}

///|
const INDEXED_ART_FRAME_POOL_CAP : Int32 = 8

///|
let g_indexed_art_pipeline : ArtPipeline = ArtPipeline::sand_ruins()

///|
let g_indexed_art_instances : Array[ArtInstance] = []

///|
let g_indexed_art_cache : IndexedArtCache = {
  profile: -1,
  variant: -1,
  seed: 0,
  tick: -1L,
  generation: 0,
  frame: None,
}

///|
/// Cold-render counter; cache hits do not increment it.
pub fn indexed_art_cache_generation() -> Int32 {
  g_indexed_art_cache.generation
}

///|
fn indexed_art_oracle_instance(cursor : Int32) -> ArtInstance {
  let slot = cursor % INDEXED_ART_FRAME_POOL_CAP
  if slot < g_indexed_art_instances.length() {
    return g_indexed_art_instances[slot]
  }
  let value = ArtInstance::new(0, 0, 0)
  g_indexed_art_instances.push(value)
  value
}

///|
/// Render at a quantized tick. Static variants deliberately ignore time_ms.
pub fn render_indexed_art_at(
  profile : Int32,
  variant : Int32,
  time_ms : Double,
  seed : Int32,
) -> IndexedArtFrame? {
  if profile < 0 || profile > 2 {
    return None
  }
  let normalized_variant = variant & 15
  let animated = (normalized_variant & ART_VARIANT_ANIMATED) != 0
  let tick = if animated { indexed_art_animation_tick(time_ms) } else { 0L }
  if g_indexed_art_cache.profile == profile &&
    g_indexed_art_cache.variant == normalized_variant &&
    g_indexed_art_cache.seed == seed &&
    g_indexed_art_cache.tick == tick {
    return g_indexed_art_cache.frame
  }
  let instance = indexed_art_oracle_instance(g_indexed_art_cache.generation)
  instance.seed = seed
  instance.variant = normalized_variant
  instance.profile = profile
  let frame = instance.render(g_indexed_art_pipeline, time_ms)
  g_indexed_art_cache.profile = profile
  g_indexed_art_cache.variant = normalized_variant
  g_indexed_art_cache.seed = seed
  g_indexed_art_cache.tick = tick
  g_indexed_art_cache.generation += 1
  g_indexed_art_cache.frame = frame
  frame
}

///|
pub fn render_indexed_art(
  profile : Int32,
  variant : Int32,
  seed : Int32,
) -> IndexedArtFrame? {
  render_indexed_art_at(
    profile,
    variant,
    INDEXED_ART_CANONICAL_TICK.to_double(),
    seed,
  )
}
