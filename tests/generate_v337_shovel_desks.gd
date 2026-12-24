extends SceneTree
# Validation harness for historical v337 pack only; works through the real desk.
const Game=preload("res://game/main.tscn")
func _initialize():call_deferred("go")
func go():
	var g=Game.instantiate();root.add_child(g);await process_frame
	g.menu.mission_selected.emit("m03");g.set_process(false);g._process(0.)
	var h=g.hud;h._job_disclosure.pressed.emit()
	h._job_rows.build[3].pressed.emit()
	for mode in 3:
		for paused in 2:
			if paused:h._job_rows.dig[0].pressed.emit()
			g.hud.save_requested.emit()
			var dest=OS.get_cmdline_user_args()[-1]+"/mode%d-mask%d.rrs"%[mode,paused]
			assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://mission_save.rrs"),dest)==OK)
			if paused:h._job_rows.dig[0].pressed.emit()
		h._rubble_priority_button.pressed.emit()
	print("V337_SAVED_SIX_REAL_DESKS");g.queue_free();await process_frame;quit()
