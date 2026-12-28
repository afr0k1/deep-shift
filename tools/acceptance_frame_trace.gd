extends SceneTree
## Opt-in passive human-play trace. No automation, resize, cap, tick, camera,
## rendering, audio, game-setting or save writes by the observer itself.
## Only run from a separate QA project copy/profile, with a directory
## component deep-shift-acceptance-qa and user://acceptance-profile.marker
## containing DEEP_SHIFT_ACCEPTANCE_QA_V1.
## --script res://tools/acceptance_frame_trace.gd -- --qa-profile PATH --trace NEW.csv
## Quit the ordinary game normally to finish the CSV; a forced kill
## leaves no complete footer. Reported engine counters are not raster proof.
const Game=preload("res://game/main.tscn")
const MARKER="DEEP_SHIFT_ACCEPTANCE_QA_V1"
const HEADER=["record","seq","mono_us","delta_s","mission","tick","speed","base_pace","world","menu","pause_menu","modal","paused","finished","failed","display","render_method","render_driver","width","height","engine_max_fps","physics_hz","max_physics_steps","time_scale","drawn_frames","scene_nodes","workers","buildings","piles","revealed","creatures","render_objects","render_primitives","draw_calls"]
class Observer extends Node:
	var game
	var file:FileAccess
	var sequence:int=0
	var rows:Array[PackedStringArray]=[]
	var last_flush:int=0
	var failed:=false
	var display_name:String
	var render_method:String
	var render_driver:String
	func _ready():
		# Snapshot actual server APIs, not the configured project backend.
		display_name=DisplayServer.get_name()
		render_method=RenderingServer.get_current_rendering_method()
		render_driver=RenderingServer.get_current_rendering_driver_name()
		if render_method.is_empty():render_method="unknown"
		if render_driver.is_empty():render_driver="unknown"
		last_flush=Time.get_ticks_usec()
	func _process(delta:float):
		if failed or not is_instance_valid(game):return
		var stamp:=Time.get_ticks_usec()
		var sim=game.sim
		var modal:bool=game.graphics_menu.visible or game._evacuation_dialog.visible or game._name_dialog.visible or game._quit_dialog.visible
		var size:Vector2i=get_tree().root.size
		var row:Array=[ "frame",sequence,stamp,delta,game.current_id,sim.elapsed_ticks,game.speed,game.BASE_GAME_PACE,
			int(game.world.visible),int(game.menu.visible),int(game.pause_menu.visible),int(modal),int(game.paused),int(sim.finished),int(sim.failed),
			display_name,render_method,render_driver,size.x,size.y,Engine.max_fps,Engine.physics_ticks_per_second,Engine.max_physics_steps_per_frame,Engine.time_scale,
			Engine.get_frames_drawn(),get_tree().get_node_count(),sim.workers.size(),sim.structures.size(),sim.piles.size(),sim.revealed.size(),sim.monsters.size(),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
		var fields:=PackedStringArray()
		for value in row:fields.append(str(value))
		rows.append(fields)
		sequence+=1
		# Bounded memory even on lengthy human acceptance sessions.
		if rows.size()>=120 or stamp-last_flush>=1000000:_flush()
	func _flush():
		if failed:return
		for row in rows:file.store_csv_line(row)
		rows.clear()
		file.flush()
		last_flush=Time.get_ticks_usec()
		if file.get_error()!=OK:
			failed=true
			push_error("Acceptance frame trace write failed; no complete footer will be emitted.")
	func _exit_tree():
		if file==null:return
		_flush()
		if not failed:
			var footer:=PackedStringArray(["end",str(sequence)])
			footer.resize(34)
			file.store_csv_line(footer)
			file.flush()
		file.close()

func _initialize():
	call_deferred("_start")

func _fail(message:String):
	push_error("Acceptance frame trace: "+message)
	quit(2)

func _start():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--qa-profile" or args[2]!="--trace":
		_fail("Expected --qa-profile <absolute isolated user directory> --trace <absolute new .csv>.")
		return
	var expected:=args[1].replace("\\","/").simplify_path().trim_suffix("/")
	var actual:=OS.get_user_data_dir().replace("\\","/").simplify_path().trim_suffix("/")
	if not expected.is_absolute_path() or actual!=expected or "deep-shift-acceptance-qa" not in actual.to_lower().split("/") or not FileAccess.file_exists("user://acceptance-profile.marker") or FileAccess.get_file_as_string("user://acceptance-profile.marker").strip_edges()!=MARKER:
		_fail("Isolated QA profile could not be verified. No game scene started.")
		return
	var output:=args[3].replace("\\","/").simplify_path()
	var project:=ProjectSettings.globalize_path("res://").replace("\\","/").simplify_path().trim_suffix("/")
	# On a case-insensitive filesystem, comparisons must not be bypassable
	# with case variants. Keep the trace apart from any game/project data.
	if not output.is_absolute_path() or output.contains("://") or output.get_extension().to_lower()!="csv" or output.to_lower().begins_with(actual.to_lower()+"/") or output.to_lower().begins_with(project.to_lower()+"/") or FileAccess.file_exists(output) or DirAccess.dir_exists_absolute(output):
		_fail("Trace must be a new absolute .csv outside the verified user and project directories.")
		return
	var file:=FileAccess.open(output,FileAccess.WRITE)
	if file==null:
		_fail("Could not open the new trace file.")
		return
	file.store_csv_line(PackedStringArray(HEADER));file.flush()
	if file.get_error()!=OK:
		file.close();_fail("Could not write trace header.")
		return
	var game=Game.instantiate()
	root.add_child(game)
	var observer:=Observer.new()
	observer.game=game;observer.file=file
	observer.process_priority=9999
	root.add_child(observer)
	print("ACCEPTANCE_TRACE_STARTED (passive; no screenshot or performance verdict)")
