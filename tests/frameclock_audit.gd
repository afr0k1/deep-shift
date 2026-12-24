extends "support/screen_player.gd"
# Observe the real engine loop, never call the game/simulation step manually.
class Meter extends Node:
	var sim
	var rows:Array=[]
	var tag:String=""
	func _process(delta):
		if not tag.is_empty():rows.append([tag,Time.get_ticks_usec(),delta,sim.elapsed_ticks,sim.workers[0].state,str(sim.workers[0].pos)])
var m:Meter
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);assert(g.current_id=="m01" and g.speed==1. and g.is_processing())
	m=Meter.new();m.sim=g.sim;m.process_priority=9999;root.add_child(m)
	var motion:=InputEventMouseMotion.new();motion.position=Vector2(root.size)*.5
	cell(Vector2i(4,4),KEY_1);root.push_input(motion,true)
	print("CLOCK_CONFIG physicshz=",Engine.physics_ticks_per_second," maxsteps=",Engine.max_physics_steps_per_frame," time_scale=",Engine.time_scale," base=",g.BASE_GAME_PACE)
	for hz in [30,60,15,10,5,30]:
		Engine.max_fps=hz
		for i in 5:await process_frame
		m.tag="hz%d%s"%[hz,"-recover" if hz==30 and g.sim.elapsed_ticks>150 else ""]
		var until:=Time.get_ticks_usec()+5000000
		while Time.get_ticks_usec()<until:await process_frame
		m.tag=""
	m.tag="active-stall";for i in 4:await process_frame
	OS.delay_msec(1250);for i in 10:await process_frame
	m.tag=""
	key(KEY_ESCAPE);await process_frame;assert(g.pause_menu.visible and g.paused);await process_frame
	m.tag="paused-stall";for i in 4:await process_frame
	OS.delay_msec(1250);for i in 10:await process_frame
	m.tag="";key(KEY_ESCAPE);await process_frame;assert(not g.paused and not g.pause_menu.visible)
	m.tag="resume";for i in 20:await process_frame
	m.tag=""
	var f:=FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE)
	f.store_line("stage,us,delta,tick,state,pos")
	for r in m.rows:f.store_csv_line(PackedStringArray([r[0],str(r[1]),str(r[2]),str(r[3]),r[4],r[5]]))
	f.close();print("CLOCK_TRACE_OK samples=",m.rows.size()," dug=",g.sim.revealed.has(g.sim.base));quit()
