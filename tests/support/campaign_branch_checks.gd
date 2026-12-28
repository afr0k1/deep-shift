extends RefCounted
static func verify(tree,g,ids:Array,layouts:bool):
	var h=g.hud;var titles:Array=ids.map(func(id):return tree.Campaign.entry(id,g.completed).title)
	assert(h._report_menu.text=="Новые вылазки: %d"%ids.size() and titles.all(func(t):return t in h._report_menu.tooltip_text))
	var b:Button=h._report_menu
	if layouts:
		tree.root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			tree.root.size=size;await tree.process_frame
			for scale_type in ["compact","auto","large"]:
				h.set_ui_scale(scale_type);await tree.process_frame;g._process(0.)
				var pane:Rect2=h._victory.get_global_rect();var font:Font=b.get_theme_font("font")
				assert(tree.root.get_visible_rect().encloses(pane) and pane.encloses(b.get_global_rect()) and not b.get_global_rect().intersects(h._report_replay.get_global_rect()))
				assert(font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x+10.<=b.size.x)
		tree.root.size=Vector2i(1280,720);h.set_ui_scale("auto");await tree.process_frame
	tree.input_click(b.get_global_rect().get_center());await tree.process_frame;await tree.process_frame
	assert(g.menu._page=="mission" and g.menu._rows.find(tree.root.gui_get_focus_owner())==int(str(ids[0]).substr(1))-1)
	for i in 25:
		var id:="m%02d"%(i+1);assert(("Новая" in g.menu._rows[i].text)==ids.has(id))
	var map:Button
	for b0 in g.menu._content.get_children():
		if b0 is Button and b0.text=="Карта":map=b0
	assert(map!=null);tree.input_click(map.get_global_rect().get_center());await tree.process_frame;await tree.process_frame
	assert(g.menu._page=="map" and g.menu._rows.find(tree.root.gui_get_focus_owner())==int(str(ids[0]).substr(1))-1)
	for i in 25:
		var id:="m%02d"%(i+1);assert(g.menu._rows[i].text.begins_with("+ ")==ids.has(id))
		if ids.has(id):assert(g.menu._rows[i].tooltip_text.contains("только что открыто"))
	print("CAMPAIGN_RECENT_BRANCH_MENU_MAP_OK ",ids," 18 layouts=",layouts)
