extends RefCounted
const Catalog = preload("res://core/catalog.gd")
static func nodes() -> Dictionary:
	return Catalog.data().get("campaign",{})
static func has(id: String) -> bool:
	return nodes().has(id)
static func unlocked(id: String, progress: Dictionary) -> bool:
	if not has(id): return false
	var previous = str(nodes()[id].previous)
	return previous.is_empty() or bool(progress.get(previous,{}).get("completed",false))
static func next_id(progress: Dictionary) -> String:
	for id in nodes():
		if unlocked(id,progress) and not progress.get(id,{}).get("completed",false): return id
	return str(nodes().keys()[0]) if not nodes().is_empty() else ""
static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	for id in value:
		if not has(id) or not value[id] is Dictionary: return false
		var row = value[id]
		if not row.get("completed") is bool or not row.get("rewarded") is bool: return false
		var count = row.get("clears",-1)
		if not (count is int or count is float) or not is_finite(float(count)) or count<1 or count!=floor(count): return false
		if row.completed and not row.rewarded: return false
		if not unlocked(id,value): return false
	return true
static func level(id: String) -> Dictionary:
	var row = nodes()[id]
	var result = {"levelId":id,"name":row.name,"mapId":row.map_id,"playerIds":row.pool.duplicate(),
		"enemyIds":row.enemies.duplicate(),"enemyLevels":row.enemy_levels.duplicate(),"deployLimit":row.deploy_limit,
		"requiredIds":row.required.duplicate(),"protectedIds":row.protected.duplicate(),"loseCondition":row.loss,
		"winCondition":row.win,"turnLimit":row.turn_limit}
	if row.win=="CHEST_AND_ALL":
		result.requiredChest = row.chest
		result.requiredTreasure = row.treasure
	if row.win=="REACH":
		result.goalCell = row.goal.duplicate()
		result.goalRadius = row.goal_radius
		result.goalUnitId = row.goal_unit
	return result
