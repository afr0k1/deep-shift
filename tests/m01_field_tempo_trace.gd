extends "support/screen_player.gd"
# Observe the unmodified normal renderer clock; no manual stepping, fast-forward,
# predetermined AI moves, save injection or debug camera.
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0)
	assert(g.current_id=="m01" and g.speed==1. and g.is_processing() and Engine.time_scale==1.)
	var f:=FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE)
	f.store_line("frame,wall_us,tick,actor,state,cargo,x,z,target_x,target_z,progress,underfoot,nexttile,kind")
	print("ENGINE ",Engine.time_scale," speed ",g.speed," base ",g.BASE_GAME_PACE)
	var start:=Time.get_ticks_usec();var n:=0;var opened:=false;var discovery:=-1
	cell(Vector2i(4,4),KEY_1)
	var centre:=InputEventMouseMotion.new();centre.position=Vector2(root.size)*.5;root.push_input(centre,true)
	while Time.get_ticks_usec()-start<55000000:
		await process_frame
		var micros:=Time.get_ticks_usec()-start
		for i in g.sim.workers.size():
			var w:Dictionary=g.sim.workers[i];var pos:Vector2=w.pos;var next:Vector2i=w.path.front() if not w.path.is_empty() else w.cell
			var a:String="road" if g.sim.roads.has(w.cell) else str(g.sim.cells.get(w.cell,"none"))
			var b:String="road" if g.sim.roads.has(next) else str(g.sim.cells.get(next,"none"))
			f.store_csv_line(PackedStringArray([str(n),str(micros),str(g.sim.elapsed_ticks),str(i),str(w.state),str(w.cargo),"%.6f"%pos.x,"%.6f"%pos.y,str(w.target.x),str(w.target.y),"%.6f"%w.progress,a,b,str(g.sim.cells.get(w.target,"none"))]))
		if discovery<0 and g.sim.revealed.has(g.sim.base):discovery=g.sim.elapsed_ticks
		if not opened and discovery>=0 and g.sim.elapsed_ticks>discovery+18:
			opened=true
			for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3)]:cell(c,KEY_1)
		n+=1
	f.close();print("TRACE_DONE frames=",n," ticks=",g.sim.elapsed_ticks," collected=",g.sim.delivered_crystals," wall_us=",Time.get_ticks_usec()-start);quit()
