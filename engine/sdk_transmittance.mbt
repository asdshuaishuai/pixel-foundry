///|
#export_name("pf_stack_draw_transmittance")
pub fn pf_stack_draw_transmittance(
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
  atlas_size : Int32,
  area_samples : Int32,
  area_radius : Double,
  absorption : Double,
  soft_shadow : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_stack_lookup(stack_handle)) {
    (Some(surface), Some(stack)) => {
      let light : StackLight = { x: light_x, y: light_y, z: light_z, ambient, }
      draw_stack_transmittance(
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
        StackTransmittanceSettings::new(
          atlas_size, area_samples, area_radius, absorption,
        ).with_soft_shadow(soft_shadow),
      )
    }
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_transmittance_outlined")
pub fn pf_stack_draw_transmittance_outlined(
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
  atlas_size : Int32,
  area_samples : Int32,
  area_radius : Double,
  absorption : Double,
  soft_shadow : Double,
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
      draw_stack_transmittance_outlined(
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
        StackTransmittanceSettings::new(
          atlas_size, area_samples, area_radius, absorption,
        ).with_soft_shadow(soft_shadow),
        outline_color,
      )
    }
    _ => ()
  }
}
