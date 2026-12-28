extends "res://tests/m21_empty_tunnel.gd"
# From the authentic independent paid Pilot in the late M21 campaign route.
const ORIGIN:=Vector2i(7,11)
const SHORE:=Vector2i(7,14)
const FOG:=Vector2i(14,8)
func flat(i:int)->Vector2:
	var n:Node3D=g.world.fleets[i];return Vector2(n.global_position.x,n.global_position.z)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim
	var n:int=s.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("pilot",false) and w.get("vehicle_paid_crystals",0)==3)
	assert(g.current_id=="m21" and n>=0 and s.cells[ORIGIN]=="lava" and not s.revealed.has(FOG))
	var w:Dictionary=s.workers[n];var saved:=Save.read_slot()
	assert(saved.state.workers[n]==w and g.world.fleets[n].position.y>.45)
	if "capture" in a:
		assert(w.state=="idle" and w.cell==ORIGIN)
		assert(issue_move(n,SHORE))
		clock_until("paid Scout partway off the lava hover point",func():return w.state=="direct_move" and w.cell==ORIGIN and Vector2(w.pos).distance_to(Vector2(ORIGIN))>.32,3.)
		assert(w.path.front()==Vector2i(7,12) and not w.pos.is_equal_approx(Vector2(ORIGIN)) and not s.revealed.has(FOG))
		key(KEY_F5);assert(Save.read_slot().state.workers[n]==w)
		print("SCOUT_PARTIAL_EDGE_CAPTURE_OK real paid Pilot t",s.elapsed_ticks," pos ",w.pos," next ",w.path.front()," actual terrain ",s.cells[w.path.front()]);quit();return
	assert(w.state=="direct_move" and w.cell==ORIGIN)
	var p:Vector2=w.pos;var t:int=s.elapsed_ticks;var bank:int=s.crystals;var fog:Dictionary=s.revealed.duplicate();var model_pos:=flat(n)
	if "read" in a:
		assert(w.target==ORIGIN and w.path.front()==ORIGIN)
		# Save at an actual partial reverse, not a projected/new coordinate.
		clock_until("Scout physically returns along his own partly travelled edge",func():return w.state=="idle" and w.cell==ORIGIN,4.)
		assert(w.pos==Vector2(ORIGIN) and s.elapsed_ticks>t and s.revealed==fog and s.crystals==bank)
		assert(issue_move(n,SHORE));clock_until("fresh flight lands on already known dry bank",func():return w.cell==SHORE and w.state=="idle",15.)
		for j in 35:g._process(1./30.)
		assert(g.world.fleets[n].position.y<.2 and not s.revealed.has(FOG) and w.get("pilot",false) and w.get("vehicle_paid_crystals",0)==3)
		print("SCOUT_REVERSE_COLD_LAND_OK real turnaround, later lands on dry bank ",SHORE," retained pilot/payment");quit();return
	assert(w.target==SHORE)
	# Top-view picking must not use a hidden cell to alter this flight.
	radar_focus(w.cell);assert(select_tunnel(n));radar_focus(FOG)
	var seen:Array=[];var observe:=func(tile):seen.append(tile)
	g.world.ground_command.connect(observe)
	var fog_pointer:Vector2=g.world.cam.unproject_position(Vector3(FOG.x,1.0,FOG.y))
	assert(root.get_visible_rect().has_point(fog_pointer) and not g.world._is_crew_pointer_blocked(fog_pointer) and g.world._pick(fog_pointer)==Vector2i(-1,-1))
	right_click(fog_pointer);g._process(0.);g.world.ground_command.disconnect(observe)
	assert(seen.is_empty() and not s.revealed.has(FOG) and w==saved.state.workers[n] and s.elapsed_ticks==t)
	assert(issue_move(n,ORIGIN));g._process(0.)
	assert(s.elapsed_ticks==t and s.crystals==bank and s.revealed==fog and w.target==ORIGIN)
	print("SCOUT_REDIRECT_OBSERVED ",a," input sim ",p,"→",w.pos," scene ",model_pos,"→",flat(n)," next ",w.path)
	if "old" in a:
		assert(w.pos==Vector2(ORIGIN) and p.distance_to(w.pos)>.3 and flat(n).distance_to(model_pos)>.3)
		print("SCOUT_OLD_REDIRECT_SNAP_OK lost ",p.distance_to(w.pos)," tile at zero ticks while hovering over real lava");quit();return
	assert(w.pos==p and flat(n).is_equal_approx(model_pos) and w.path==[ORIGIN])
	key(KEY_F5);assert(Save.read_slot().state.workers[n]==w)
	print("SCOUT_REVERSE_F5_OK input preserved ",p," next real waypoint ",w.path," tick ",t," above lava")
	quit()
