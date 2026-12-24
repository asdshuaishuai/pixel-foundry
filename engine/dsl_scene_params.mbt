///|
fn DslScene::param_env(self : DslScene) -> DslParamEnv {
  self.params.env()
}

///|
fn DslScene::validate_params(self : DslScene) -> Result[Unit, DslError] {
  self.params.validate()
}

///|
#warnings("-unused_value")
fn DslScene::set_params(
  self : DslScene,
  updates : Array[DslParamUpdate],
) -> Result[Unit, DslError] {
  self.params.set_params(updates)
}

///|
fn DslScene::set_param_number(
  self : DslScene,
  index : Int32,
  value : Double,
) -> Result[Unit, DslError] {
  self.params.set_number(index, value)
}

///|
fn DslScene::set_param_bool(
  self : DslScene,
  index : Int32,
  value : Bool,
) -> Result[Unit, DslError] {
  self.params.set_bool(index, value)
}

///|
fn DslScene::set_param_enum(
  self : DslScene,
  index : Int32,
  value : Int32,
) -> Result[Unit, DslError] {
  self.params.set_enum(index, value)
}
