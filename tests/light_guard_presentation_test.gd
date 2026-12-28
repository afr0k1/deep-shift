extends SceneTree
# Presentation-only fixture: worker card and transient scene geometry.
# The actual tool pickup, alert and creature response are exercised by
# m25_light_guard_frontend_test rather than fabricated here.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g
var pressed:=0
func _initialize():call_deferred("go")

func inspect(tools:Array,pending:String,spent:bool,slots:int=3)->void:
	var h=g.hud
	h.set_miner_inspection(0,tools,pending)
	h.set_light_guard_inspection(true,spent)
	h.set_belt_inspection(slots,slots<5,false)
	h.set_freezer_available(true);h.set_pusher_available(true)
	h.set_spanner_available(false);h.set_sonic_available(false)
	h.set_food_inspection(.4,"ready")
	h.set_miner_evacuation_inspection(true,true)
	h.set_personal_courses({"driver":"ready","engineer":"learned","geologist":"ready"})
	h.set_miner_shield_inspection(true,87)

func verify(text:String,disabled:bool)->void:
	var h=g.hud;var light:Button=h._miner_buttons["light_guard"][0]
	assert(light.is_visible_in_tree() and light.text==text and light.disabled==disabled)
	assert(light.size.x>=light.get_combined_minimum_size().x and light.size.y>=light.get_combined_minimum_size().y)
	var box:Rect2=light.get_global_rect()
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(box))
	assert(h._miner_dock.get_global_rect().encloses(box))
	for item in h._miner_buttons.values():
		var other:Button=item[0]
		if other!=light and other.is_visible_in_tree():assert(not box.intersects(other.get_global_rect()),str(other.text))
	for other in [h._food_action,h._food_label,h._food_gauge,h._belt_action,h._course_action,h._miner_evacuation,h._miner_drop,h._miner_shield_label,h._miner_shield_bar]:
		if other.is_visible_in_tree():assert(not box.intersects(other.get_global_rect()),str(other.name))
	assert(h.blocks_crew_pointer(box.get_center()))

func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m25");g.set_process(false);g._process(0.)
	assert(g.sim.light_guard_available())
	var h=g.hud
	h.miner_tool_requested.connect(func(id:String):if id=="light_guard":pressed+=1)
	var count:=0
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			h.set_ui_scale(density);await process_frame
			inspect(["drill"],"",false);verify("Взять световой луч",false)
			assert(h._miner_buttons["light_guard"][0].tooltip_text.contains("ЭК не расходуются"))
			inspect(["drill"],"light_guard",false);verify("В пути",true)
			inspect(["drill","light_guard"],"",false);verify("Световой луч · 1/1",true)
			inspect(["drill","light_guard"],"",true);verify("Луч: израсходован (0/1)",true)
			inspect(["drill","hammer"],"",false,2);verify("Взять световой луч",true)
			assert(h._miner_buttons["light_guard"][0].tooltip_text.contains("Нет свободного места"))
			count+=1
	inspect(["drill"],"",false)
	var light:Button=h._miner_buttons["light_guard"][0]
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=light.get_global_rect().get_center();e.pressed=down
		root.push_input(e,true)
	await process_frame
	assert(pressed==1)
	h.set_light_guard_inspection(false,false)
	assert(not light.visible)
	# Presentation-only sample event: no monster actor model exists at this
	# index. The reused effect must still be visible at the authorized tile
	# and expire/clear without relying on a live target.
	var s=g.sim
	var w:Dictionary=s.workers[0]
	w.tools=["drill","light_guard"]
	w.light_guard_spent=true
	var at:Vector2i=w.cell
	var clock:float=s.elapsed_active_seconds()
	assert(s.revealed.has(at))
	g.world.render(s,0.0)
	g.world.announce_light_guard_pulse(0,999,at,clock)
	g.world._sync_freezer_pulses(s)
	assert(g.world._freezer_pulses.has(999))
	var grip=g.world.miners[0].get_node("Suit/ArmRight/GripRight")
	assert(grip.get_node_or_null("LightGuardTool")!=null)
	assert(is_instance_valid(g.world._freezer_pulses[999].node))
	s.elapsed_ticks+=30
	g.world._sync_freezer_pulses(s)
	assert(not g.world._freezer_pulses.has(999))
	print("LIGHT_GUARD_PRESENTATION_OK ",count," layouts x5 card states, real click, hidden legacy, token and expiring no-actor VFX fixture")
	quit()
