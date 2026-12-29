extends RefCounted
## Applies live, renderer-compatible graphics preferences. Campaign saves are separate.

const SAVE_PATH := "user://graphics.cfg"
const HUD_SCALES := ["auto","compact","large"]
const CAMERA_SPEED_MIN := 25
const CAMERA_SPEED_MAX := 150
const CAVE_LIGHT_MIN := 70
const CAVE_LIGHT_MAX := 130
const DEFAULTS := {"quality":"medium","fullscreen":false,"vsync":true,"hud_scale":"auto","sound_volume":75,"machine_volume":100,"music_volume":75,"orbit_speed":100,"edge_pan":true,"field_hints":true,"cave_light":100,"classic_selection_hold":false,"context_terrain_card":false}
const PRESETS := {
	"low": {"msaa":Viewport.MSAA_DISABLED,"scale":0.76},
	"medium": {"msaa":Viewport.MSAA_2X,"scale":0.94},
	"high": {"msaa":Viewport.MSAA_4X,"scale":1.0},
}

var _prefs: Dictionary = DEFAULTS.duplicate()

func snapshot() -> Dictionary:
	return _prefs.duplicate()

func set_preferences(values: Dictionary) -> void:
	var quality: Variant = values.get("quality")
	if (quality is String or quality is StringName) and PRESETS.has(String(quality)):
		_prefs.quality = String(quality)
	var hud_scale: Variant = values.get("hud_scale")
	if (hud_scale is String or hud_scale is StringName) and String(hud_scale) in HUD_SCALES:
		_prefs.hud_scale = String(hud_scale)
	for key in ["sound_volume","machine_volume","music_volume"]:
		var volume: Variant = values.get(key)
		if volume is int:
			_prefs[key] = clampi(volume,0,100)
	var orbit_speed: Variant = values.get("orbit_speed")
	if orbit_speed is int:
		_prefs.orbit_speed = clampi(orbit_speed, CAMERA_SPEED_MIN, CAMERA_SPEED_MAX)
	var cave_light: Variant = values.get("cave_light")
	if cave_light is int:
		_prefs.cave_light = clampi(cave_light,CAVE_LIGHT_MIN,CAVE_LIGHT_MAX)
	for key in ["fullscreen","vsync","edge_pan","field_hints","classic_selection_hold","context_terrain_card"]:
		var value: Variant = values.get(key)
		if value is bool:
			_prefs[key] = value

func load_preferences() -> Error:
	_prefs = DEFAULTS.duplicate()
	var config := ConfigFile.new()
	var result := config.load(SAVE_PATH)
	if result == ERR_FILE_NOT_FOUND:
		return OK
	if result != OK:
		return result
	var data := {}
	for key in DEFAULTS:
		data[key] = config.get_value("graphics",key,DEFAULTS[key])
	set_preferences(data)
	return OK

func save_preferences() -> Error:
	var config := ConfigFile.new()
	for key in DEFAULTS:
		config.set_value("graphics",key,_prefs[key])
	var pending := SAVE_PATH + ".tmp"
	var result := config.save(pending)
	if result != OK:
		return result
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(SAVE_PATH))

func apply(window: Window, lighting: Node = null) -> void:
	var preset: Dictionary = PRESETS[_prefs.quality]
	window.msaa_3d = preset.msaa
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	window.scaling_3d_scale = preset.scale
	if DisplayServer.get_name() != "headless" and not OS.has_feature("android"):
		var fullscreen := window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
		if bool(_prefs.fullscreen) != fullscreen:
			window.mode = Window.MODE_FULLSCREEN if _prefs.fullscreen else Window.MODE_WINDOWED
		var sync := DisplayServer.VSYNC_ENABLED if _prefs.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode(window.get_window_id()) != sync:
			DisplayServer.window_set_vsync_mode(sync,window.get_window_id())
	if is_instance_valid(lighting) and lighting.has_method("set_quality"):
		lighting.set_quality(_prefs.quality)
		if lighting.has_method("set_cave_light"):lighting.set_cave_light(_prefs.cave_light)
