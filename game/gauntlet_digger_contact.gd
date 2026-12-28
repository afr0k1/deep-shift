extends RefCounted
## Authored local encounter for the free Digger in Run the Gauntlet.
## A telegraphed bump can be evaded; no tracking, new route or payment.
const RADIUS:=.85
const WINDUP_TICKS:=12
const HIT:=10
const DEN:=Vector2i(18,6)

static func eligible(record:Dictionary,parked:bool)->bool:
	return record.get("kind" if parked else "vehicle")=="small_digger" and not record.has("vehicle_paid_crystals") and not record.has("independent_driver")

static func active_rock(monsters:Array,revealed:Dictionary,pos:Vector2)->bool:
	for m in monsters:
		if m is Dictionary and m.get("pos") is Vector2 and m.get("kind")=="rock" and m.get("den")==DEN and m.get("state")=="roaming" and not m.get("repelled",false) and not m.has("toss_recovery") and not m.has("defense_frozen") and not m.has("pusher_recovery") and not m.has("sonic_retreat") and revealed.has(Vector2i(Vector2(m.pos).round())) and pos.distance_squared_to(m.pos)<=RADIUS*RADIUS:return true
	return false

static func tick(sim,record:Dictionary,pos:Vector2,moved:bool,parked:bool)->void:
	if not eligible(record,parked):return
	var at:=Vector2i(pos.round())
	# Only the authored revealed dry chamber can trigger a hit. In particular
	# never hit cargo on the ferry or turn a safe dry ejection into a fall.
	if moved or (not parked and (record.state=="carrier_stowed" or not pos.is_equal_approx(Vector2(record.cell)))) or not sim.revealed.has(at) or sim.cells.get(at) not in ["floor","rubble"] or not active_rock(sim.monsters,sim.revealed,pos):
		record.erase("gauntlet_strike_ticks");return
	var count:int=int(record.get("gauntlet_strike_ticks",0))+1
	if count<WINDUP_TICKS:
		record["gauntlet_strike_ticks"]=count
		if count==1:sim.message="Каменный монстр замахивается на Small Digger. Уезжайте!"
		return
	record.erase("gauntlet_strike_ticks")
	var hp:=maxi(0,int(record.get("gauntlet_hull_integrity",100))-HIT)
	if hp>0:
		record["gauntlet_hull_integrity"]=hp
		sim.message="Каменный монстр повредил Small Digger. Корпус %d%%."%hp
	else:
		# The free found hull has no purchase receipt. Remove it without
		# generating ore, crystals or new crew; a driver remains on dry floor.
		if parked:sim.parked_vehicles.erase(at)
		else:
			record.erase("gauntlet_hull_integrity");record.erase("mounted_yaw_deg")
			sim._remove_land_vehicle(record)
		sim.resource_priority["gauntlet_digger_lost"]=true
		sim._dirty=true
		sim.vehicle_teleported.emit("teleport_depart",at)
		sim.message="Small Digger эвакуирован без возврата кристаллов. Продолжайте пешком."
	sim.gauntlet_digger_hit.emit(at,hp)

# Read-only renderer sample. Only the exact saved wind-up drives the pose.
static func windup_view(sim)->Dictionary:
	if not sim.resource_priority.has("gauntlet_rock_chassis"):return {}
	for w in sim.workers:
		if w.get("gauntlet_strike_ticks",0)>0:return {"pos":w.pos,"ticks":w.gauntlet_strike_ticks}
	for at in sim.parked_vehicles:
		var rig:Dictionary=sim.parked_vehicles[at]
		if rig.get("gauntlet_strike_ticks",0)>0:return {"pos":Vector2(at),"ticks":rig.gauntlet_strike_ticks}
	return {}

static func valid(state:Dictionary,record:Dictionary,parked:bool,point:Vector2i=Vector2i(-1,-1))->bool:
	if not record.has("gauntlet_hull_integrity") and not record.has("gauntlet_strike_ticks"):return true
	if not is_same(state.resource_priority.get("gauntlet_rock_chassis"),true) or not is_same(state.resource_priority.get("gauntlet_east_contact"),true) or not eligible(record,parked):return false
	if record.has("gauntlet_hull_integrity"):
		var hp=record.gauntlet_hull_integrity
		if not hp is int or hp<10 or hp>90 or hp%10!=0:return false
	if record.has("gauntlet_strike_ticks"):
		var ticks=record.gauntlet_strike_ticks
		if not ticks is int or ticks<1 or ticks>=WINDUP_TICKS:return false
		if not parked and (not record.get("pos") is Vector2 or not record.get("cell") is Vector2i or record.get("state")=="carrier_stowed"):return false
		var pos:Vector2=Vector2(point) if parked else record.pos
		var at:=Vector2i(pos.round())
		if not state.revealed.has(at) or state.cells.get(at) not in ["floor","rubble"] or not active_rock(state.monsters,state.revealed,pos):return false
	return true
