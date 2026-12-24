extends "support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);captures=true
	g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);g.set_process(false);g._process(0.)
	var c:=Vector2i(4,7)
	var hidden:int=0
	for p in g.sim.cells:
		if g.sim.cells[p] in ["crystal","ore"] and not g.sim.revealed.has(p):
			assert(g.world._visible_kind(g.sim,p)=="fog")
			hidden+=1
	assert(hidden>0);print("HIDDEN mineral positions concealed ",hidden)
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(not g.sim.auto_collect)
	cell(Vector2i(4,4),KEY_1)
	clock_until("opening",func():return g.sim.cells[Vector2i(4,4)] in ["rubble","floor"],50.)
	assert(g.sim.revealed.has(c) and g.sim.cells[c]=="crystal")
	await shot("m01-intact");cell(c,KEY_1)
	clock_until("actual drill",func():return g.sim.workers.any(func(w):return w.state=="digging" and w.target==c),40.)
	await shot("m01-bore")
	clock_until("crystal down",func():return int(g.sim.piles.get(c,{}).get("crystal",0))>0,45.)
	assert(g.sim.cells[c] in ["rubble","floor"] and g.sim.delivered_crystals==0)
	print("MATERIAL_RELEASE tile=",g.sim.cells[c]," pile=",g.sim.piles[c])
	await shot("m01-mineral-on-ground")
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(g.sim.auto_collect)
	clock_until("delivery",func():return g.sim.delivered_crystals>=1,65.)
	if g.sim.cells[c]=="rubble":
		cell(c,KEY_1)
		clock_until("shovel mine floor",func():return g.sim.cells[c]=="floor",65.)
	assert(g.sim.cells[c]=="floor" and not g.sim.piles.has(c))
	await shot("m01-cleared-floor")
	print("FIELD_SEAM_OK material picked up and delivered and source floor clear")
	quit()
