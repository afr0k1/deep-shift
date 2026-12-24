extends SceneTree
## A real M01 delivery: inspect the stream actually selected by the SFX router.
const Game=preload("res://game/main.tscn")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.menu.mission_selected.emit("m01")
	var b:Vector2i=g.sim.base;g.world.focus_cell(b,5.0,.5)
	var seen:Dictionary={}
	g.world.miner_footfall.connect(func(cell,material):
		var target:String=""
		if cell==b and material=="road":target="road"
		elif cell!=b and g.sim.cells.get(cell)=="floor" and material=="ground":target="ground"
		if target.is_empty() or not g.world._revealed(g.sim,cell):return
		if DisplayServer.get_name()=="headless":
			seen[target]=true;return
		var cue:="boot_"+target+("" if g._step_pitch==0 else "_%d"%g._step_pitch)
		for v in g._step_voices:
			if v.playing and v.bus==g.SFX_BUS and v.stream==g._sound_bank.get_stream(cue):
				seen[target]=v.stream.resource_path)
	g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,4))
	var ordered:=false
	for _i in 5500:
		g.sim.advance(1./30.);g._update_fog()
		if not ordered and g.sim.cells.get(Vector2i(4,4)) in ["floor","rubble"]:
			g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,7));ordered=true
		g.world.render(g.sim,1./30.)
		if g.sim.delivered_crystals>0:break
	var outside:=Vector3(b.x,.01,b.y+.36)
	assert(g.sim.delivered_crystals>0 and not g.sim.roads.has(b))
	assert(not g.world._sole_on_tool_store_deck(g.sim,outside))
	assert(not g.world._sole_on_tool_store_deck(g.sim,Vector3(b.x+.55,.255,b.y+.36)))
	assert(seen.has("road") and seen.has("ground"),str(seen))
	print("M01_STORE_DECK_AUDIO_OK ",DisplayServer.get_name()," ",seen)
	g.free();quit()
