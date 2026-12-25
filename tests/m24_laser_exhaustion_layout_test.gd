extends "res://tests/m24_empty_large_cutter.gd"
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	if not check(g.current_id=="m24" and g.sim.discharged_crystals==6 and g.sim.oxygen_remaining>=0,"actual cold 6 depleted in M24, with oxygen"):return
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g._process(0.);await process_frame
			var h=g.hud
			var r:Rect2=h._discharged.get_global_rect()
			if not check(h._discharged.visible and h._discharged.text=="Разряж. 6" and h._oxygen.visible and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(r),"actual depleted count visible"):return
			for c in [h._delivery_readout,h._oxygen,h._resources,h._ore_readout]:
				if c.visible and not check(not r.intersects(c.get_global_rect()),"readout overlap "+str(size)+density+str(c.text)):return
			print("LASER_DEPLETED_LAYOUT ",size," ",density," ",r)
	print("LASER_DEPLETED_LAYOUT_12_OK actual cold six discharged")
	quit()
