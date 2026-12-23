///|
let sdk_grammar_plants : HandlePool[GrammarPlant] = HandlePool::new(SDK_CAP)

///|
#export_name("pf_grammar_generate")
pub fn pf_grammar_generate(
  preset : Int32,
  derivation_step : Int32,
  angle_degrees : Double,
  step_length : Double,
  seed : Int32,
) -> Int32 {
  sdk_grammar_plants.register(
    generate_grammar_preset(
      preset, derivation_step, angle_degrees, step_length, seed,
    ),
  )
}

///|
#export_name("pf_grammar_destroy")
pub fn pf_grammar_destroy(handle : Int32) -> Unit {
  sdk_grammar_plants.destroy(handle)
}

///|
#export_name("pf_grammar_segment_count")
pub fn pf_grammar_segment_count(handle : Int32) -> Int32 {
  match sdk_grammar_plants.lookup(handle) {
    Some(plant) => plant.segment_count()
    None => 0
  }
}

///|
#export_name("pf_grammar_segment_ptr")
pub fn pf_grammar_segment_ptr(handle : Int32) -> FixedArray[Double] {
  match sdk_grammar_plants.lookup(handle) {
    Some(plant) => plant.segment_data()
    None => FixedArray::make(0, 0.0)
  }
}

///|
#export_name("pf_grammar_leaf_count")
pub fn pf_grammar_leaf_count(handle : Int32) -> Int32 {
  match sdk_grammar_plants.lookup(handle) {
    Some(plant) => plant.leaf_count()
    None => 0
  }
}

///|
#export_name("pf_grammar_leaf_ptr")
pub fn pf_grammar_leaf_ptr(handle : Int32) -> FixedArray[Double] {
  match sdk_grammar_plants.lookup(handle) {
    Some(plant) => plant.leaf_data()
    None => FixedArray::make(0, 0.0)
  }
}

///|
#export_name("pf_grammar_preset_count")
pub fn pf_grammar_preset_count() -> Int32 {
  grammar_preset_count()
}
