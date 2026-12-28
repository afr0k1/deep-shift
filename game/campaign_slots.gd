extends RefCounted
## Five independent careers. Position 1 retains the historical user:// paths.
## No profile data is transferred, duplicated, deleted or overwritten on selection.
const Save=preload("res://game/mission_save.gd")
const Campaign=preload("res://missions/campaign.gd")
const SELECTION := "user://campaign_position.cfg"
const COUNT := 5

static func root_for(slot:int)->String:
	assert(slot>=1 and slot<=COUNT)
	return "user://" if slot==1 else "user://campaign_positions/%d/"%slot

static func path_for(slot:int,legacy_path:String)->String:
	assert(legacy_path.begins_with("user://"))
	return root_for(slot)+legacy_path.trim_prefix("user://")

static func read_selection()->int:
	# A genuinely new install uses position 1. A bad pointer must never
	# silently route a new save into an existing career.
	var cfg:=ConfigFile.new()
	var path:=SELECTION
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path+".bak"):path+=".bak"
	if not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
		return 1
	if cfg.load(path)!=OK:return 0
	var slot:Variant=cfg.get_value("campaign","position",0)
	return slot if slot is int and slot>=1 and slot<=COUNT else 0

static func profile(slot:int)->Dictionary:
	var path:=path_for(slot,"user://campaign.cfg")
	var cfg:=ConfigFile.new()
	# A file masquerading as a position directory is not an empty career.
	var root:=root_for(slot).trim_suffix("/")
	if slot>1 and FileAccess.file_exists(root):return {"accessible":false}
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path+".bak"):path+=".bak"
	var error:=cfg.load(path)
	if error==ERR_FILE_NOT_FOUND and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
		return {"accessible":true,"completed":[],"crew":{},"best":{},"results":{},"practices":[]}
	if error!=OK:return {"accessible":false}
	var completed:Variant=cfg.get_value("campaign","completed",[])
	if not completed is Array:completed=[]
	var practices:Variant=cfg.get_value("campaign","completed_practices",[])
	var earned:Array=[]
	if practices is Array:
		for id in practices:
			if id is String and Campaign.practice_parent(id)!="" and not earned.has(id):earned.append(id)
	return {"accessible":true,"practices":earned,"completed":completed.filter(func(id):return id is String and Campaign.PLAYABLE.has(id)), "crew":cfg.get_value("campaign","crew_service",{}),"best":cfg.get_value("campaign","best_mission_ticks",{}),"results":cfg.get_value("campaign","last_mission_results",{})}

static func select(slot:int)->Error:
	if slot<1 or slot>COUNT:return ERR_INVALID_PARAMETER
	if not profile(slot).accessible:return ERR_FILE_CANT_READ
	var dir:=ProjectSettings.globalize_path(root_for(slot))
	if not DirAccess.dir_exists_absolute(dir):
		var created:=DirAccess.make_dir_recursive_absolute(dir)
		if created!=OK:return created
	var cfg:=ConfigFile.new()
	cfg.set_value("campaign","position",slot)
	var error:=cfg.save(SELECTION+".tmp")
	if error!=OK:return error
	return Save._publish(SELECTION+".tmp",SELECTION)
