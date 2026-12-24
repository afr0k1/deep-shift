extends "support/screen_player.gd"
# Read-only screen/geometry audit except for the actual scroll/save/reload UI actions.
func go():
	var args=OS.get_cmdline_user_args();var id:String=args[0];var dims=args[1].split("x");root.size=Vector2i(int(dims[0]),int(dims[1]))
	g=Game.instantiate();root.add_child(g);await process_frame
	if id=="t07":
		for b in g.menu._content.get_children():
			if b is Button and b.text=="Обучение":input_click(b.get_global_rect().get_center());break
		await process_frame
		for i in 6:key(KEY_DOWN);await process_frame
		var row:Button=g.menu._rows[6];input_click(row.get_global_rect().get_center());await process_frame
		input_click(row.get_node(row.focus_neighbor_right).get_global_rect().get_center())
	else:await launch_row(0 if id=="m01" else 1)
	await process_frame;assert(g.current_id==id);g.set_process(false);g._process(0.)
	var w=g.world;var cam:Camera3D=w.cam;var p:Vector3=w.miners[0].global_position
	var mp:Vector2=cam.unproject_position(p);var h:float=mp.distance_to(cam.unproject_position(p+Vector3.UP*.90))
	var e:float=mp.distance_to(cam.unproject_position(p+Vector3.RIGHT))
	var faces:Array=[]
	for c in g.sim.revealed:
		if g.sim.cells.get(c) not in ["wall","hard","hard_rock","crystal","ore","solid","loose","dirt","hardrock","seam","ore_seam","crystal_seam","reinforced"]:continue
		var hit=false
		for height in [.85,1.3,1.8,.4]:
			for dx in [0.,-.28,.28]:
				for dz in [0.,-.28,.28]:
					var at:Vector2=cam.unproject_position(Vector3(c.x+dx,height,c.y+dz))
					if not Rect2(Vector2(2,2),Vector2(root.size)-Vector2(4,4)).has_point(at) or g.hud.blocks_crew_pointer(at):continue
					if w._pick(at)==c and w._pick_miner(at,w._pick_distance_sq)<0:hit=true;break
				if hit:break
			if hit:break
		if hit:faces.append(str(c))
	faces.sort()
	var label:Label=g.hud._objective
	var text_h:int=label.get_theme_font_size("font_size")
	print("OPTICS ",id," ",root.size," worker90px=",h," tilewidthpx=",e," walls=",faces," revealed=",g.sim.revealed.size()," hudfontsize=",text_h," objectiveheight=",label.get_global_rect().size.y," currentlines=",label.get_line_count()," visiblelines=",label.get_visible_line_count()," screenfont=",text_h*label.get_global_transform_with_canvas().get_scale().y," pitch=",rad_to_deg(atan(w.top_camera_elevation))," zoom=",w.zoom)
	var path:String=args[-1]+"/"+id+"-"+args[1]
	await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(path+".png")
	g.hud.hide();g.radar.hide();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(path+"-world.png");g.hud.show()
	if id in ["t07","m01","m02"]:
		var initial_zoom:float=w.zoom
		if not args.has("baseline"):
			key(KEY_F5)
			var autop:Dictionary=preload("res://game/mission_save.gd").read_slot()
			assert(not autop.is_empty() and not autop.has("manual_zoom"))
		for i in 2:
			var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_WHEEL_UP;ev.pressed=true;ev.position=Vector2(root.size)*.51;root.push_input(ev,true)
		var prev:float=w.zoom;var known:int=g.sim.revealed.size();assert(prev>initial_zoom)
		key(KEY_ESCAPE);await process_frame;await process_frame
		input_click(g.pause_menu._save.get_global_rect().get_center())
		for b in g.pause_menu._buttons:
			if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
		await process_frame;input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		print("RELOAD ",root.size," prev=",prev," now=",w.zoom," fog ",known," -> ",g.sim.revealed.size())
		assert(known==g.sim.revealed.size())
		if not args.has("baseline"):
			assert(is_equal_approx(prev,w.zoom))
			var saved:Dictionary=preload("res://game/mission_save.gd").read_slot()
			assert(is_equal_approx(saved.manual_zoom,prev))
			for bad in [0.0,0.44,3.01,NAN,INF,-1.0,2,"1.2",Vector3.ONE]:
				var invalid:=saved.duplicate()
				invalid.manual_zoom=bad
				assert(preload("res://game/mission_save.gd")._prepare(invalid).is_empty())
			var legacy:=saved.duplicate()
			legacy.erase("manual_zoom")
			assert(not preload("res://game/mission_save.gd")._prepare(legacy).is_empty())
			key(KEY_F3);assert(w.view_mode=="eye");key(KEY_F5)
			var eye:Dictionary=preload("res://game/mission_save.gd").read_slot()
			assert(not eye.is_empty() and not eye.has("manual_zoom"))
			print("ZOOM_SLOT_OK ",id," ",root.size," automatic omitted; corrupt rejected; first-person omitted")
	g.queue_free();await process_frame;quit()
