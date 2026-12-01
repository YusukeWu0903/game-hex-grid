class_name BattleSession
extends RefCounted
const Hex = preload("res://core/hex_rules.gd")
const Rules = preload("res://core/battle_rules.gd")
const Mission = preload("res://core/mission_rules.gd")
const Catalog = preload("res://core/catalog.gd")
const Progression = preload("res://core/progression.gd")

var map: Dictionary = {}
# Empty layer is the surface, also the default for older saves.
var layers: Dictionary = {}
var links: Dictionary = {}
var view_layer = ""
var transfer_report = ""
var arrival_id = ""

func setup_layers() -> void:
	layers = {"":map}
	links = Catalog.data().get("map_links",{}).get(mission.get("levelId",""),{})
	view_layer = ""
	arrival_id = ""
	transfer_report = ""
	for source in links:
		for link in links[source].values():
			if link.map!=map.mapId and not layers.has(link.map):
				layers[link.map]=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json" % link.map))

func layer_map(layer: String) -> Dictionary:
	return map if layer.is_empty() else layers.get(layer,{})

func local_units(layer: String) -> Array:
	if links.is_empty():return units
	return units.filter(func(u):return u.get("layer","")==layer)

func portals(layer: String) -> Dictionary:
	return links.get(map.get("mapId","") if layer.is_empty() else layer,{})

func portal_for(unit: Dictionary) -> Dictionary:
	return portals(unit.get("layer","")).get(Hex.key(unit.cell),{})

func resolve_transfers() -> void:
	var reports: Array[String]=[]
	arrival_id=""
	for unit in units:
		if not unit.has("pending_entry"):continue
		var entry=unit.pending_entry
		unit.erase("pending_entry")
		var link=portal_for(unit)
		if unit.hp<=0 or entry!=Hex.key(unit.cell) or link.is_empty():continue
		var dest="" if link.map==map.mapId else str(link.map)
		var at=Hex.cell(link.cell)
		if not Rules.unit_at(local_units(dest),at).is_empty():
			reports.append(unit.name+"：出口被占用，留在原地。")
			continue
		unit.layer=dest
		unit.cell=at
		reports.append(unit.name+"抵達"+layer_map(dest).name)
		if arrival_id.is_empty():
			arrival_id=unit.id
			view_layer=dest
	transfer_report="　".join(reports)

var units: Array = []
var allowed_ids: Array = []
var phase = "MENU"
var turn = 1
var result = ""
var result_reason = ""
var mission: Dictionary = {}
var revision = 0
var inventory: Dictionary = {}
var pending_loot: Dictionary = {}
var opened_chests: Dictionary = {}
var defeated_ids: Dictionary = {}
var loadouts: Dictionary = {}
var history: Array = []
var rng = RandomNumberGenerator.new()
var battle_id = ""
var settled = false
var campaign_reward: Dictionary = {}
var progression: Dictionary = {}
var pending_exp: Dictionary = {}
var experience_results: Dictionary = {}
var story: Dictionary = {"seen":[],"log":[]}

func prepare(new_map: Dictionary, roster_ids: Array, enemy_ids: Array, config: Dictionary = {}) -> Array[String]:
	var errors = Hex.validate_map(new_map)
	errors.append_array(Catalog.validate_chest_tables(new_map))
	if roster_ids.is_empty():
		errors.append("請選擇至少一名出戰角色。")
	var seen = {}
	for id in roster_ids:
		if not Catalog.roster_ids().has(id) or seen.has(id):
			errors.append("出戰角色不存在或重複：" + str(id))
		seen[id] = true
	var player_spawns = []
	var enemy_spawns = []
	for key in new_map.get("spawnPoints",{}):
		if new_map.spawnPoints[key] == "PLAYER":
			player_spawns.append(key)
		elif new_map.spawnPoints[key] == "ENEMY":
			enemy_spawns.append(key)
	if player_spawns.size() < roster_ids.size():
		errors.append("我方出生點不足：需要 %d 格，目前 %d 格。" % [roster_ids.size(),player_spawns.size()])
	if enemy_ids.is_empty():
		errors.append("請配置至少一名敵人。")
	if enemy_spawns.size() < enemy_ids.size():
		errors.append("敵方出生點不足：需要 %d 格，目前 %d 格。" % [enemy_ids.size(),enemy_spawns.size()])
	for id in enemy_ids:
		if not Catalog.data().enemies.has(id):
			errors.append("未知敵人：" + str(id))
	if not config.is_empty():
		errors.append_array(Mission.validate(config,new_map))
		errors.append_array(Mission.selection_errors(config,roster_ids))
	if not errors.is_empty():
		return errors
	mission = config.duplicate(true)
	story = {"seen":[],"log":[]}
	result_reason = ""
	map = new_map.duplicate(true)
	setup_layers()
	allowed_ids = roster_ids.duplicate()
	units = []
	turn = 1
	result = ""
	phase = "DEPLOYMENT"
	inventory = Catalog.data().get("starter_inventory",{}).duplicate(true)
	pending_loot = {}
	opened_chests = {}
	defeated_ids = {}
	loadouts = {}
	history = []
	rng.randomize()
	battle_id = Crypto.new().generate_random_bytes(16).hex_encode()
	settled = false
	campaign_reward = {}
	progression = {}
	pending_exp = {}
	experience_results = {}
	revision += 1
	for i in range(enemy_ids.size()):
		var enemy = Catalog.enemy(enemy_ids[i],i,Hex.cell(enemy_spawns[i]))
		Progression.apply(enemy,int(config.get("enemyLevels",[])[i]) if config.has("enemyLevels") else 1)
		units.append(enemy)
	return errors

func get_unit(id: String) -> Dictionary:
	for unit in units:
		if unit.id == id and unit.hp > 0:
			return unit
	return {}

func deploy(id: String, at: Vector3i) -> bool:
	if phase != "DEPLOYMENT" or not allowed_ids.has(id):
		return false
	if map.spawnPoints.get(Hex.key(at),"") != "PLAYER" or Hex.terrain_cost(map,at) < 0:
		return false
	var occupant = Rules.unit_at(units,at)
	if not occupant.is_empty() and occupant.faction != "PLAYER":
		return false
	units = units.filter(func(u): return u.id != id and (u.faction != "PLAYER" or u.cell != at))
	var unit = Catalog.player(id,at)
	Progression.apply(unit,Progression.level_for(int(progression.get(id,0))))
	Catalog.equip_unit(unit,loadouts.get(id,{}))
	units.append(unit)
	return true

func recall(at: Vector3i) -> bool:
	if phase != "DEPLOYMENT":
		return false
	var before = units.size()
	units = units.filter(func(u): return u.faction != "PLAYER" or u.cell != at)
	return units.size() != before

func auto_deploy() -> void:
	if phase != "DEPLOYMENT":
		return
	var spawns = []
	for key in map.spawnPoints:
		if map.spawnPoints[key] == "PLAYER":
			spawns.append(Hex.cell(key))
	for i in range(allowed_ids.size()):
		deploy(allowed_ids[i],spawns[i])

func start() -> Array[String]:
	if phase != "DEPLOYMENT":
		return ["目前不在部署階段。"]
	var errors = Rules.validate_deployment(map,units)
	for id in Mission.required(mission):
		if get_unit(id).is_empty(): errors.append("尚未部署必出角色："+Catalog.player(id,Vector3i.ZERO).name)
	if errors.is_empty():
		turn = 1
		phase = "PLAYER"
		for unit in units:
			if unit.faction=="PLAYER": pending_exp[unit.id] = int(Catalog.data().progression.rewards.participation)
		capture_round()
		check_mission()
	return errors

func can_control(id: String) -> bool:
	var unit = get_unit(id)
	return phase == "PLAYER" and not unit.is_empty() and unit.faction == "PLAYER" and not unit.acted

func reachable(id: String) -> Dictionary:
	var unit = get_unit(id)
	if not can_control(id) or unit.moved:
		return {}
	return Hex.search(layer_map(unit.get("layer","")),unit.cell,unit.movement,Rules.occupied(local_units(unit.get("layer","")),id))

func move_unit(id: String, to: Vector3i) -> Array[Vector3i]:
	var search = reachable(id)
	var path = Hex.route(search,to)
	if path.is_empty():
		return path
	var unit = get_unit(id)
	unit.move_origin=[unit.cell.x,unit.cell.y,unit.cell.z]
	unit.cell = to
	unit.moved = true
	check_mission()
	return path

func can_undo_move(id: String) -> bool:
	if not can_control(id):return false
	var unit=get_unit(id)
	if not unit.moved or not unit.has("move_origin"):return false
	var p=unit.move_origin
	var origin=Vector3i(int(p[0]),int(p[1]),int(p[2]))
	return Hex.terrain_cost(layer_map(unit.get("layer","")),origin)>=0 and Rules.unit_at(local_units(unit.get("layer","")),origin).is_empty()

func undo_move(id: String) -> bool:
	if not can_undo_move(id):return false
	var unit=get_unit(id);var p=unit.move_origin
	unit.cell=Vector3i(int(p[0]),int(p[1]),int(p[2]))
	unit.moved=false;unit.erase("move_origin");revision+=1
	return true

func attack(id: String, target_id: String, skill: bool) -> Dictionary:
	if not can_control(id):
		return {"ok":false}
	var unit = get_unit(id)
	var outcome = resolve_attack(unit,get_unit(target_id),Catalog.action(unit,skill))
	if outcome.ok:
		settle()
	return outcome

func wait_unit(id: String) -> bool:
	if not can_control(id):
		return false
	var actor=get_unit(id)
	if not portal_for(actor).is_empty():actor.pending_entry=Hex.key(actor.cell)
	actor.acted = true
	settle()
	return true

func end_player_turn() -> void:
	if phase != "PLAYER":
		return
	for unit in units:
		if unit.faction == "PLAYER":
			unit.acted = true
	settle()

func settle() -> void:
	for unit in units:
		if unit.hp<=0 and unit.faction=="ENEMY" and not defeated_ids.has(unit.id):
			defeated_ids[unit.id] = true
			roll_loot(str(unit.get("loot_table","")))
	units = units.filter(func(u): return u.hp > 0)
	if check_mission(): return
	if phase == "PLAYER" and units.filter(func(u): return u.faction == "PLAYER" and not u.acted).is_empty():
		phase = "ENEMY"

func enemy_plan(id: String) -> Dictionary:
	var unit = get_unit(id)
	if phase != "ENEMY" or unit.is_empty() or unit.faction != "ENEMY":
		return {"path":[], "target_id":"", "cost":0}
	var skill_action = Catalog.action(unit,true)
	var use_skill = Catalog.data().jobs[unit.job].ai_policy=="prefer_skill" and unit.mp>=skill_action.mp_cost
	var plan = Rules.plan_ai(layer_map(unit.get("layer","")),unit,local_units(unit.get("layer","")),Catalog.action(unit,use_skill))
	plan.skill = use_skill
	return plan

func commit_enemy(id: String, plan: Dictionary) -> Dictionary:
	var unit = get_unit(id)
	if phase != "ENEMY" or unit.is_empty() or unit.faction != "ENEMY" or unit.acted:
		return {"ok":false}
	unit.guard = 0
	if not plan.path.is_empty():
		# Validate a plan again against current occupancy and movement budget.
		var reachable_result = Hex.search(layer_map(unit.get("layer","")),unit.cell,unit.movement,Rules.occupied(local_units(unit.get("layer","")),id))
		var destination: Vector3i = plan.path[-1]
		if not reachable_result.costs.has(Hex.key(destination)):
			return {"ok":false}
		unit.cell = destination
	var target = get_unit(str(plan.target_id))
	var hit = resolve_attack(unit,target,Catalog.action(unit,bool(plan.get("skill",false))))
	if not hit.ok and Catalog.data().jobs[unit.job].ai_policy=="guard_on_miss" and unit.mp>=Catalog.action(unit,true).mp_cost:
		unit.guard = int(Catalog.action(unit,true).get("guard",3))
		unit.mp -= int(Catalog.action(unit,true).mp_cost)
	unit.acted = true
	settle()
	return hit

func next_round() -> bool:
	if phase != "ENEMY":
		return false
	for unit in units:
		if unit.faction == "ENEMY" and not unit.acted:
			return false
	if check_mission(true): return true
	turn += 1
	resolve_transfers()
	for unit in units:
		unit.acted = false
		unit.moved = false
		unit.erase("move_origin")
		if unit.faction=="PLAYER": unit.guard = 0
	phase = "PLAYER"
	capture_round()
	return true

func abandon() -> void:
	revision += 1
	phase = "MENU"
	units.clear()
	result = ""

func resolve_attack(actor: Dictionary, target: Dictionary, action: Dictionary) -> Dictionary:
	if not Rules.can_attack(actor,target,action) or action.get("effect","")=="guard": return {"ok":false,"damage":0}
	var victims = [target]
	if int(action.get("radius",0))>0:
		victims = local_units(actor.get("layer","")).filter(func(u): return u.faction!=actor.faction and u.hp>0 and Hex.distance(u.cell,target.cell)<=int(action.radius))
	var primary = Rules.apply_attack(actor,target,action,rng)
	if not primary.ok: return primary
	primary.hits = [{"id":target.id,"cell":target.cell,"damage":primary.damage,"landed":primary.landed,"critical":primary.critical}]
	for other in victims:
		if other.id==target.id: continue
		var splash = Rules.roll_damage(actor,other,action,rng)
		splash.id=other.id
		splash.cell=other.cell
		primary.hits.append(splash)
	if actor.faction=="PLAYER":
		for victim in victims:
			if victim.hp<=0 and not defeated_ids.has(victim.id):
				pending_exp[actor.id] = int(pending_exp.get(actor.id,0))+int(Catalog.data().progression.rewards.kill)
	return primary

func guard_unit(id: String) -> bool:
	if not can_control(id): return false
	var unit = get_unit(id)
	var action = Catalog.action(unit,true)
	if action.get("effect","")!="guard" or unit.mp<int(action.mp_cost): return false
	unit.mp -= int(action.mp_cost)
	unit.guard = int(action.guard)
	unit.acted = true
	settle()
	return true

func use_item(actor_id: String, target_id: String, item_id: String) -> bool:
	if not can_control(actor_id) or int(inventory.get(item_id,0))<=0: return false
	var item = Catalog.data().items.get(item_id,{})
	var actor = get_unit(actor_id)
	var target = get_unit(target_id)
	if item.is_empty() or target.is_empty() or target.faction!="PLAYER" or target.get("layer","")!=actor.get("layer","") or Hex.distance(actor.cell,target.cell)>int(item.range): return false
	if (int(item.hp)==0 or target.hp>=target.max_hp) and (int(item.mp)==0 or target.mp>=target.max_mp): return false
	target.hp = mini(target.max_hp,target.hp+int(item.hp))
	target.mp = mini(target.max_mp,target.mp+int(item.mp))
	inventory[item_id] -= 1
	# Pending loot is consumed first; settlement always uses remaining inventory.
	if int(pending_loot.get(item_id,0))>0: pending_loot[item_id] -= 1
	actor.acted = true
	settle()
	return true

func open_chest(id: String, cell: Vector3i) -> bool:
	var key = Hex.key(cell)
	if not can_control(id) or opened_chests.has(key) or not map.get("chests",{}).has(key): return false
	var actor = get_unit(id)
	if not str(actor.get("layer","")).is_empty() or actor.cell!=cell: return false
	var definition = Catalog.data().chest_tables.get(map.chests[key],{})
	if definition.is_empty(): return false
	opened_chests[key] = true
	roll_loot(definition.loot_table)
	actor.acted = true
	settle()
	return true

func roll_loot(table_id: String) -> void:
	for row in Catalog.data().loot_tables.get(table_id,[]):
		if rng.randf()<float(row.chance):
			var count = rng.randi_range(int(row.min),int(row.max))
			inventory[row.item] = int(inventory.get(row.item,0))+count
			pending_loot[row.item] = int(pending_loot.get(row.item,0))+count

func round_state() -> Dictionary:
	return {"view_layer":view_layer,"story":story.duplicate(true),"turn":turn,"units":units.duplicate(true),"inventory":inventory.duplicate(true),"pending_loot":pending_loot.duplicate(true),"pending_exp":pending_exp.duplicate(true),"opened_chests":opened_chests.duplicate(true),"defeated_ids":defeated_ids.duplicate(true),"rng_state":str(rng.state)}

func capture_round() -> void:
	history.append(round_state())

func rewind_to(round_number: int) -> bool:
	if settled or not phase in ["PLAYER","RESULT"]: return false
	for i in range(history.size()):
		if int(history[i].turn)!=round_number: continue
		var state = history[i].duplicate(true)
		view_layer=state.get("view_layer","")
		arrival_id=""
		transfer_report=""
		units = state.units
		story = state.get("story",{"seen":[],"log":[]}).duplicate(true)
		inventory = state.inventory
		pending_loot = state.pending_loot
		pending_exp = state.get("pending_exp",{}).duplicate(true)
		experience_results = {}
		opened_chests = state.opened_chests
		defeated_ids = state.defeated_ids
		rng.state = int(state.rng_state)
		turn = round_number
		phase = "PLAYER"
		result = ""
		result_reason = ""
		history.resize(i+1)
		revision += 1
		return true
	return false

func export_rpg() -> Dictionary:
	var value = round_state()
	value.erase("units")
	value.history = history.duplicate(true)
	for state in value.history:
		for unit in state.units: unit.cell = [unit.cell.x,unit.cell.y,unit.cell.z]
	value.battle_id = battle_id
	value.loadouts = loadouts.duplicate(true)
	value.progression = progression.duplicate(true)
	return value

func import_rpg(value: Dictionary) -> void:
	setup_layers()
	view_layer=value.get("view_layer","")
	story = value.get("story",{"seen":[],"log":[]}).duplicate(true)
	progression = Catalog.normalize_numbers(value.get("progression",{}).duplicate(true))
	pending_exp = Catalog.normalize_numbers(value.get("pending_exp",{}).duplicate(true))
	experience_results = {}
	inventory = value.get("inventory",{}).duplicate(true)
	pending_loot = value.get("pending_loot",{}).duplicate(true)
	for bag in [inventory,pending_loot]:
		for id in bag: bag[id] = int(bag[id])
	opened_chests = value.get("opened_chests",{}).duplicate(true)
	defeated_ids = value.get("defeated_ids",{}).duplicate(true)
	loadouts = value.get("loadouts",{}).duplicate(true)
	battle_id = value.get("battle_id",Crypto.new().generate_random_bytes(16).hex_encode())
	rng.state = int(value.get("rng_state","1"))
	history = value.get("history",[]).duplicate(true)
	for state in history:
		state.turn = int(state.turn)
		for bag in [state.inventory,state.pending_loot]:
			for id in bag: bag[id] = int(bag[id])
		for unit in state.units:
			if unit.cell is Array: unit.cell = Vector3i(int(unit.cell[0]),int(unit.cell[1]),int(unit.cell[2]))
			for field in ["hp","max_hp","mp","max_mp","movement","attack_bonus","magic_bonus","defense","resistance","guard"]:
				if unit.has(field): unit[field] = int(unit[field])
	settled = false
	campaign_reward = {}
	if history.is_empty(): capture_round()

func check_mission(round_end: bool = false) -> bool:
	var verdict = Mission.evaluate(mission,units,turn,defeated_ids,round_end,opened_chests,pending_loot)
	result = verdict.result
	result_reason = verdict.reason
	if not result.is_empty():
		phase = "RESULT"
		return true
	return false
