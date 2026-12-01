extends SceneTree
const Campaign = preload("res://core/campaign.gd")
const Party = preload("res://core/party_store.gd")
const Store = preload("res://core/data_store.gd")
const Session = preload("res://core/battle_session.gd")
const Mission = preload("res://core/mission_rules.gd")
const Saves = preload("res://core/battle_save.gd")
var checks = 0
var failures = 0
var store
var party
func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(title)
func fixture(id: String):
	var level = Campaign.level(id)
	var ids = Mission.required(level)
	for candidate in level.playerIds:
		if ids.size()<level.deployLimit and not ids.has(candidate): ids.append(candidate)
	var s = Session.new()
	check(s.prepare(store.map_by_id(level.mapId),ids,level.enemyIds,level).is_empty(),"prepare "+id)
	s.inventory = party.inventory.duplicate(true)
	s.loadouts = party.loadouts.duplicate(true)
	s.progression = party.progression.duplicate(true)
	s.auto_deploy()
	check(s.start().is_empty(),"start "+id)
	return s
func win(s) -> void:
	if s.mission.winCondition=="CHEST_AND_ALL":
		s.get_unit(s.allowed_ids[0]).cell = Vector3i.ZERO
		check(s.open_chest(s.allowed_ids[0],Vector3i.ZERO),"real chest")
	if s.mission.winCondition=="REACH":
		var other = s.get_unit("player_swordsman_01")
		var original = other.cell
		var goal = s.mission.goalCell
		other.cell = Vector3i(goal[0],goal[1],goal[2])
		s.settle()
		check(Mission.evaluate(s.mission,s.units,s.turn,s.defeated_ids,true).result.is_empty(),"wrong unit cannot exit even at round end")
		other.cell = original
		s.get_unit(s.mission.goalUnitId).cell = Vector3i(goal[0],goal[1],goal[2])
	else:
		for u in s.units:
			if u.faction=="ENEMY": u.hp=0
	s.settle()
	check(s.result.is_empty(),"objective waits for round end")
	s.end_player_turn()
	for unit in s.units:
		if unit.faction=="ENEMY": unit.acted=true
	s.next_round()
	check(s.result=="VICTORY","objective victory")
func _initialize() -> void:
	var dir = OS.get_environment("HEX_TACTICS_TEST_DIR")
	store = Store.new(dir.path_join("campaign-library.json"))
	party = Party.new(dir.path_join("campaign-party.json"))
	check(Campaign.nodes().size()==4,"four missions")
	check(Campaign.unlocked("campaign_rally",{}) and not Campaign.unlocked("campaign_treasure",{}),"initial locks")
	for id in Campaign.nodes():
		check(store.validate_level(Campaign.level(id)).is_empty(),"valid authored mission")
		var s = fixture(id)
		check(party.begin_campaign(s).is_empty(),"register attempt")
		var before = party.inventory.duplicate(true)
		win(s)
		before = s.inventory.duplicate(true)
		check(party.claim(s).is_empty(),"atomic claim")
		var reward = Campaign.nodes()[id]
		check(int(party.inventory.get(reward.reward,0))==int(before.get(reward.reward,0))+reward.reward_count,"first clear reward")
		check(not party.campaign[id].completed and not party.pending_ending.is_empty(),"ending gates completion")
		var snapshot = party.inventory.duplicate(true)
		party = Party.new(party.path)
		check(party.error.is_empty() and party.claim(s).is_empty() and party.inventory==snapshot,"restart duplicate claim")
		check(party.finish_ending().is_empty(),"finish ending")
		party = Party.new(party.path)
		check(party.campaign[id].completed and party.campaign_attempt.is_empty(),"completion persisted")
	check(party.campaign.size()==4,"whole chapter cleared")
	var escort = fixture("campaign_lynn")
	var level = escort.mission
	var hero = level.goalUnitId
	check(Mission.required(level)==[hero],"Lynn required without forcing other characters")
	check(Campaign.unlocked("campaign_lynn",{"campaign_rally":{"completed":true}}) and Campaign.unlocked("campaign_treasure",{"campaign_rally":{"completed":true}}),"parallel missions after rally")
	check(Mission.selection_errors(Campaign.level("campaign_treasure"),["player_swordsman_01",hero]).is_empty(),"Lynn still selectable after delivery and reload")
	check(Mission.evaluate(level,escort.units,level.turnLimit,{},false).result=="","last round remains playable")
	check(Mission.evaluate(level,escort.units,level.turnLimit,{},true).result=="DEFEAT","missed courier deadline")
	escort.get_unit(hero).hp=0
	escort.settle()
	check(escort.result=="DEFEAT","courier down")
	var replay = fixture("campaign_rally")
	party.begin_campaign(replay)
	var potion = party.inventory.get("potion",0)
	win(replay)
	potion = replay.inventory.get("potion",0)
	check(party.claim(replay).is_empty() and party.inventory.get("potion",0)==potion,"replay no first reward")
	check(party.finish_ending().is_empty() and party.campaign.campaign_rally.clears==2,"repeat record")
	var abandoned = fixture("campaign_rally")
	party.begin_campaign(abandoned)
	var bag = party.inventory.duplicate(true)
	abandoned.inventory.potion = 0
	check(party.abandon_campaign().is_empty() and party.inventory==bag,"abandon does not consume persistent items")
	win(abandoned)
	check(not party.claim(abandoned).is_empty(),"stale attempt rejected")
	var loss = fixture("campaign_retreat")
	party.begin_campaign(loss)
	loss.get_unit("player_mage_01").hp=0
	loss.settle()
	check(loss.result=="DEFEAT" and not party.claim(loss).is_empty(),"protected death gives no rewards")
	check(loss.rewind_to(1) and loss.get_unit("player_mage_01").hp>0,"defeat rewind")
	var free_battle = fixture("campaign_rally")
	free_battle.mission.levelId = "level_default"
	check(party.begin_campaign(free_battle).is_empty() and party.campaign_attempt.battle_id==free_battle.battle_id,"free play invalidates prior campaign snapshot")
	win(loss)
	check(not party.claim(loss).is_empty(),"free play replaces prior campaign settlement rights")
	var bad = party.campaign.duplicate(true)
	bad.campaign_rally.completed=false
	check(not Campaign.valid(bad),"invalid dependency progress rejected")
	var broken = Party.new(dir.path_join("campaign-blocked.json"))
	var trial = fixture("campaign_rally")
	check(broken.begin_campaign(trial).is_empty(),"blocked write fixture")
	DirAccess.make_dir_absolute(broken.path+".bak")
	win(trial)
	check(not broken.claim(trial).is_empty() and broken.campaign.is_empty() and not trial.settled,"failed transaction no partial reward")
	var legacy_path = dir.path_join("campaign-legacy.json")
	Saves.write_json(legacy_path,{"version":1,"inventory":party.inventory,"loadouts":party.loadouts,"settled_ids":{}})
	var legacy = Party.new(legacy_path)
	check(legacy.error.is_empty() and legacy.campaign.is_empty(),"v1 migration retains party")
	check(legacy.equip("player_swordsman_01","weapon","").is_empty(),"migration can write v2")
	check(Party.new(legacy_path).error.is_empty(),"v2 reload")
	print("Campaign: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
