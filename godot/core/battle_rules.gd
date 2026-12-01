class_name BattleRules
extends RefCounted
const Hex = preload("res://core/hex_rules.gd")

static func occupied(units: Array, except_id: String = "") -> Dictionary:
	var result = {}
	for unit in units:
		if int(unit.get("hp",0)) > 0 and str(unit.get("id","")) != except_id:
			result[Hex.key(unit.cell)] = true
	return result

static func unit_at(units: Array, cell: Vector3i) -> Dictionary:
	for unit in units:
		if int(unit.get("hp",0)) > 0 and unit.cell == cell:
			return unit
	return {}

static func attack_error(actor: Dictionary, target: Dictionary, action: Dictionary) -> String:
	if actor.is_empty():
		return "尚未選擇可行動角色。"
	if target.is_empty():
		return "請選擇敵方角色。"
	if int(actor.get("hp",0)) <= 0 or int(target.get("hp",0)) <= 0:
		return "角色已被擊倒。"
	if actor.get("layer","")!=target.get("layer",""):return "目標位於另一張地圖。"
	if actor.get("faction") == target.get("faction"):
		return "不能攻擊友軍。"
	if actor.get("acted",false):
		return "本回合已行動。"
	if int(actor.get("mp",0)) < int(action.get("mp_cost",0)):
		return "MP 不足：目前 %d／需要 %d。" % [int(actor.get("mp",0)),int(action.get("mp_cost",0))]
	var distance = Hex.distance(actor.cell,target.cell)
	if distance<int(action.get("range_min",1)):
		return "目標太近：距離 %d／最短射程 %d。" % [distance,int(action.get("range_min",1))]
	if distance>int(action.get("range_max",1)):
		return "目標太遠：距離 %d／最遠射程 %d。" % [distance,int(action.get("range_max",1))]
	return ""

static func can_attack(actor: Dictionary, target: Dictionary, action: Dictionary) -> bool:
	return attack_error(actor,target,action).is_empty()

static func impact_text(damage: int, landed: bool, critical: bool) -> String:
	if not landed: return "MISS"
	return ("暴擊 −%d" if critical else "−%d") % damage

static func forecast(actor: Dictionary, target: Dictionary, action: Dictionary) -> Dictionary:
	var catalog = preload("res://core/catalog.gd")
	var rules = catalog.data().combat_rules
	var offense = catalog.combat_rates(actor)
	var defense = catalog.combat_rates(target)
	var hit = clampi(offense.accuracy+int(action.get("accuracy",0))-defense.evasion,rules.hit_min,rules.hit_max)
	var critical = clampi(offense.critical+int(action.get("critical",0)),rules.crit_min,rules.crit_max)
	var normal = damage_for(actor,target,action)
	return {"accuracy":offense.accuracy,"action_accuracy":int(action.get("accuracy",0)),"evasion":defense.evasion,"hit_min":rules.hit_min,"hit_max":rules.hit_max,"hit":hit,"critical":critical,"normal_damage":normal,"critical_damage":maxi(1,roundi(normal*rules.crit_multiplier))}

static func roll_damage(actor: Dictionary, target: Dictionary, action: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var odds = forecast(actor,target,action)
	var landed = rng.randi_range(1,100)<=odds.hit
	var critical = landed and rng.randi_range(1,100)<=odds.critical
	var damage = int(odds.critical_damage if critical else odds.normal_damage) if landed else 0
	target.hp = maxi(0,int(target.hp)-damage)
	return {"ok":true,"landed":landed,"critical":critical,"damage":damage,"killed":target.hp==0}

static func apply_attack(actor: Dictionary, target: Dictionary, action: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if not can_attack(actor,target,action) or action.get("effect","")=="guard" or int(action.get("mp_cost",0))<0:
		return {"ok":false,"damage":0}
	actor.mp -= int(action.get("mp_cost",0))
	actor.acted = true
	return roll_damage(actor,target,action,rng)

static func validate_deployment(map: Dictionary, units: Array) -> Array[String]:
	var errors: Array[String] = []
	var seen_cells = {}
	var seen_ids = {}
	var player_count = 0
	var enemy_count = 0
	for unit in units:
		var id = str(unit.get("id",""))
		if id.is_empty() or seen_ids.has(id):
			errors.append("單位 ID 缺失或重複：" + id)
		seen_ids[id] = true
		if not unit.get("cell") is Vector3i:
			errors.append("單位座標無效：" + id)
			continue
		var key = Hex.key(unit.cell)
		if seen_cells.has(key):
			errors.append("單位重疊：" + key)
		seen_cells[key] = true
		if Hex.terrain_cost(map,unit.cell) < 0:
			errors.append("單位位於不可通行格：" + id)
		if map.get("spawnPoints",{}).get(key,"") != unit.get("faction"):
			errors.append("單位必須位於同陣營出生點：" + id)
		if int(unit.get("hp",0)) <= 0:
			errors.append("不能部署 HP 為零的單位：" + id)
		if unit.get("faction") == "PLAYER":
			player_count += 1
		elif unit.get("faction") == "ENEMY":
			enemy_count += 1
		else:
			errors.append("不支援的單位陣營：" + id)
	if player_count == 0:
		errors.append("至少部署一名我方單位。")
	if enemy_count == 0:
		errors.append("至少配置一名敵方單位。")
	return errors

static func outcome(units: Array) -> String:
	var players = 0
	var enemies = 0
	for unit in units:
		if int(unit.get("hp",0)) <= 0:
			continue
		if unit.get("faction") == "PLAYER":
			players += 1
		elif unit.get("faction") == "ENEMY":
			enemies += 1
	# Do not grant victory to an empty or invalid battle.
	if players == 0:
		return "DEFEAT"
	if enemies == 0:
		return "VICTORY"
	return ""

# Evaluate reachable firing positions instead of walking a fixed number of cells
# towards an occupied target. Ties preserve deterministic iteration order.
static func plan_ai(map: Dictionary, actor: Dictionary, units: Array, action: Dictionary) -> Dictionary:
	var none = {"path":[], "target_id":"", "cost":0}
	if int(actor.get("hp",0)) <= 0 or actor.get("acted",false):
		return none
	var targets = []
	for unit in units:
		if int(unit.get("hp",0)) > 0 and unit.faction != actor.faction:
			targets.append(unit)
	if targets.is_empty():
		return none
	var reachable = Hex.search(map,actor.cell,int(actor.get("movement",0)),occupied(units,str(actor.id)))
	var best = {}
	var best_score = -INF
	var attack_scores = {}
	for cell_key in reachable.costs:
		var destination = Hex.cell(cell_key)
		var spent = int(reachable.costs[cell_key])
		var candidate = actor.duplicate(true)
		candidate.cell = destination
		for target in targets:
			var distance = Hex.distance(destination,target.cell)
			var score = -float(distance) * 10.0 - spent
			var target_id = ""
			if can_attack(candidate,target,action):
				if not attack_scores.has(target.id):
					var odds = forecast(actor,target,action)
					var crit = odds.critical/100.0
					var hit = odds.hit/100.0
					var expected = hit*((1.0-crit)*mini(target.hp,odds.normal_damage)+crit*mini(target.hp,odds.critical_damage))
					var lethal = hit*((1.0-crit)*int(odds.normal_damage>=target.hp)+crit*int(odds.critical_damage>=target.hp))
					attack_scores[target.id]=10000.0+1000.0*lethal+10.0*expected-float(target.hp)
				score = attack_scores[target.id]-spent*10.0
				target_id = str(target.id)
			elif distance < int(action.get("range_min",1)):
				score -= 100.0
			if score > best_score:
				best_score = score
				best = {"path":Hex.route(reachable,destination), "target_id":target_id, "cost":spent}
	if not best.is_empty() and not str(best.target_id).is_empty():
		return best
	# When no attack is available this turn, route to an eventual firing cell.
	# Greedy hex distance can stop forever at the near side of a mountain wall.
	var strategic = approach_plan(map,actor,units,targets,action)
	return strategic if not strategic.is_empty() else (best if not best.is_empty() else none)

static func approach_plan(map: Dictionary, actor: Dictionary, units: Array, targets: Array, action: Dictionary) -> Dictionary:
	if actor.get("acted",false) or int(actor.get("hp",0))<=0 or targets.is_empty() or int(actor.get("mp",0))<int(action.get("mp_cost",0)):
		return {}
	var search = Hex.search(map,actor.cell,Hex.cells(int(map.radius)).size()*2,occupied(units,str(actor.id)))
	# Build only the cells that can actually fire at a target, then retain search
	# insertion order for deterministic tie-breaking. Avoid hundreds of cloned
	# actors and formatted rejection strings on large maps.
	var firing_cells = {}
	var offsets = Hex.cells(int(action.range_max)).filter(func(offset): return Hex.distance(Vector3i.ZERO,offset)>=int(action.range_min))
	for target in targets:
		for offset in offsets:
			var key = Hex.key(target.cell+offset)
			if search.costs.has(key):
				firing_cells[key] = mini(int(firing_cells.get(key,target.hp)),int(target.hp))
	var best_cell = ""
	var best_cost = INF
	var best_hp = INF
	for key in search.costs:
		if not firing_cells.has(key):
			continue
		var cost = int(search.costs[key])
		var hp = int(firing_cells[key])
		if cost<best_cost or (cost==best_cost and hp<best_hp):
			best_cost = cost
			best_hp = hp
			best_cell = key
	if best_cell.is_empty():
		return {}
	var route = Hex.route(search,Hex.cell(best_cell))
	var prefix: Array[Vector3i] = []
	var spent = 0
	for cell in route:
		var cost = Hex.terrain_cost(map,cell)
		if spent+cost>int(actor.movement):
			break
		prefix.append(cell)
		spent += cost
	return {"path":prefix,"target_id":"","cost":spent}

# Forecast the next enemy activation using current occupancy and normal attacks.
# This is potential reach, not a promise that AI will choose a particular target.
static func threat_cells(map: Dictionary, actor: Dictionary, units: Array, action: Dictionary) -> Dictionary:
	var result = {}
	if actor.is_empty() or int(actor.get("hp",0)) <= 0:
		return result
	var positions = Hex.search(map,actor.cell,int(actor.movement),occupied(units,str(actor.id)))
	var offsets = Hex.cells(int(action.range_max)).filter(func(offset): return Hex.distance(Vector3i.ZERO,offset)>=int(action.range_min))
	for origin_key in positions.costs:
		var origin = Hex.cell(origin_key)
		for offset in offsets:
			var target: Vector3i = origin+offset
			if Hex.contains(map,target):
				result[Hex.key(target)] = true
	return result

# Predict independent ordinary attacks after the selected unit occupies its destination.
static func landing_threats(map: Dictionary, units: Array, mover: Dictionary, destination: Vector3i) -> Array[String]:
	var threats: Array[String] = []
	var local_units = units.filter(func(u): return u.get("layer","")==mover.get("layer",""))
	var blocked = occupied(local_units, mover.id)
	blocked[Hex.key(destination)] = true
	for enemy in local_units:
		if enemy.faction!="ENEMY" or enemy.hp<=0:
			continue
		var action = preload("res://core/catalog.gd").action(enemy)
		if enemy.mp<action.mp_cost or Hex.distance(enemy.cell,destination)>enemy.movement+action.range_max:
			continue
		var positions = Hex.search(map,enemy.cell,enemy.movement,blocked)
		for origin in positions.costs:
			var distance = Hex.distance(Hex.cell(origin),destination)
			if distance>=action.range_min and distance<=action.range_max:
				threats.append("%s（射程 %d–%d 格）" % [enemy.name,action.range_min,action.range_max])
				break
	return threats

static func damage_for(actor: Dictionary, target: Dictionary, action: Dictionary) -> int:
	var magic = action.get("damage_type","physical")=="magic"
	var bonus = int(actor.get("magic_bonus" if magic else "attack_bonus",0))
	var defense = int(target.get("resistance" if magic else "defense",0))+int(target.get("guard",0))
	return maxi(1,int(action.get("damage",0))+bonus-defense)
