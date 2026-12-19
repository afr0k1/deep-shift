extends SceneTree
# Original first mission; a real mined crystal must pass the real spider.
const Game=preload("res://game/main.tscn")
const Save=preload("res://game/mission_save.gd")
const SPIDER:=Vector2i(4,3)
const CRYSTAL:=Vector2i(4,7)
var g
var slips:=0
func _initialize()->void:call_deferred("go")
func go()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.menu.mission_selected.emit("m01");g.set_process(false)
	assert(g.sim.classic_spider_slip() and g.sim.spiders==[SPIDER])
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	for wall in [Vector2i(4,4),CRYSTAL]:
		g.hud.select_mode("dig");g.world.tile_pressed.emit(wall)
		assert(until(func():return g.sim.cells[wall] in ["floor","rubble"],55.))
	assert(g.sim.piles[CRYSTAL].crystal==1 and g.sim.spiders.has(SPIDER))
	var i:int=g.sim.workers.find_custom(func(w):return w.state=="idle" and w.cell.y>=4)
	assert(i==0)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.pile_command.emit(CRYSTAL)
	assert(until(func():return g.sim.workers[i].state=="hauling" and g.sim.workers[i].cargo=="crystal",30.))
	assert(until(func():return g.sim.workers[i].cell==Vector2i(4,4),30.))
	assert(g.sim.workers[i].cargo=="crystal" and g.sim.spiders.has(SPIDER))
	g._process(0.)
	assert(g.world.arachnids.size()==1)
	var spider:Node3D=g.world.arachnids[0]
	assert(spider.get_node("Leg0").get_child_count()==3)
	var before_pos:=spider.position
	var before_leg:Vector3=spider.get_node("Leg0").rotation
	g._open_pause_menu();g.world.render(g.sim,.05)
	assert(spider.position.is_equal_approx(before_pos) and spider.get_node("Leg0").rotation.is_equal_approx(before_leg))
	g._close_pause_menu()
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(SPIDER.x,.2,SPIDER.y+.4)
		g.world.cam.position=center+Vector3(.25,3.6,-2.5);g.world.cam.look_at(center);g.world.refresh_cutaway()
		g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	g.sim.creature_audio_event.connect(_event)
	var before:int=g.sim.crystals
	assert(until(func():return slips>0,15.))
	assert(slips==1 and g.sim.spiders.is_empty() and g.sim.workers[i].cargo=="" and g.sim.workers[i].state=="idle")
	assert(g.sim.piles[SPIDER].crystal==1 and not g.sim._paused_piles.has(SPIDER) and g.sim.crystals==before)
	assert(g.world._spider_slip_poses.has(i))
	g.sim.advance(.12);g._update_fog()
	for frame in 7:g.world.render(g.sim,.05)
	var suit:Node3D=g.world.miners[i].get_node("Suit")
	assert(suit.rotation.x< -.55,str(suit.rotation.x))
	assert(g.world.arachnids.is_empty())
	var pose:float=g.world._spider_slip_amount(i,g.sim.workers[i],g.sim.elapsed_active_seconds())
	g._open_pause_menu();g.world.render(g.sim,.06)
	assert(is_equal_approx(pose,g.world._spider_slip_amount(i,g.sim.workers[i],g.sim.elapsed_active_seconds())));g._close_pause_menu()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		g._process(0.)
		var center:=Vector3(SPIDER.x,.20,SPIDER.y)
		g.world.cam.position=center+Vector3(1.7,2.7,1.3);g.world.cam.look_at(center);g.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Slip.png"))==OK)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.SPIDER_SLIP_VERSION and slot.state.spiders.is_empty() and slot.state.piles[SPIDER].crystal==1 and slot.state.workers[i].stun>0)
	var bad:=slot.duplicate(true);bad.state.spiders=[SPIDER,SPIDER];assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.classic_spider_slip() and g.sim.spiders.is_empty() and g.world._spider_slip_poses.is_empty())
	assert(until(func():return g.sim.workers[i].stun<=0.,3.))
	g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.pile_command.emit(SPIDER)
	assert(until(func():return g.sim.crystals==before+1,30.))
	assert(slips==1 and g.sim.delivered_crystals==1 and not g.sim.piles.has(SPIDER))
	# Actual previous version mid-haul retains original stun and spider.
	var old_path:="res://tests/fixtures/pre_spider_slip_m01_v31.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_spider_slip() and g.sim.workers[i].cargo=="crystal" and g.sim.spiders.has(SPIDER))
		slips=0
		assert(until(func():return slips>0,30.))
		assert(g.sim.workers[i].cargo=="crystal" and g.sim.spiders.has(SPIDER) and g.sim.workers[i].stun>0.)
	print("SPIDER_REAL_SLIP_OK actual first mission, physical drop, single consumed spider, animation/pause, save/recollect, old v31")
	quit(0)
func _event(cue:String,_cell:Vector2i)->void:
	if cue=="spider_slip":slips+=1
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
