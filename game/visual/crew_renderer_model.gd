extends RefCounted
## Compatibility multiplies vertex colours in display space, Forward+ in
## linear space. Select by the renderer actually running (including fallbacks),
## never by OS/project preferences. Other methods keep the unmodified model.
const ORIGINAL := "res://game/assets/crew_miner.glb"
const COMPAT := "res://game/assets/crew_miner_compat.glb"
const LINEAR := "res://game/assets/crew_miner_linear.glb"
static var _scenes:Dictionary = {}
static func path_for(method:String)->String:
	if method=="gl_compatibility":return COMPAT
	if method=="forward_plus":return LINEAR
	return ORIGINAL
static func instantiate()->Node3D:
	var path:=path_for(RenderingServer.get_current_rendering_method())
	if not _scenes.has(path):
		_scenes[path]=load(path) as PackedScene
	return _scenes[path].instantiate() as Node3D
