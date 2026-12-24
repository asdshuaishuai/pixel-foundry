///|
/// Stable typed dispatch for the 22 native Labs canvases.
pub enum LabKind {
  LabScene
  LabSlice
  LabTokens
  LabForge
  LabRig
  LabBlend
  LabPattern
  LabSnapshot
  LabTimeline
  LabMath
  LabField
  LabWarp
  LabCurve
  LabSdf
  LabPbr
  LabTransmittance
  LabFourier
  LabGrammar
  LabGrid
  LabGeometry
  LabFlame
  LabHq
}

///|
/// Generator-facing time controls. Defaults reproduce the native demo clocks.
pub struct LabParams {
  speed : Double
  phase : Double
}

///|
pub fn LabParams::default() -> LabParams {
  { speed: 1.0, phase: 0.0, }
}

///|
pub fn LabParams::new(speed : Double, phase : Double) -> LabParams {
  { speed, phase, }
}

///|
pub fn LabParams::time(self : LabParams, time : Double) -> Double {
  self.speed * time + self.phase
}

///|
/// Mutable scratch and animation state is owned by the caller. A context can be
/// reused for sequential frames or created independently for a generator.
pub struct LabRenderContext {
  scene_scratch : Surface
  lab_scratch : Surface
  forge_scratch : Surface
  rig_scratch : Surface
  blend_layer : Surface
  snap_live : Surface
  snap_restored : Surface
  pbr_scratch : Surface
  transmittance_scratch : Surface
  anim_blend_orb : Sprite2D
  car_rig : Rig
  timeline : Timeline
  anim_log : LabAnimLog
  timeline_state : LabTimelineState
}

///|
pub struct LabAnimLog {
  mut last : String
  mut count : Int32
}

///|
pub fn LabAnimLog::new() -> LabAnimLog {
  { last: "READY", count: 0, }
}

///|
pub fn LabAnimLog::push(self : LabAnimLog, name : String) -> Unit {
  self.last = name
  self.count += 1
}

///|
pub struct LabTimelineState {
  mut last_t : Double
}

///|
pub fn LabTimelineState::new() -> LabTimelineState {
  { last_t: -1.0, }
}

///|
pub fn LabTimelineState::advance_to(
  self : LabTimelineState,
  timeline : Timeline,
  t : Double,
) -> Unit {
  if self.last_t < 0.0 || t < self.last_t {
    self.last_t = t
    return
  }
  let mut dt = t - self.last_t
  if dt > 0.05 {
    dt = 0.05
  }
  if dt > 0.0 {
    timeline.advance(dt)
    self.last_t = t
  }
}

///|
pub fn LabRenderContext::new() -> LabRenderContext {
  let anim_log = LabAnimLog::new()
  let timeline = build_demo_timeline(anim_log)
  {
    scene_scratch: Surface::new(320, 180),
    lab_scratch: Surface::new(240, 144),
    forge_scratch: Surface::new(320, 132),
    rig_scratch: Surface::new(320, 132),
    blend_layer: Surface::new(20, 20),
    snap_live: Surface::new(60, 40),
    snap_restored: Surface::new(60, 40),
    pbr_scratch: Surface::new(320, 132),
    transmittance_scratch: Surface::new(320, 132),
    anim_blend_orb: Sprite2D::new(16, 16),
    car_rig: build_car_rig(),
    timeline,
    anim_log,
    timeline_state: LabTimelineState::new(),
  }
}

///|
/// Legacy wrappers share one context, while generator callers can allocate their
/// own without touching any demo output surface.
let g_lab_render_context : LabRenderContext = LabRenderContext::new()

///|
/// Closed typed dispatch: no function pointers and no hidden output surface.
pub fn labs_render(
  surface : Surface,
  kind : LabKind,
  params : LabParams,
  time : Double,
  context : LabRenderContext,
) -> Unit {
  match kind {
    LabScene => labs_draw_scene(surface, params, time, context)
    LabSlice => labs_draw_slice_lab(surface, params, time, context)
    LabTokens => labs_draw_tokens(surface, params, time, context)
    LabForge => labs_draw_forge(surface, params, time, context)
    LabRig => labs_draw_rig(surface, params, time, context)
    LabBlend => labs_draw_blend(surface, params, time, context)
    LabPattern => labs_draw_pattern(surface, params, time, context)
    LabSnapshot => labs_draw_snapshot(surface, params, time, context)
    LabTimeline => labs_draw_timeline(surface, params, time, context)
    LabMath => labs_draw_math(surface, params, time, context)
    LabField => labs_draw_field(surface, params, time, context)
    LabWarp => labs_draw_warp(surface, params, time, context)
    LabCurve => labs_draw_curve(surface, params, time, context)
    LabSdf => labs_draw_sdf(surface, params, time, context)
    LabPbr => labs_draw_pbr(surface, params, time, context)
    LabTransmittance => labs_draw_transmittance(surface, params, time, context)
    LabFourier => labs_draw_fourier(surface, params, time, context)
    LabGrammar => labs_draw_grammar(surface, params, time, context)
    LabGrid => labs_draw_grid(surface, params, time, context)
    LabGeometry => labs_draw_geometry(surface, params, time, context)
    LabFlame => labs_draw_flame(surface, params, time, context)
    LabHq => labs_draw_hq(surface, params, time, context)
  }
}
