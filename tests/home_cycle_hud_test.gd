extends SceneTree
const Hud=preload("res://game/mine_hud.gd")
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
func _initialize():call_deferred("go")
func click(button:Button):
	var point:=button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new();motion.position=point;root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
	await process_frame
func go():
	var hud=Hud.new();root.add_child(hud);await process_frame
	var sim=Sim.new();sim.load_mission(Campaign.mission("m11"))
	hud.configure("Тест","Цель");hud.show();hud.render(sim)
	var captured:Array=[]
	hud.view_requested.connect(func(mode):captured.append(mode))
	var count=0
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["compact","auto","large"]:
			hud.set_ui_scale(mode);hud.render(sim);await process_frame
			var button:Button=hud._home_cycle_button
			var rect:=button.get_global_rect()
			assert(button.is_visible_in_tree() and not button.disabled)
			assert(hud._steering.get_global_rect().encloses(rect) and root.get_visible_rect().encloses(rect))
			for node in hud._steering.get_children():
				if node!=button and node is Button:assert(not rect.intersects(node.get_global_rect()),str([size,mode,rect,node.get_global_rect()]))
			assert(not rect.intersects(hud._rail.get_global_rect()) and not rect.intersects(hud._head.get_global_rect()) and not rect.intersects(hud._crew_vitals_button.get_global_rect()))
			assert(button.accessibility_name.contains("Home"))
			assert(button.tooltip_text.contains("Home") and button.tooltip_text.contains("экипаж"))
			assert(hud.blocks_crew_pointer(rect.get_center()))
			await click(button)
			count+=1
			assert(captured.size()==count and captured[-1]=="home_cycle")
	hud.hide();assert(not hud._home_cycle_button.is_visible_in_tree())
	print("HOME_UI_OK ",count,"/18 click, layout, glyph, tooltip, field visibility");quit()
