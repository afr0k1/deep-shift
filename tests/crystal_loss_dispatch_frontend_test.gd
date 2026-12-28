extends "res://tests/m09_independent_freight_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim;var src:=Vector2i(11,13);var j:=ix("small_truck")
	assert(g.current_id=="m09" and j>=0 and not g._threat_notices.has("crystal_loss"))
	if "resume" in a:
		assert(not g._available_dispatch_kinds().has("crystal_loss") and not s.finished and s.crystals==0)
		var t:int=s.elapsed_ticks;g._process(0.);assert(s.elapsed_ticks==t and not g._available_dispatch_kinds().has("crystal_loss"))
		print("M09_PRIOR_CRYSTAL_LOSS_NOT_REPLAYED_ON_CONTINUE");quit();return
	var bank:= "bank" in a
	if bank:
		assert(s.crystals==0 and s.workers[j].cargo_units==["crystal"] and s.ice_watches_crystal(src)==false)
		clock_until("crate is really banked; good receipt is not a loss",func():return s.crystals==1,45.)
		assert(not g._threat_notices.has("crystal_loss") and s.delivered_crystals==4)
		await point_lake(Vector2i(17,14),KEY_1)
		clock_until("real stock debit occurs without a loose pickup",func():return s.crystals==0,75.)
		assert(s.monsters[0].cell==s.base and s.message.contains("из запасов"))
	else:
		assert(s.crystals==0 and s.ice_watches_crystal(src) and s.piles[src].crystal==1 and not s.auto_collect)
		clock_until("real field debit when idle truck lets the gem go",func():return not s.piles.has(src),8.)
		assert(s.crystals==0 and s.delivered_crystals==3 and s.message.contains("лежавший кристалл"))
	if "before" in a:
		assert(not g._threat_notices.has("crystal_loss") and not g._available_dispatch_kinds().has("crystal_loss"))
		print("M09_OLD_CRYSTAL_LOSS_ONLY_TRANSIENT ",["stock" if bank else "floor",s.message,s.crystals,s.delivered_crystals,g._available_dispatch_kinds()]);quit();return
	var point:Vector2i=s.base if bank else src
	assert(g._threat_notices.crystal_loss.count==1 and g._notice_site("crystal_loss")==point)
	var others:Array=g._available_dispatch_kinds().duplicate();others.erase("crystal_loss")
	var snapshot:=[s.workers.duplicate(true),s.piles.duplicate(true),s.monsters.duplicate(true),s.crystals,s.delivered_crystals,s.elapsed_ticks,s.revealed.duplicate()]
	# Move the camera away before opening. Only the dedicated Go To may move it.
	g.world.focus_cell(Vector2i(12,3),9.,.7);g.world.render(s,0.)
	var camera:Transform3D=g.world.cam.global_transform
	var panel:Panel=g.hud._rescue_notice_panel;var detail:Label=g.hud._rescue_notice_detail
	input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	for i in 12:
		if g._rescue_notice_kind=="crystal_loss":break
		assert(g.hud._rescue_notice_next.is_visible_in_tree());input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="crystal_loss" and panel.is_visible_in_tree() and g.world.cam.global_transform==camera)
	assert(detail.text.contains("из запасов") if bank else detail.text.contains("с пола"))
	assert(detail.text.contains("на тот момент: 0") if bank else detail.text.contains("не изменился: 0"))
	if "layout" in a:
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var bounds:=panel.get_global_rect();var r:=detail.get_global_rect()
				assert(root.get_visible_rect().grow(.7).encloses(bounds) and bounds.grow(.7).encloses(r))
				assert(detail.get_line_count()==detail.get_visible_line_count(),str([size,scale_type,r,detail.get_line_count(),detail.get_visible_line_count()]))
				for b:Button in [g.hud._rescue_notice_focus,g.hud._rescue_notice_close,g.hud._rescue_notice_next]:
					if b.is_visible_in_tree():assert(bounds.grow(.7).encloses(b.get_global_rect()) and not r.intersects(b.get_global_rect()),str([size,b.text,r,b.get_global_rect()]))
		print("M09_CRYSTAL_LOSS_RADIO_18_LAYOUTS ",bank)
	key(KEY_SPACE);assert(g.paused and not g.pause_menu.visible)
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame
	assert((g.world.center+g.world.pan).distance_to(Vector3(point.x,.45,point.y))<.01)
	input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._available_dispatch_kinds().has("crystal_loss") and g._available_dispatch_kinds()==others)
	key(KEY_SPACE);assert(not g.paused and snapshot==[s.workers,s.piles,s.monsters,s.crystals,s.delivered_crystals,s.elapsed_ticks,s.revealed])
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M09_CRYSTAL_LOSS_RADIO_GO_TO_READ_NO_SIDE_EFFECTS ",["bank" if bank else "floor",point,s.crystals,s.delivered_crystals,others]);quit()
