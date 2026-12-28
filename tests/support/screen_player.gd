extends SceneTree
# Shared driver for real, ordinary-sized game view input in campaign/playability tests.
# It locates a visible pixel; all changes to play state still go through keyboard/mouse.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g
var frame:=0
var diary:Array=[]
var captures:=false
func _initialize():call_deferred("go")
func observe_step(_phase:String, _frames:int):pass
func input_click(p:Vector2):
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;root.push_input(e,true)
func click_worker_pixel(i:int)->bool:
	key(KEY_1)
	var m:Node3D=g.world.miners[i]
	for view in 10:
		g.world.render(g.sim,0.)
		var center:Vector2=g.world.cam.unproject_position(m.global_position+Vector3.UP*.38)
		for y in range(-24,25,2):
			for x in range(-20,21,2):
				var at:=center+Vector2(x,y)
				if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(at):continue
				g.world._pick(at)
				if g.world._pick_miner(at,g.world._pick_distance_sq)==i:
					input_click(at)
					if g._selected_miner==i:return true
		key(KEY_Q)
	return false
func screen_cell(c:Vector2i)->Vector2:
	for lift in [1.50,.9,.45,.2,.04]:
		for z in [0.,.26,-.26]:
			for x in [0.,.26,-.26]:
				var p:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
				if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(p):continue
				if g.world._pick(p)!=c:continue
				if g.world._pick_miner(p,g.world._pick_distance_sq)>=0:continue
				return p
	return Vector2.INF
func cell(c:Vector2i,code:Key):
	key(code)
	var at:=screen_cell(c)
	# A player can rotate away from an occlusion with ordinary Q; never write camera transforms.
	for j in 12:
		if at.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(c)
	assert(at.is_finite(),"No visible target at "+str(c))
	var last:=[false]
	var watch:=func(clicked):last[0]=clicked==c
	g.world.tile_pressed.connect(watch)
	input_click(at)
	g.world.tile_pressed.disconnect(watch)
	print("CELL ",c," at ",at," mode ",g.mode," confirmed ",last," status ",g.sim.message)
	assert(last[0],"screen click did not reach actual target; HUD occlusion? "+str(c))
func clock_until(phase:String,done:Callable,seconds:float):
	var begin:=frame
	while frame-begin<ceili(seconds*30):
		if done.call():break
		g._process(1./30.);frame+=1
		observe_step(phase,frame-begin)
		if g.sim.failed:break
	print("PHASE ",phase," reached=",done.call()," t=",frame/30.," status=",g.sim.message," objective=",g.hud._objective.text)
	if not done.call():
		push_error("Stage failed: "+phase);quit(1);return
	diary.append([phase,frame,g.sim.ore,g.sim.crystals])
func shot(title:String):
	if not captures:return
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]+"/"+title+".png")
func launch_row(i:int,fresh:bool=false):
	if g.menu._page != "mission":
		var campaign_button:Button
		for node in g.menu._content.get_children():
			if node is Button and node.text=="Кампания":campaign_button=node
		assert(campaign_button != null)
		input_click(campaign_button.get_global_rect().get_center());await process_frame
	for step in g.menu._rows.size():
		var current: int = g.menu._rows.find(root.gui_get_focus_owner())
		if current < 0 or current == i:break
		key(KEY_DOWN if current < i else KEY_UP);await process_frame
	input_click(g.menu._rows[i].get_global_rect().get_center());await process_frame
	var launch:Button=g.menu._rows[i].get_node(g.menu._rows[i].focus_neighbor_right)
	if fresh and launch.text=="Продолжить":
		# The row's primary action resumes its own checkpoint. For a test
		# explicitly requesting a fresh game, use the adjacent real button.
		launch=launch.get_node(launch.focus_neighbor_right)
		assert(launch.text=="Начать заново")
	assert(not launch.disabled);input_click(launch.get_global_rect().get_center());await process_frame
