extends RefCounted
const Catalog = preload("res://core/catalog.gd")
const Saves = preload("res://core/battle_save.gd")
const Campaign = preload("res://core/campaign.gd")
var campaign: Dictionary = {}
var intel: Array = []
var campaign_attempt: Dictionary = {}
const Progression = preload("res://core/progression.gd")
var progression: Dictionary = {}
var path: String
var inventory: Dictionary = {}
var loadouts: Dictionary = {}
var settled_ids: Dictionary = {}
var error = ""
var pending_ending: Dictionary = {}
var squad_presets: Dictionary = {}
func _init(file_path: String) -> void:
	path = file_path
	inventory = Catalog.data().starter_inventory.duplicate(true)
	loadouts = Catalog.data().default_loadouts.duplicate(true)
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary or (parsed.get("version")!=1 and parsed.get("version")!=2) or not parsed.get("settled_ids") is Dictionary or not valid_bag(parsed.get("inventory")) or not valid_loadouts(parsed.get("loadouts"),parsed.inventory):
			error = "隊伍存檔損毀，請保留原檔並恢復備份；暫停寫入。"
			return
		if not Campaign.valid(parsed.get("campaign",{})):
			error = "戰役進度無效；原檔保留並暫停寫入。"
			return
		if not valid_presets(parsed.get("squad_presets",{})):
			error = "編隊預設資料無效；原檔保留並暫停寫入。"
			return
		squad_presets = parsed.get("squad_presets",{}).duplicate(true)
		var reports = parsed.get("intel",[])
		if not reports is Array:
			error = "情報紀錄格式無效；暫停寫入。"
			return
		for id in reports:
			if not id is String or not Catalog.data().get("town_intel",{}).has(id) or intel.has(id):
				error = "情報紀錄無效；暫停寫入。"
				return
			intel.append(id)
		campaign = Catalog.normalize_numbers(parsed.get("campaign",{}))
		var attempt = parsed.get("campaign_attempt",{})
		if not attempt is Dictionary or (not attempt.is_empty() and (not attempt.get("level_id") is String or str(attempt.get("level_id","")).is_empty() or not attempt.get("battle_id") is String)):
			error = "戰役出擊紀錄無效；暫停寫入。"
			return
		campaign_attempt = attempt
		inventory = parsed.inventory
		if not Progression.valid(parsed.get("progression",{})):
			error = "隊伍經驗資料損毀；暫停寫入。"
			return
		progression = Catalog.normalize_numbers(parsed.get("progression",{}))
		for id in inventory: inventory[id] = int(inventory[id])
		loadouts = parsed.loadouts
		settled_ids = parsed.settled_ids
		var ending = parsed.get("pending_ending",{})
		if not ending is Dictionary or (not ending.is_empty() and (not settled_ids.has(ending.get("battle_id","")) or not (Catalog.data().get("chapter_rules",{}).has(ending.get("level_id","")) or Campaign.has(str(ending.get("level_id","")))))):
			error = "結尾劇情進度無效；暫停寫入。"
			return
		pending_ending = ending

static func valid_bag(value: Variant) -> bool:
	if not value is Dictionary: return false
	for id in value:
		if not Catalog.data().equipment.has(id) and not Catalog.data().items.has(id): return false
		if not Saves.integer(value[id],0,999999): return false
	return true

static func valid_loadouts(value: Variant, bag: Dictionary) -> bool:
	if not value is Dictionary: return false
	var allocated = {}
	for id in value:
		if not Catalog.roster_ids().has(id) or not value[id] is Dictionary: return false
		var unit = Catalog.player(id,Vector3i.ZERO)
		for slot in value[id]:
			var item_id = value[id][slot]
			var item = Catalog.data().equipment.get(item_id,{})
			if item.is_empty() or item.slot!=slot or not item.jobs.has(unit.job): return false
			allocated[item_id] = int(allocated.get(item_id,0))+1
	for id in allocated:
		if allocated[id]>int(bag.get(id,0)): return false
	return true

func equip(id: String, slot: String, item_id: String) -> String:
	if not error.is_empty(): return error
	var next = loadouts.duplicate(true)
	if not next.has(id): next[id] = {}
	if item_id.is_empty(): next[id].erase(slot)
	else: next[id][slot] = item_id
	if not valid_loadouts(next,inventory): return "職業不符或裝備數量不足。"
	var failure = save_payload(inventory,next,settled_ids)
	if failure.is_empty(): loadouts = next
	return failure

func claim(session: RefCounted) -> String:
	if not error.is_empty(): return error
	if session.phase!="RESULT" or session.result!="VICTORY": return "只有戰鬥勝利才能結算。"
	if settled_ids.has(session.battle_id):
		session.settled = true
		return ""
	if not pending_ending.is_empty(): return "請先完成上一場已結算的結尾劇情。"
	if not valid_bag(session.inventory) or not valid_loadouts(loadouts,session.inventory): return "戰鬥背包資料無效。"
	var cid = str(session.mission.get("levelId",""))
	if (Campaign.has(cid) and not Campaign.unlocked(cid,campaign)) or ((Campaign.has(cid) or not campaign.is_empty() or not campaign_attempt.is_empty()) and campaign_attempt.get("battle_id","")!=session.battle_id): return "這場戰役已失效或尚未解鎖，不能結算。"
	var next_campaign = campaign.duplicate(true)
	var bag = session.inventory.duplicate(true)
	var granted = {}
	if Campaign.has(cid):
		var record = next_campaign.get(cid,{"clears":0,"completed":false,"rewarded":false})
		if not record.rewarded:
			var reward = Campaign.nodes()[cid]
			bag[reward.reward] = int(bag.get(reward.reward,0))+int(reward.reward_count)
			granted[reward.reward] = int(reward.reward_count)
			record.rewarded = true
		record.clears = int(record.clears)+1
		next_campaign[cid] = record
	if not valid_bag(bag): return "結算後背包超出容量，請先整理。"
	var next = settled_ids.duplicate()
	next[session.battle_id] = true
	var next_progress = progression.duplicate(true)
	var results = {}
	for id in session.pending_exp:
		if not Catalog.roster_ids().has(id) or not session.allowed_ids.has(id) or not Saves.integer(session.pending_exp[id],0,999999): return "戰鬥經驗資料無效。"
		var before = int(next_progress.get(id,0))
		var after = mini(Progression.threshold(20),before+int(session.pending_exp[id]))
		next_progress[id] = after
		results[id] = {"before":before,"after":after,"gained":after-before}
	var ending = pending_ending.duplicate(true)
	if Catalog.data().get("chapter_rules",{}).has(cid) or Campaign.has(cid):
		ending = {"battle_id":session.battle_id,"level_id":session.mission.levelId}
	var failure = save_payload(bag,loadouts,next,next_progress,ending,next_campaign)
	if failure.is_empty():
		inventory = bag
		campaign = next_campaign
		settled_ids = next
		progression = next_progress
		session.campaign_reward = granted
		session.experience_results = results
		session.settled = true
		pending_ending = ending
	return failure

func save_payload(bag: Dictionary, gear: Dictionary, ids: Dictionary, experience: Variant = null, ending: Variant = null, campaign_state: Variant = null, attempt: Variant = null, reports: Variant = null, presets: Variant = null) -> String:
	return Saves.write_json(path,{"version":2,"squad_presets":squad_presets if presets==null else presets,"intel":intel if reports==null else reports,"campaign":campaign if campaign_state==null else campaign_state,"campaign_attempt":campaign_attempt if attempt==null else attempt,"inventory":bag,"loadouts":gear,"settled_ids":ids,"progression":progression if experience==null else experience,"pending_ending":pending_ending if ending==null else ending})

static func valid_presets(value: Variant) -> bool:
	if not value is Dictionary or value.size()>8:return false
	for title in value:
		if not title is String or title.strip_edges()!=title or title.is_empty() or title.length()>24 or "\n" in title or "\r" in title:return false
		var ids=value[title]
		if not ids is Array or ids.is_empty() or ids.size()>Catalog.roster_ids().size():return false
		var seen=[]
		for id in ids:
			if not id is String or not Catalog.roster_ids().has(id) or seen.has(id):return false
			seen.append(id)
	return true

func save_preset(title: String, ids: Array, previous: String = "") -> String:
	if not error.is_empty():return error
	var next=squad_presets.duplicate(true)
	if not previous.is_empty() and previous!=title:
		if next.has(title):return "已有同名編隊，請使用其他名稱。"
		next.erase(previous)
	next[title]=ids.duplicate()
	if not valid_presets(next):return "請輸入 1–24 字名稱並選擇不重複角色；最多保存 8 組。"
	var failure=save_payload(inventory,loadouts,settled_ids,null,null,null,null,null,next)
	if failure.is_empty():squad_presets=next
	return failure

func delete_preset(title: String) -> String:
	if not error.is_empty():return error
	var next=squad_presets.duplicate(true);next.erase(title)
	var failure=save_payload(inventory,loadouts,settled_ids,null,null,null,null,null,next)
	if failure.is_empty():squad_presets=next
	return failure

func equip_loadout(id: String, gear: Dictionary) -> String:
	if not error.is_empty():return error
	if not Catalog.roster_ids().has(id):return "未知角色。"
	var next=loadouts.duplicate(true);next[id]=gear.duplicate()
	if not valid_loadouts(next,inventory):return "職業不符或裝備數量不足。"
	var failure=save_payload(inventory,next,settled_ids)
	if failure.is_empty():loadouts=next
	return failure

func finish_ending() -> String:
	if not error.is_empty(): return error
	var next = campaign.duplicate(true)
	var id = str(pending_ending.get("level_id",""))
	if Campaign.has(id):
		if not next.has(id): return "缺少已結算的戰役紀錄。"
		next[id].completed = true
	var failure = save_payload(inventory,loadouts,settled_ids,null,{},next,{})
	if failure.is_empty():
		pending_ending = {}
		campaign = next
		campaign_attempt = {}
	return failure

func begin_campaign(session: RefCounted) -> String:
	if not error.is_empty(): return error
	var id = str(session.mission.get("levelId",""))
	if not pending_ending.is_empty() or (Campaign.has(id) and not Campaign.unlocked(id,campaign)): return "請先完成前置關卡與結尾劇情。"
	var attempt = {"level_id":id,"battle_id":session.battle_id}
	var failure = save_payload(inventory,loadouts,settled_ids,null,null,null,attempt)
	if failure.is_empty(): campaign_attempt = attempt
	return failure

func abandon_campaign() -> String:
	if not error.is_empty(): return error
	if not pending_ending.is_empty(): return "請先完成已結算的結尾。"
	var failure = save_payload(inventory,loadouts,settled_ids,null,null,null,{})
	if failure.is_empty(): campaign_attempt = {}
	return failure

func learn_intel(id: String) -> String:
	if not error.is_empty(): return error
	if not Catalog.data().get("town_intel",{}).has(id): return "未知情報。"
	if intel.has(id): return ""
	var next = intel.duplicate()
	next.append(id)
	var failure = save_payload(inventory,loadouts,settled_ids,null,null,null,null,next)
	if failure.is_empty(): intel=next
	return failure
