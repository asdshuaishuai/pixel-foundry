///|
#export_name("pf_pbr_shade")
pub fn pf_pbr_shade(
  base : Int32,
  nx : Double,
  ny : Double,
  nz : Double,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  view_x : Double,
  view_y : Double,
  view_z : Double,
  metallic : Double,
  roughness : Double,
  coat : Double,
  coat_roughness : Double,
  ibl : Double,
  ambient : Double,
) -> Int32 {
  pbr_shade(
    base,
    nx,
    ny,
    nz,
    light_x,
    light_y,
    light_z,
    view_x,
    view_y,
    view_z,
    StackPbrMaterial::new(metallic, roughness, coat, coat_roughness).with_ibl(
      ibl,
    ),
    ambient,
  )
}

///|
#export_name("pf_stack_draw_pbr")
pub fn pf_stack_draw_pbr(
  surface_handle : Int32,
  stack_handle : Int32,
  x : Double,
  y : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  ambient : Double,
  metallic : Double,
  roughness : Double,
  coat : Double,
  coat_roughness : Double,
  ibl : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_stack_lookup(stack_handle)) {
    (Some(surface), Some(stack)) => {
      let light : StackLight = { x: light_x, y: light_y, z: light_z, ambient, }
      draw_stack_pbr(
        surface,
        stack,
        x,
        y,
        yaw,
        squash,
        spacing,
        scale,
        sway_x,
        sway_phase,
        pitch,
        roll,
        light,
        StackPbrMaterial::new(metallic, roughness, coat, coat_roughness).with_ibl(
          ibl,
        ),
      )
    }
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_pbr_outlined")
pub fn pf_stack_draw_pbr_outlined(
  surface_handle : Int32,
  scratch_handle : Int32,
  stack_handle : Int32,
  x : Double,
  y : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  ambient : Double,
  metallic : Double,
  roughness : Double,
  coat : Double,
  coat_roughness : Double,
  ibl : Double,
  outline_color : Int32,
) -> Unit {
  match
    (
      sdk_surface_lookup(surface_handle),
      sdk_surface_lookup(scratch_handle),
      sdk_stack_lookup(stack_handle),
    ) {
    (Some(surface), Some(scratch), Some(stack)) => {
      let light : StackLight = { x: light_x, y: light_y, z: light_z, ambient, }
      draw_stack_pbr_outlined(
        surface,
        scratch,
        stack,
        x,
        y,
        yaw,
        squash,
        spacing,
        scale,
        sway_x,
        sway_phase,
        pitch,
        roll,
        light,
        StackPbrMaterial::new(metallic, roughness, coat, coat_roughness).with_ibl(
          ibl,
        ),
        outline_color,
      )
    }
    _ => ()
  }
}
