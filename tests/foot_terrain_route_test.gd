extends SceneTree
# Author-controlled initial valley, no mission timers, no edits after an order.
const Sim=preload("res://game/mine_sim.gd")
const Pace=preload("res://game/pc_tempo.gd")
const START=Vector2i(1,2)
const END=Vector2i(6,2)
const VALLEY=["SSSSSSSS","SB.....S","SW.....S","S......S","SSSSSSSS"]
const NARROW=["SSSSSSSS","SBSSSSSS","SW.....S","SSSSSSSS","SSSSSSSS"]
const TIE=["SSSSSSSS","SB.....S","SW.S...S","S......S","SSSSSSSS"]
func fixture(rows:Array,depth:int,vehicle:="",corridor_seen_only:=false,spur:=false):
	var rubble:Array=[]
	if depth>0:
		for x in range(2,6):rubble.append({"cell":Vector2i(x,2),"depth":depth})
	if spur:rubble.append({"cell":Vector2i(1,4),"depth":1})
	var sim=Sim.new()
	sim.load_mission({"rows":rows,"work_tempo":Pace.STANDARD,"initial_rubble":rubble,"starting_vehicle":vehicle,"goal":99})
	# Same initial visibility fields supplied by main.gd at mission opening.
	sim.fog_enabled=corridor_seen_only
	if corridor_seen_only:
		for x in range(1,7):sim.revealed[Vector2i(x,2)]=true
	return sim
func walk(sim)->Dictionary:
	assert(sim.workers[0].cell==START)
	sim.request_move(0,END)
	var path:Array=sim.workers[0].path.duplicate()
	var actual:Array=[]
	var last:=START
	for t in range(1,1501):
		sim.advance(1./30.)
		var cell:Vector2i=sim.workers[0].cell
		if cell!=last:actual.append(cell);last=cell
		if cell==END:
			assert(actual==path)
			return {"path":path,"ticks":t}
	assert(false,"Ordinary movement order did not arrive");return {}
func _initialize()->void:
	var direct:Array=[]
	for x in range(2,7):direct.append(Vector2i(x,2))
	var normal=walk(fixture(VALLEY,3))
	var repeat=walk(fixture(VALLEY,3))
	var only=walk(fixture(NARROW,3))
	var fog=walk(fixture(VALLEY,3,"",true))
	var vehicle=walk(fixture(VALLEY,3,"small_truck"))
	assert(normal==repeat and normal.path.size()==7 and normal.ticks<only.ticks)
	for x in range(2,6):assert(not normal.path.has(Vector2i(x,2)))
	assert(only.path==direct and fog==only and vehicle.path==direct)
	var bfs=fixture(TIE,0)
	var expected=bfs._route(START,END,false)
	assert(walk(bfs).path==expected and expected.has(Vector2i(3,3)))
	var spur_rows=TIE.duplicate()
	spur_rows[4]="S.SSSSSS";spur_rows.append("SSSSSSSS")
	assert(walk(fixture(spur_rows,0,"",false,true)).path==expected,"same FIFO tie even when a rubble dead end activates weighted search")
	var blocked=fixture(["SSSSSSSS","SBSSSSSS","SW.S...S","SSSSSSSS","SSSSSSSS"],0,"small_truck")
	blocked.request_move(0,END)
	assert(blocked.workers[0].state=="idle" and blocked.workers[0].path.is_empty())
	print("FOOT_TERRAIN_ROUTE_OK detour=",normal," only=",only," fog=",fog," truck=",vehicle," tie=",expected);quit()
