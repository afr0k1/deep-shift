extends SceneTree
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func _initialize():
	for mode in 3:
		for paused in 2:
			var fname=OS.get_cmdline_user_args()[-1]+"/mode%d-mask%d.rrs"%[mode,paused]
			var bytes=FileAccess.get_file_as_bytes(fname)
			var original=bytes_to_var(bytes.slice(Save.HEADER_BYTES))
			assert(original.state.job_order==["build","dig","haul"] and original.state.resource_priority.get("rubble_mode",0)==mode and original.state.resource_priority.get("paused_jobs",0)==paused)
			var loaded=Save.read_slot(fname);var s=Sim.new();assert(Save.restore(s,loaded))
			assert(s.job_order==(["build","clear","dig","haul"] if mode==1 else ["build","dig","clear","haul"]))
			assert(s.job_enabled("dig")==not bool(paused) and s.job_enabled("clear")==not bool(paused or mode==2))
			assert(s.resource_priority.get("legacy_mixed_orders",false)==(mode==0) and not s.resource_priority.has("rubble_mode"))
			assert(FileAccess.get_file_as_bytes(fname)==bytes)
			for invalid in ["duplicate","mixed-shape","fifth-bit"]:
				var bad=loaded.duplicate(true)
				match invalid:
					"duplicate":bad.state.job_order[0]=bad.state.job_order[1]
					"mixed-shape":bad.state.resource_priority["rubble_mode"]=1
					"fifth-bit":bad.state.resource_priority["paused_jobs"]=16
				assert(not Save.restore(Sim.new(),bad))
	print("SIX_V337_DESKS_VALIDATED and malformed records rejected");quit()
