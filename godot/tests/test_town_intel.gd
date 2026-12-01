extends SceneTree
const Party=preload("res://core/party_store.gd")
const Saves=preload("res://core/battle_save.gd")
var checks=0
var failures=0
func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(title)
func _initialize() -> void:
	var dir=OS.get_environment("HEX_TACTICS_TEST_DIR")
	var party=Party.new(dir.path_join("town-party.json"))
	check(party.intel.is_empty(),"new journal")
	check(not party.learn_intel("missing").is_empty() and party.intel.is_empty(),"unknown report rejected")
	check(party.learn_intel("intel_ruins").is_empty(),"learn report")
	check(Party.new(party.path).intel==["intel_ruins"],"reload journal")
	var timestamp=FileAccess.get_modified_time(party.path)
	check(party.learn_intel("intel_ruins").is_empty() and FileAccess.get_modified_time(party.path)==timestamp,"idempotent no write")
	check(party.equip("player_swordsman_01","weapon","").is_empty() and Party.new(party.path).intel==["intel_ruins"],"equipment save retains journal")
	var blocked=Party.new(dir.path_join("town-blocked.json"))
	check(blocked.learn_intel("intel_watch").is_empty(),"failure fixture")
	DirAccess.make_dir_absolute(blocked.path+".bak")
	check(not blocked.learn_intel("intel_ruins").is_empty() and blocked.intel==["intel_watch"],"write failure does not reveal map")
	var legacy=dir.path_join("town-legacy.json")
	Saves.write_json(legacy,{"version":2,"inventory":party.inventory,"loadouts":party.loadouts,"settled_ids":{}})
	check(Party.new(legacy).error.is_empty() and Party.new(legacy).intel.is_empty(),"older v2 defaults empty journal")
	var invalid=JSON.parse_string(FileAccess.get_file_as_string(party.path))
	invalid.intel=["missing"]
	Saves.write_json(dir.path_join("town-invalid.json"),invalid)
	check(not Party.new(dir.path_join("town-invalid.json")).error.is_empty(),"corrupt journal blocked")
	print("Town intel: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
