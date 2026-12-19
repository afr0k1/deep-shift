extends RefCounted
## Physical confirmation on the Tool Store's existing five intake lenses.
const LIFE := .68
const ACCEPTED := Color(.20,.94,.085)
const EMISSION := Color(.035,.68,.018)
var _pending := false
var _model: MeshInstance3D
var _lens := -1
var _age := LIFE
var _source: StandardMaterial3D
var _original_override: Material
var _pulse: StandardMaterial3D
var _wash: OmniLight3D

func trigger() -> void:
	_pending = true

func needs_frame() -> bool:
	return _pending or _pulse != null

func reset() -> void:
	_pending = false
	_restore_lens()

func update(model: MeshInstance3D, dt: float) -> void:
	if _pulse != null and (not is_instance_valid(_model) or model != _model):
		_restore_lens()
	if _pending:
		_pending = false
		if model != null and model.is_visible_in_tree() and dt > 0.0:
			_begin(model)
	if _pulse == null: return
	if model == null or not model.is_visible_in_tree():
		_restore_lens()
		return
	if dt <= 0.0:
		if _wash.light_energy <= .001: _restore_lens()
		return
	var heat := smoothstep(0.0,.07,_age)*(1.0-smoothstep(.22,LIFE,_age))
	_pulse.albedo_color = _source.albedo_color.lerp(ACCEPTED,heat)
	_pulse.emission = _source.emission.lerp(EMISSION,heat)
	_pulse.emission_energy_multiplier = lerpf(_source.emission_energy_multiplier,1.30,heat)
	_wash.light_energy = heat*.72
	_age += dt
	if _age >= LIFE: _restore_lens()

func _begin(model: MeshInstance3D) -> void:
	_restore_lens()
	if model.mesh == null: return
	for i in model.mesh.get_surface_count():
		var base := model.mesh.surface_get_material(i) as StandardMaterial3D
		if base == null or base.resource_name != "LampCyan": continue
		_model = model
		_lens = i
		_original_override = model.get_surface_override_material(_lens)
		_source = _original_override as StandardMaterial3D if _original_override != null else base
		if _source == null:
			_restore_lens()
			return
		_pulse = _source.duplicate() as StandardMaterial3D
		model.set_surface_override_material(_lens,_pulse)
		_wash = OmniLight3D.new()
		_wash.name = "IntakeLensSpill"
		_wash.position = Vector3(0,.44,.155)
		_wash.light_color = ACCEPTED
		_wash.light_energy = 0.0
		_wash.omni_range = .48
		_wash.omni_attenuation = 1.4
		model.add_child(_wash)
		_age = 0.0
		return

func _restore_lens() -> void:
	if is_instance_valid(_model) and _lens >= 0:
		_model.set_surface_override_material(_lens,_original_override)
	if is_instance_valid(_wash):
		_wash.hide()
		_wash.queue_free()
	_wash = null
	_model = null
	_lens = -1
	_age = LIFE
	_source = null
	_original_override = null
	_pulse = null
