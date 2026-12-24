extends "support/screen_player.gd"
# Real keyboard/mouse actions; assert visual invalidation, not a CPU threshold.
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=["m01"];g.menu.mission_selected.emit("m02")
	g.set_process(false);g._process(0.)
	var relayouts=[0];var events=[]
	g.hud.layout_changed.connect(func(_x):relayouts[0]+=1)
	g.hud.mode_selected.connect(func(m):events.append(m))
	key(KEY_1)
	var dig:Button=g.hud._tools.dig[0];var collect:Button=g.hud._tools.collect[0]
	var selected=dig.get_theme_stylebox("normal");var plain=collect.get_theme_stylebox("normal")
	assert(selected!=plain and collect.is_visible_in_tree() and not collect.disabled)
	relayouts[0]=0;events.clear()
	input_click(collect.get_global_rect().get_center());key(KEY_G);key(KEY_1)
	assert(events==["collect","collect","dig"] and relayouts[0]==0 and g.mode=="dig")
	assert(dig.get_theme_stylebox("normal")==selected and collect.get_theme_stylebox("normal")==plain)
	key(KEY_2)
	assert(g.mode=="road" and relayouts[0]>0 and not dig.is_visible_in_tree() and g.hud._tools.road[0].is_visible_in_tree())
	key(KEY_1)
	assert(dig.is_visible_in_tree() and dig.get_theme_stylebox("normal")==selected and g.hud._tool_hint_text.contains("ЛКМ"))
	print("TOOL_RAIL_INPUT_OK redundant layouts=0, callbacks=",events," pages=",relayouts[0]);quit()
