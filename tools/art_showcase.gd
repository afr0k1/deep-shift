extends SceneTree
## Inspect the actual in-game models close up, without switching away from Godot assets.
## Interactive: godot --path . --script res://tools/art_showcase.gd
## Still: godot --path . --script res://tools/art_showcase.gd -- plan.json output.png

const Crew = preload("res://game/visual/crew_art.gd")
const Industrial = preload("res://game/visual/industrial_art.gd")
const Geology = preload("res://game/visual/cavern_art.gd")
const MineView = preload("res://game/mine_view.gd")
const QUARRY_STAGE := """
shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec2 world_xz;
void vertex() { world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
float seed(vec2 v) { return fract(sin(dot(v,vec2(127.1,311.7)))*43758.54); }
float noise(vec2 p) {
	vec2 g = floor(p);
	vec2 z = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(seed(g),seed(g+vec2(1,0)),z.x),mix(seed(g+vec2(0,1)),seed(g+vec2(1,1)),z.x),z.y);
}
void fragment() {
	vec2 p = world_xz;
	float grain = noise(p*13.0)*0.20 + noise(p*44.0)*0.14;
	float strata = noise(vec2(p.x*3.0+p.y*0.52,p.y*15.0))*0.31;
	float coarse = noise(p*2.7)*0.35;
	ALBEDO = mix(vec3(0.022,0.030,0.033),vec3(0.052,0.061,0.064),grain+strata+coarse);
	ROUGHNESS = 0.79;
	SPECULAR = 0.22;
}
"""

const DISPLAY_NAMES := {
	"miner":"Miner", "mine_wall":"Adjacent mine wall", "tool_store":"Tool Store", "power_station":"Power Station",
	"teleport_pad":"Teleport Pad", "support_station":"Support Station", "small_digger":"Small Digger",
	"granite_grinder":"Granite Grinder", "small_truck":"Small Transport Truck", "rapid_rider":"Rapid Rider",
}
const BUILDINGS := ["tool_store","power_station","teleport_pad","support_station"]

var _stage := Node3D.new()
var _camera := Camera3D.new()
var _crew := Crew.new()
var _industry := Industrial.new()
var _geology := Geology.new()
var _captions := []
var _controls: Label
var _center := Vector3.ZERO
var _eye := 19.0
var _pitch := 24.0
var _framing := 2.85
var _labels := true
var _interactive := false
var _output := ""

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var plan := {}
	if args.size() == 1 and args[0] == "--validate":
		plan = {"models":DISPLAY_NAMES.keys(),"labels":false}
	elif args.size() == 2:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		if not data is Dictionary:
			_fail("The showcase plan must be a JSON object.")
			return
		plan = data
		_output = args[1]
	elif not args.is_empty():
		_fail("Usage: -- plan.json output.png, or no arguments for the interactive preview.")
		return
	else:
		_interactive = true
	if DisplayServer.get_name() == "headless" and (_interactive or not _output.is_empty()):
		_fail("The showcase needs a graphical window to preview or capture. Use -- --validate for the headless build check.")
		return
	root.title = "Deep Shift | Art showcase"
	# Screenshot dimensions should not inherit the 16:10 gameplay canvas's letterboxing.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = Vector2i.ZERO
	if not _output.is_empty(): root.borderless = true
	root.size = Vector2i(clampi(int(plan.get("width",1440)),640,2560),clampi(int(plan.get("height",900)),480,1600))
	root.msaa_3d = Viewport.MSAA_4X
	_labels = bool(plan.get("labels",true))
	_eye = float(plan.get("yaw",19.0))
	_pitch = clampf(float(plan.get("elevation",24.0)),5.0,75.0)
	var items: Variant = plan.get("models",["miner","small_digger","tool_store"])
	if not items is Array or items.is_empty() or items.size() > 12:
		_fail("Set models to an array of 1–12 supported asset names.")
		return
	for entry in items:
		if not entry is String or not DISPLAY_NAMES.has(entry):
			_fail("Unknown showcase model: %s" % str(entry))
			return
	root.add_child(_stage)
	_stage.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	_camera.near = 0.05
	_camera.far = 45.0
	_light_stage()
	_install_floor()
	var ui := CanvasLayer.new()
	_stage.add_child(ui)
	if _labels: _add_header(ui)
	var arrangement := Vector2.ZERO
	var cursor: float = 0.0
	var lineup: Array[Node3D] = []
	for name in items:
		var model: Node3D
		if name == "miner": model = _crew.miner()
		elif name == "mine_wall": model = _geology.tile_with_neighbors("wall",37, 0)
		elif name in BUILDINGS:
			model = _industry.building(name,bool(plan.get("powered",true)),clampi(int(plan.get("level",1)),1,2))
		else: model = _crew.vehicle(name)
		if bool(plan.get("game_scale",false)):
			if name in MineView.VEHICLE_TARGET_SIZE:
				model.scale *= MineView.render_vehicle_scale(name, _visual_bounds(model,model.transform))
			elif name in BUILDINGS:
				var ext := _visual_bounds(model,model.transform)
				var ex := maxf(absf(ext.position.x),absf(ext.end.x))
				var ez := maxf(absf(ext.position.z),absf(ext.end.z))
				model.scale *= Vector3(minf(1.15,0.489/maxf(ex,0.001)),1.32,minf(1.15,0.489/maxf(ez,0.001)))
		var bounds := _visual_bounds(model,Transform3D(model.basis,Vector3.ZERO))
		if not bounds.has_volume():
			_fail("No visible mesh for %s." % name)
			model.free()
			return
		var span := maxf(0.78,bounds.size.x)
		model.position = Vector3(cursor+span*0.5-bounds.get_center().x,-bounds.position.y+0.028,-bounds.get_center().z)
		_stage.add_child(model)
		lineup.append(model)
		if _labels:
			var title := _label(DISPLAY_NAMES[name],21,Color("d4e5e6"))
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ui.add_child(title)
			_captions.append([title,Vector3(cursor+span*0.5,0.012,0.83)])
		_install_plinth(cursor+span*0.5,span,bounds.size.z)
		cursor += span + 0.49
		arrangement.y = maxf(arrangement.y,bounds.size.y)
	arrangement.x = cursor-0.49
	_center = Vector3(arrangement.x*0.5,arrangement.y*0.46,0.03)
	var screen_aspect := float(root.size.x)/root.size.y
	_framing = float(plan.get("size",maxf(1.47,1.04+arrangement.y*0.80)+arrangement.x*0.045))
	_framing = maxf(_framing,(arrangement.x+1.15)/screen_aspect)
	_apply_camera()
	if plan.has("eye") and plan.has("look"):
		if not _is_vector(plan.eye) or not _is_vector(plan.look):
			_fail("eye and look must be 3-number arrays.")
			return
		if _vec3(plan.eye).is_equal_approx(_vec3(plan.look)):
			_fail("eye and look must be different.")
			return
		_camera.position = _vec3(plan.eye)
		_camera.look_at(_vec3(plan.look))
	if plan.has("size"):
		_camera.size = clampf(float(plan.size),0.45,14.0)
	print("ART_SHOWCASE_MODELS ", lineup.size(), " width=", arrangement.x, " height=", arrangement.y)
	if args.size() == 1:
		quit(OK)
		return
	await process_frame
	_place_captions()
	if not _output.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var result := image.save_png(_output)
		print("ART_SHOWCASE_FRAME ", image.get_size(), " ", result)
		quit(result)
	else:
		root.window_input.connect(_input_window)
		root.size_changed.connect(_place_captions)

func _light_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("10181e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9ab7bf")
	env.ambient_light_energy = 0.53
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_camera.environment = env
	_directional(Vector3(-44,-36,0),Color("ffeed9"),0.97,true)
	_directional(Vector3(-23,143,0),Color("93d9ec"),0.74,false)
	_directional(Vector3(-20,63,0),Color("bacce4"),0.31,false)

func _directional(rotation: Vector3, color: Color, energy: float, shadow: bool) -> void:
	var light := DirectionalLight3D.new()
	_stage.add_child(light)
	light.rotation_degrees = rotation
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = shadow
	light.directional_shadow_max_distance = 15.0
	light.shadow_bias = 0.42
	light.shadow_normal_bias = 1.12

func _install_floor() -> void:
	var geom := PlaneMesh.new()
	geom.size = Vector2(70,70)
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = QUARRY_STAGE
	mat.shader = shader
	var floor := MeshInstance3D.new()
	_stage.add_child(floor)
	floor.mesh = geom
	floor.material_override = mat
	floor.position.y = -0.11
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _install_plinth(x: float, width: float, depth: float) -> void:
	var base := CylinderMesh.new()
	base.radial_segments = 8
	base.rings = 0
	base.bottom_radius = 0.5
	base.top_radius = 0.46
	base.height = 1.0
	var draw := MeshInstance3D.new()
	draw.mesh = base
	var style := StandardMaterial3D.new()
	style.albedo_color = Color("293941")
	style.roughness = 0.66
	style.metallic = 0.38
	draw.material_override = style
	_stage.add_child(draw)
	draw.position = Vector3(x,-0.047,0.0)
	draw.scale = Vector3(width + 0.32,0.13,maxf(0.95,depth+0.24))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("719aa1")
	material.roughness = 0.52
	var plate := MeshInstance3D.new()
	plate.mesh = BoxMesh.new()
	plate.material_override = material
	_stage.add_child(plate)
	plate.scale = Vector3(width*0.56,0.018,0.038)
	plate.position = Vector3(x,0.010,maxf(0.39,depth*0.41))

func _visual_bounds(node: Node3D, tf: Transform3D) -> AABB:
	if not node.visible: return AABB()
	var out := AABB()
	if node is MeshInstance3D and node.mesh != null:
		out = tf * node.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var part := _visual_bounds(child,tf*child.transform)
			if part.has_volume():
				out = out.merge(part) if out.has_volume() else part
	return out

func _apply_camera() -> void:
	var y := deg_to_rad(_eye)
	var p := deg_to_rad(_pitch)
	_camera.position = _center + Vector3(sin(y)*cos(p),sin(p),cos(y)*cos(p))*9.5
	_camera.look_at(_center,Vector3.UP)
	_camera.size = _framing
	_place_captions()

func _input_window(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_eye -= event.relative.x*0.32
		_pitch = clampf(_pitch+event.relative.y*0.28,5.0,75.0)
		_apply_camera()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_framing = clampf(_framing*(0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11),0.45,14.0)
		_apply_camera()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		quit(OK)

func _add_header(ui: CanvasLayer) -> void:
	var title := _label("DEEP SHIFT",34,Color("f1e7d5"))
	title.position = Vector2(44,34)
	ui.add_child(title)
	var desc := _label("MODEL SHOWCASE  /  IN-ENGINE",16,Color("8fa4a8"))
	desc.position = Vector2(47,78)
	ui.add_child(desc)
	var accent := ColorRect.new()
	accent.color = Color("c89653")
	accent.position = Vector2(46,111)
	accent.size = Vector2(56,2)
	ui.add_child(accent)
	if _interactive:
		_controls = _label("Drag to orbit   /   Scroll to zoom   /   Esc to close",15,Color("b1c2c6"))
		ui.add_child(_controls)

func _place_captions() -> void:
	for pair in _captions:
		var label: Label = pair[0]
		var point: Vector3 = pair[1]
		var screen := _camera.unproject_position(point)
		label.size.x = 280
		label.position = screen+Vector2(-140,8)
		label.visible = not _camera.is_position_behind(point)
	if is_instance_valid(_controls):
		_controls.position = Vector2(44,root.size.y-50)

func _label(words: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",Color("111820"))
	label.add_theme_constant_override("outline_size",5)
	return label

func _is_vector(value: Variant) -> bool:
	if not value is Array or value.size() != 3: return false
	for coordinate in value:
		if not (coordinate is float or coordinate is int): return false
	return true

func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]),float(v[1]),float(v[2]))

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
