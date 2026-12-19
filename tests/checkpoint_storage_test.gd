extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	sim.load_mission({"rows":["BW.."],"goal":99,"ore":11})
	assert(Save.write_slot("m01",sim) == OK)
	assert(Save.read_checkpoint("m01").state.ore == 11)
	assert(Save.checkpoint_ids(["m01","m99","../x","m01"]) == ["m01"])
	sim.ore = 22
	assert(Save.save_checkpoint("m02",sim) == {"checkpoint_error":OK,"latest_error":OK})
	assert(Save.read_checkpoint("m01").state.ore == 11 and Save.read_checkpoint("m02").state.ore == 22)
	assert(Save.read_slot().mission_id == "m02" and Save.checkpoint_ids(["m01","m02"]) == ["m01","m02"])
	sim.ore = 23
	assert(Save.save_checkpoint("m02",sim).latest_error == OK)
	assert(Save.read_checkpoint("m01").state.ore == 11 and Save.read_checkpoint("m02").state.ore == 23)
	# Valid data under the wrong filename is not a checkpoint for either ID.
	assert(Save.write_slot("m02",sim,Save.CHECKPOINT_DIR.path_join("m04.rrs")) == OK)
	assert(Save.read_checkpoint("m04").is_empty())
	assert(Save.save_checkpoint("../x",sim).checkpoint_error != OK)
	# Force a legacy-archive publication failure; its only valid copy must remain latest.
	sim.ore = 33
	assert(Save.write_slot("m03",sim) == OK)
	var obstruct := Save.CHECKPOINT_DIR.path_join("m03.rrs")
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(obstruct)) == OK)
	sim.ore = 55
	var partial := Save.save_checkpoint("m05",sim)
	assert(partial.checkpoint_error == OK and partial.latest_error != OK)
	assert(Save.read_checkpoint("m05").state.ore == 55 and Save.read_slot().mission_id == "m03" and Save.read_slot().state.ore == 33)
	assert(Save.read_checkpoint("m03").state.ore == 33)
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(obstruct)) == OK)
	assert(Save.save_checkpoint("m05",sim).latest_error == OK)
	assert(Save.read_checkpoint("m03").state.ore == 33 and Save.read_slot().mission_id == "m05")
	print("PASS: isolated checkpoints, legacy archive, invalid IDs, and old latest preserved on archive failure")
	quit()
