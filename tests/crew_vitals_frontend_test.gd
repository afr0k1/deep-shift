extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const HAZARD:=Vector2i(6,7)
var g

func _initialize():call_deferred("go")

func go():
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m05");g.set_process(false)
	var button:Button=g.hud._crew_vitals_button
	assert(button.visible and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	var home:Vector2i=g.sim.workers[0].cell
	g.world.focus_cell(home,6.5)
	key(KEY_U);refresh()
	var plate:=vitals(0)
	assert(plate.visible and button.button_pressed)
	var fill:=plate.get_node("Shield/Charge") as MeshInstance3D
	assert(fill.material_override.albedo_color==Color("9befac") and is_equal_approx(fill.scale.x,.30))
	key(KEY_F3);refresh()
	assert(g.world._crew_vitals.is_empty())
	key(KEY_F1);refresh()
	assert(g.world.crew_vitals_enabled and not g.world._crew_vitals.is_empty())
	assert(g._save_current_mission())
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	refresh()
	assert(g.world.visible and g.sim.worker_shield(0)==100 and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	key(KEY_U)
	g.sim.workers[0].shield=50
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0)
	g.world.ground_command.emit(HAZARD)
	assert(until(func():return g.sim.workers[0].cell==HAZARD,9.0))
	assert(until(func():return g.sim.worker_shield(0)==25,16.0))
	g.world.focus_cell(HAZARD,6.5)
	refresh();plate=vitals(0);fill=plate.get_node("Shield/Charge")
	assert(fill.material_override.albedo_color==Color("ff6c66") and is_equal_approx(fill.scale.x,.075))
	await capture("щит",HAZARD,Vector3(-3.3,4.35,2.1))
	g.sim.revealed.erase(HAZARD)
	refresh()
	assert(not vitals(0).visible)

	g.menu.mission_selected.emit("m16")
	key(KEY_U)
	var at:Vector2i=g.sim.workers[0].cell
	g.world.focus_cell(at,6.5);refresh()
	assert(parts(vitals(0))==3)
	assert(until(func():return float(g.sim.workers[0].get("nutrition",1.0))<.65,77.0))
	refresh()
	assert(parts(vitals(0))==2)
	var plant:=Vector2i(2,8)
	var support:=Vector2i(2,7)
	act("power_station",plant);act("dig",plant);g.hud.energy_requested.emit()
	assert(until(func():return g.sim.structures[plant].powered,10.))
	act("support_station",support);g.hud.select_mode("dig");g.world.miner_pressed.emit(0)
	assert(g.hud._food_action.visible and not g.hud._food_action.disabled)
	g.hud._food_action.pressed.emit()
	assert(until(func():return g.sim.workers[0].nutrition>=.995,10.))
	at=g.sim.workers[0].cell
	g.world.focus_cell(at,6.5);refresh()
	assert(parts(vitals(0))==3 and not vitals(0).get_node("Shield").visible)
	await capture("еда",at,Vector3(3.0,4.0,-2.1))
	_click(button);refresh()
	assert(g.world._crew_vitals.is_empty() and not button.button_pressed)
	g.menu.mission_selected.emit("m02")
	assert(button.visible and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	print("CREW_VITALS_OK green and red from real wall fall, fog and first-person guards, off on Continue, actual food drain and meal, real HUD toggle")
	quit()

func vitals(i:int)->Node3D:return g.world._crew_vitals.get(i) as Node3D
func parts(plate:Node3D)->int:
	var count:=0
	for i in 3: count+=int(plate.get_node("Food/Piece%d"%i).visible)
	return count

func refresh():
	g.world.render(g.sim,.05)
	g._sync_structure_inspection();g.hud.render(g.sim)

func key(code:Key):
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.pressed=pressed
		root.push_input(event,true)

func _click(button:Button):
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=button.get_global_rect().get_center()
		event.global_position=event.position
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		root.push_input(event,true)

func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()

func capture(suffix:String,cell:Vector2i,offset:Vector3):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var target:=Vector3(cell.x,.42,cell.y)
	g.world.cam.position=target+offset;g.world.cam.look_at(target)
	g.world.refresh_cutaway();g.world._sync_crew_vitals(g.sim)
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-"+suffix+".png")==OK)
