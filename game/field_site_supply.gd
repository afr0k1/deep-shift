extends RefCounted
## Physical scarce-material support-site ledger. Existing bank-only sites remain
## handled by the regular construction scheduler; this helper owns only field_bill.
## Bank entries mean prepaid but not yet picked up. Ground entries reserve real
## loose minerals without moving them. Once raised, an entry becomes a worker's
## existing supply_deliver cargo, then one physical placement at the foundation.

static func _qty(kind:String)->Vector2i:
	return Vector2i(1,0) if kind=="ore" else Vector2i(0,1)

static func _amount(v:Vector2i,kind:String)->int:
	return v.x if kind=="ore" else v.y

static func _bank_door(sim,depot:Vector2i)->Vector2i:
	if depot==sim.NONE:return sim.base
	var record:Dictionary=sim.structures.get(depot,{})
	if record.get("kind")!="tool_store" or not sim.DIRECTIONS.has(record.get("field_store_front")) or depot==sim.hq_cell:return sim.NONE
	return depot+Vector2i(record.field_store_front)

static func _bank_available(sim,depot:Vector2i,door:Vector2i)->bool:
	if door==sim.NONE:return false
	if depot==sim.NONE:return true
	if not sim.resource_priority.get("shore_field_store",false) or not sim.resource_priority.get("field_site_supply",false):return false
	return sim.structures.get(depot,{}).get("powered",false) and (not sim.fog_enabled or sim.revealed.has(depot)) and sim._field_store_front_clear(door)

static func _eligible(sim,w:Dictionary,local_depot:bool)->bool:
	if w.vehicle!="" or w.get("ferry_passenger",false) or w.state=="evacuated":return false
	if not sim.cells.get(w.cell,"") in ["floor","base","rubble"] or (sim.fog_enabled and not sim.revealed.has(w.cell)):return false
	if not w.has("rapid_berth"):return true
	# Only an M19 shore bill may use the owner of the actual paid Rapid
	# Rider who is already walking on dry land. A boat/framing passenger
	# or a manually carried Rapid cargo is never pre-empted by this task.
	if not local_depot or not w.get("rider_manual",false) or (sim.strict_sailor and not w.get("sailor",false)) or int(w.get("water_paid_crystals",0))!=int(sim.WATER_RETURNABLE["rapid_rider"]) or w.has("rapid_cargo") or w.get("ferry_target",sim.NONE)!=sim.NONE:return false
	var berth:Vector2i=w.rapid_berth
	return sim.cells.get(berth,"")=="water" and (not sim.fog_enabled or sim.revealed.has(berth)) and sim.cells.get(w.ferry_home,"")=="water" and sim.structures.get(w.ferry_dock,{}).get("kind")=="docks"

# The preview never mutates stock, reservations, workers or paths.
static func plan(sim,cell:Vector2i,ore_cost:int,crystal_cost:int,depot:=Vector2i(-1,-1))->Dictionary:
	var door:=_bank_door(sim,depot)
	var local:bool=depot!=sim.NONE
	if not _bank_available(sim,depot,door):return {}
	var bank:=Vector2i(mini(sim.ore,ore_cost),mini(sim.crystals,crystal_cost))
	var remaining:=Vector2i(ore_cost,crystal_cost)-bank
	var ground:Dictionary={}
	# Even the full-bank shore recipe must have both a real reachable
	# warehouse entrance and an actually present foot expedition.
	if bank!=Vector2i.ZERO or local:
		if sim._route(door,cell,false,false,false,sim.fog_enabled)==null:return {}
		if local and not sim.workers.any(func(w):return _eligible(sim,w,true) and sim._route(w.cell,door,false,false,false,sim.fog_enabled)!=null):return {}
	if remaining==Vector2i.ZERO:return {"bank":bank,"ground":ground,"placed":Vector2i.ZERO,"stored_crystal":bank.y>0}
	var sources:Array=sim.piles.keys()
	sources.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(cell)<b.distance_squared_to(cell))
	for p:Vector2i in sources:
		if p==sim.base or p==door or p==cell or (local and sim._erosion_cells.has(p)) or sim._paused_piles.has(p) or not sim._loose_cargo_floor(p,0):continue
		var stock:Dictionary=sim.piles[p]
		var free:Dictionary=sim._available_pile(p)
		# Returned crystals are historical refunds and cannot fund this recipe.
		var count:=Vector2i(mini(remaining.x,maxi(0,free.get("ore",0))),mini(remaining.y,maxi(0,int(free.get("crystal",0))-int(stock.get("return_crystal",0)))))
		if count==Vector2i.ZERO or sim._route(p,cell,false,false,false,sim.fog_enabled)==null:continue
		if not sim.workers.any(func(w):return _eligible(sim,w,local) and sim._route(w.cell,p,false,false,false,sim.fog_enabled)!=null):continue
		ground[p]=count
		remaining-=count
		if remaining==Vector2i.ZERO:return {"bank":bank,"ground":ground,"placed":Vector2i.ZERO,"stored_crystal":bank.y>0}
	return {}

# Called by the common pile availability function: ledger includes all reserved
# loose units, even if a worker has not been dispatched yet.
static func reserved(sim,p:Vector2i)->Vector2i:
	var out:=Vector2i.ZERO
	for site:Dictionary in sim.construction_sites.values():
		out+=Vector2i(site.get("field_bill",{}).get("ground",{}).get(p,Vector2i.ZERO))
	return out

static func _claimed(sim,cell:Vector2i,source:Vector2i,kind:String)->int:
	var count:=0
	for w:Dictionary in sim.workers:
		if w.supply_site==cell and w.state=="supply_pickup" and w.get("field_bill_kind","")==kind and w.get("field_bill_source") == source:count+=1
	return count

static func dispatch(sim,cell:Vector2i,one_foot_only:bool)->bool:
	var site:Dictionary=sim.construction_sites.get(cell,{})
	if not site.has("field_bill"):return false
	var bill:Dictionary=site.field_bill
	var depot:Vector2i=site.get("field_bill_depot",sim.NONE)
	var door:=_bank_door(sim,depot)
	if not _bank_available(sim,depot,door):return false
	var active:int=sim.workers.filter(func(w):return w.supply_site==cell).size()
	if active>=3:return false
	# Each material has its own reservation and placement count. Prefer ore
	# on exact ties, but do not idle a free porter while the ore is in flight.
	var assigned:=false
	var sources:Dictionary=bill.ground.duplicate()
	sources[door]=bill.bank
	for slot in range(3-active):
		var best:Dictionary={}
		var best_ticks:=2147483647
		for kind:String in ["ore","crystal"]:
			for source:Vector2i in sources:
				if _amount(sources[source],kind)<=_claimed(sim,cell,source,kind):continue
				var loaded=sim._route(source,cell,false,false,false,sim.fog_enabled,false,{"vehicle":"","cargo":kind})
				if loaded==null:continue
				var loaded_ticks:int=sim._foot_route_ticks(loaded,true)
				for w:Dictionary in sim.workers:
					if not _eligible(sim,w,depot!=sim.NONE) or w.state!="idle" or w.stun>0.0 or sim._guard_on_duty(w) or not w.cargo.is_empty() or not w.cargo_units.is_empty():continue
					var path=sim._route(w.cell,source,false,false,false,sim.fog_enabled,false,w)
					if path==null:continue
					var ticks:int=sim._foot_route_ticks(path,false)+loaded_ticks
					if ticks<best_ticks:
						best_ticks=ticks;best={"worker":w,"source":source,"path":path,"kind":kind}
		if best.is_empty():return assigned
		var w:Dictionary=best.worker;w.supply_site=cell;w.state="supply_pickup";w.target=best.source;w.path=best.path;w.progress=0.
		w["field_bill_kind"]=best.kind;w["field_bill_source"]=best.source
		assigned=true
		if one_foot_only:return true
	return assigned

static func _release(sim,w:Dictionary)->void:
	w.supply_site=sim.NONE;w.cargo=""
	w.erase("field_bill_kind");w.erase("field_bill_source")
	sim._idle(w)

static func tick(sim,w:Dictionary,cell:Vector2i,site:Dictionary)->void:
	var bill:Dictionary=site.field_bill
	var kind:String=w.get("field_bill_kind","")
	var source:Vector2i=w.get("field_bill_source",sim.NONE)
	if kind not in ["ore","crystal"] or source==sim.NONE:
		_release(sim,w);return
	var q:=_qty(kind)
	var depot:Vector2i=site.get("field_bill_depot",sim.NONE)
	var door:=_bank_door(sim,depot)
	if w.state=="supply_pickup":
		if not _bank_available(sim,depot,door):
			_release(sim,w);return
		if w.cell!=source:
			_release(sim,w);return
		# Avoid two physical miners taking the same exit with one overlap.
		for outbound:Dictionary in sim.workers:
			if outbound!=w and outbound.state=="supply_deliver" and outbound.supply_site==cell and outbound.cell==source and Vector2(outbound.pos).distance_squared_to(Vector2(source))<0.39*0.39:return
		var remaining:Vector2i=bill.bank if source==door else bill.ground.get(source,Vector2i.ZERO)
		var path=sim._route(source,cell,false,false,false,sim.fog_enabled,false,{"vehicle":"","cargo":kind})
		if _amount(remaining,kind)<=0 or path==null:
			_release(sim,w);return
		if source==door:
			bill.bank-=q
		else:
			var stock:Dictionary=sim.piles.get(source,{})
			if int(stock.get(kind,0))-(int(stock.get("return_crystal",0)) if kind=="crystal" else 0)<=0:
				_release(sim,w);return
			if kind=="ore":sim._take_returned_ore_ground(source)
			stock[kind]-=1
			var left:=remaining-q
			if left==Vector2i.ZERO:bill.ground.erase(source)
			else:bill.ground[source]=left
			if stock.ore+stock.crystal==0:
				sim.piles.erase(source);sim._paused_piles.erase(source);sim.priority_order.erase(source)
			sim.resource_handled.emit("pickup_"+kind,source)
		w.cargo=kind;w.target=cell;w.state="supply_deliver";w.path=path;w.progress=0.
		sim._dirty=true
		return
	if w.state!="supply_deliver" or w.cell!=cell or w.cargo!=kind:
		return
	w.progress=minf(1.,float(w.progress)+sim.STEP/sim.CONSTRUCTION_SETDOWN_SECONDS)
	if w.progress<1.:return
	bill.placed+=q;site.delivered+=1
	sim.construction_audio_event.emit("construction_"+kind,cell)
	_release(sim,w)
	if bill.placed==Vector2i(site.ore,site.crystals):
		sim.construction_sites.erase(cell);sim._complete_build(cell,site.kind,site)

static func _drop(sim,p:Vector2i,units:Vector2i,refunds:=0)->void:
	if units==Vector2i.ZERO:return
	var stock:Dictionary=sim.piles.get(p,{"ore":0,"crystal":0})
	stock.ore+=units.x;stock.crystal+=units.y
	if refunds>0:stock["return_crystal"]=int(stock.get("return_crystal",0))+refunds
	sim.piles[p]=stock
	sim._record_returned_ore_ground(p,units.x)

static func _drop_carried_at(sim,w:Dictionary,site_cell:Vector2i,refunds:int)->Vector2i:
	# Use the nearest half of the active edge, including the refund stack
	# bound. A base tile cannot host a loose pile, so inspect its immediate
	# reachable dry neighbours instead.
	var point:Vector2i=w.cell
	if not w.path.is_empty() and Vector2(w.pos).distance_to(Vector2(w.path.front()))<Vector2(w.pos).distance_to(Vector2(point)):
		point=w.path.front()
	for p in [point,w.cell]:
		if sim._loose_cargo_floor(p,refunds):return p
	for d:Vector2i in sim.DIRECTIONS:
		var p:Vector2i=w.cell+d
		if sim._loose_cargo_floor(p,refunds):return p
	# A same-site fallback is valid for a porter already physically setting
	# down at its now-vacant foundation; never overflow a refund pile.
	if w.cell==site_cell and sim._loose_cargo_floor(site_cell,refunds):return site_cell
	return sim.NONE

static func cancel(sim,cell:Vector2i,site:Dictionary)->void:
	var bill:Dictionary=site.field_bill
	var door:=_bank_door(sim,site.get("field_bill_depot",sim.NONE))
	# Remove before the local floor-drop test; placed resources are at this
	# now-vacant foundation, while unclaimed loose units never left their cells.
	sim.construction_sites.erase(cell)
	sim.ore+=bill.bank.x
	sim._change_stored_crystals(bill.bank.y)
	_drop(sim,cell,bill.placed,bill.placed.y if bill.stored_crystal else 0)
	for w:Dictionary in sim.workers:
		if w.supply_site!=cell:continue
		if w.state=="supply_deliver" and w.cargo in ["ore","crystal"]:
			var refunds:=1 if w.field_bill_source==door and w.cargo=="crystal" else 0
			var drop:=_drop_carried_at(sim,w,cell,refunds)
			if drop==sim.NONE:
				# No physically adjacent dry location (or refund room): don't
				# create a remote resource. The miner retains his real cargo.
				w.supply_site=sim.NONE;w.erase("field_bill_kind");w.erase("field_bill_source")
				w.cargo_units=[w.cargo]
				if refunds>0:w["refund_crystals"]=refunds
				if w.cargo=="ore":sim._record_returned_ore_cargo(w,1)
				sim._send_pile_cargo_home(w)
				continue
			_drop(sim,drop,_qty(w.cargo),refunds)
		w.cargo="";w.supply_site=sim.NONE;w.erase("field_bill_kind");w.erase("field_bill_source")
		if not w.path.is_empty() and w.pos!=Vector2(w.cell):
			w.state="direct_move";w.target=w.path.front();w.path=[w.target];w.progress=0.
		else:sim._idle(w)
	sim._invalidate_reclaim_preview();sim._dirty=true
	sim.message="Стройка отменена. Доставленные материалы остались на полу."
