extends SceneTree
const C=preload("res://missions/campaign.gd")
# Independent, explicit expected outcomes along two legal paths and a third
# sibling. Rows are DATA/eligibility checks, not 25 human playthroughs.
const FIRST:=[1,2,4,7,9,10,13,15,17,18,20,23,25]
const OTHER:=[1,3,6,8,9,11,12,14,16,17,19,20,22,21,24,23,25]
const EXPECT:={1:[2,3],2:[4,5,6],3:[4,5,6],4:[7,8],5:[7,8],6:[7,8],7:[9],8:[9],9:[10,11],10:[12,13,14],11:[12,13,14],12:[],13:[15,16],14:[15,16],15:[17],16:[17],17:[18,19],18:[20],19:[20],20:[21,22,23,24],21:[],22:[],23:[25],24:[],25:[]}
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(1280,720)
	var menu=preload("res://game/campaign_menu.gd").new();root.add_child(menu);await process_frame
	var seen:Dictionary={};var checks:=0
	for path in [FIRST,OTHER,[1,3,5]]:
		var before:Array=[]
		for n in path:
			var id:String="m%02d"%n;assert(C.entry(id,before).unlocked and not before.has(id))
			var expected:Array=EXPECT[n].map(func(i):return "m%02d"%i);var preserve:=before.duplicate()
			assert(C.opened_by_victory(before,id)==expected and before==preserve,id);before.append(id)
			assert(C.opened_by_victory(before,id).is_empty())
			if not seen.has(n):
				menu.show_campaign(C.catalog(before),before.duplicate(),[],"mission",expected)
				await process_frame
				for i in 25:assert(("Новая" in menu._rows[i].text)==expected.has("m%02d"%(i+1)))
				if not expected.is_empty():assert(menu._rows.find(root.gui_get_focus_owner())==int(str(expected[0]).substr(1))-1)
				menu._map();await process_frame
				for i in 25:assert(menu._rows[i].text.begins_with("+ ")==expected.has("m%02d"%(i+1)))
				checks+=1
			seen[n]=true
	assert(seen.size()==25 and C.opened_by_victory(["m01"],"t01").is_empty())
	assert(C.opened_by_victory(["m01","m02"],"m03").is_empty() and C.opened_by_victory(["m01","m03"],"m02").is_empty())
	menu.show_campaign(C.catalog(["m01"]),["m01"],[],"mission",["m25","m01","t04"])
	assert(menu._new_paths.is_empty() and not menu._rows.any(func(b):return "Новая" in b.text))
	assert(checks==25);print("CAMPAIGN_NEW_PATH_GRAPH_OK 25/25 legal stage outcomes; OR siblings, lessons, repetitions and final-only branch");quit()
