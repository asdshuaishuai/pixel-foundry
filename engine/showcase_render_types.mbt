///|
/// Stable typed dispatch for the 8 native Showcase canvases.
pub enum ShowcaseKind {
  ShowcaseStudio
  ShowcaseGallery
  ShowcaseOrrery
  ShowcasePhysics
  ShowcaseAtmosphere
  ShowcaseSolar
  ShowcaseCity
  ShowcaseBlackhole
}

///|
/// Generator-facing time controls. Defaults reproduce the native demo clocks.
pub struct ShowcaseParams {
  speed : Double
  phase : Double
}

///|
pub fn ShowcaseParams::default() -> ShowcaseParams {
  { speed: 1.0, phase: 0.0, }
}

///|
pub fn ShowcaseParams::new(speed : Double, phase : Double) -> ShowcaseParams {
  { speed, phase, }
}

///|
pub fn ShowcaseParams::time(self : ShowcaseParams, time : Double) -> Double {
  self.speed * time + self.phase
}

///|
/// Explicit mutable state for the deterministic stepped physics sandbox.
pub struct ShowcasePhysicsState {
  mut last_t : Double
  mut acc : Double
  mut started : Bool
}

///|
pub fn ShowcasePhysicsState::new() -> ShowcasePhysicsState {
  { last_t: -1.0, acc: 0.0, started: false, }
}

///|
/// Stages, cameras, scratch surfaces and simulation state are owned by the
/// caller. Independent contexts do not share mutable demo state.
pub struct ShowcaseRenderContext {
  studio_stage : Stage
  studio_camera : OrbitCamera
  studio_scratch : Surface
  gallery_stage : Stage
  gallery_camera : OrbitCamera
  gallery_scratch : Surface
  orrery_stage : Stage
  orrery_camera : OrbitCamera
  orrery_scratch : Surface
  physics_world : PhysicsWorld
  physics_stage : Stage
  physics_camera : OrbitCamera
  physics_scratch : Surface
  physics_state : ShowcasePhysicsState
  atmosphere_stage : Stage
  atmosphere_camera : OrbitCamera
  atmosphere_scratch : Surface
  solar_stage : Stage
  solar_camera : OrbitCamera
  solar_scratch : Surface
  city_stage : Stage
  city_camera : OrbitCamera
  city_scratch : Surface
}

///|
pub fn ShowcaseRenderContext::new() -> ShowcaseRenderContext {
  {
    studio_stage: build_studio_stage(),
    studio_camera: OrbitCamera::new(160.0, 112.0, 0.0, 0.72, 1.0),
    studio_scratch: Surface::new(320, 180),
    gallery_stage: build_gallery_stage(),
    gallery_camera: OrbitCamera::new(160.0, 108.0, 0.0, 0.66, 1.0),
    gallery_scratch: Surface::new(320, 180),
    orrery_stage: build_orrery_stage(),
    orrery_camera: OrbitCamera::new(160.0, 108.0, 0.0, 0.66, 1.0),
    orrery_scratch: Surface::new(320, 180),
    physics_world: build_physics_world(),
    physics_stage: build_physics_stage(),
    physics_camera: OrbitCamera::new(160.0, 116.0, 0.0, 0.68, 1.0),
    physics_scratch: Surface::new(320, 180),
    physics_state: ShowcasePhysicsState::new(),
    atmosphere_stage: build_atmosphere_stage(),
    atmosphere_camera: OrbitCamera::new(160.0, 110.0, 0.0, 0.58, 1.0),
    atmosphere_scratch: Surface::new(320, 180),
    solar_stage: build_solar_stage(),
    solar_camera: OrbitCamera::new(160.0, 96.0, 0.0, 0.58, 1.0),
    solar_scratch: Surface::new(320, 180),
    city_stage: build_city_stage(),
    city_camera: OrbitCamera::new(160.0, 112.0, 0.0, 0.62, 1.0),
    city_scratch: Surface::new(320, 180),
  }
}

///|
/// Legacy wrappers share one context; generator callers can create their own.
let g_showcase_render_context : ShowcaseRenderContext = ShowcaseRenderContext::new()

///|
/// Closed typed dispatch: no function pointers and no hidden output surface.
pub fn showcase_render(
  surface : Surface,
  kind : ShowcaseKind,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  match kind {
    ShowcaseStudio => showcase_draw_studio(surface, params, time, context)
    ShowcaseGallery => showcase_draw_gallery(surface, params, time, context)
    ShowcaseOrrery => showcase_draw_orrery(surface, params, time, context)
    ShowcasePhysics => showcase_draw_physics(surface, params, time, context)
    ShowcaseAtmosphere =>
      showcase_draw_atmosphere(surface, params, time, context)
    ShowcaseSolar => showcase_draw_solar(surface, params, time, context)
    ShowcaseCity => showcase_draw_city(surface, params, time, context)
    ShowcaseBlackhole => showcase_draw_blackhole(surface, params, time)
  }
}
