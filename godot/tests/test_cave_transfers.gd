extends SceneTree
const Session=preload("res://core/battle_session.gd")
const Saves=preload("res://core/battle_save.gd")
const Campaign=preload("res://core/campaign.gd")
const Hex=preload("res://core/hex_rules.gd")
const Rules=preload("res://core/battle_rules.gd")
const Catalog=preload("res://core/catalog.gd")
var failures=0
func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)
func finish_round(s):
	s.end_player_turn()
	for u in s.units:
		if u.faction=="ENEMY":u.acted=true
	check(s.next_round(),"round finished")
func saved(s):
	return Saves.validate(JSON.parse_string(JSON.stringify(Saves.snapshot(s,s.mission))))
func _initialize():
	var s=Session.new()
	var mission=Campaign.level("campaign_lynn")
	var map=JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/map_lynn_valley.json"))
	var lynn="player_archer_01"
	var escort="player_swordsman_01"
	check(s.prepare(map,[lynn,escort],mission.enemyIds,mission).is_empty(),"deploy")
	s.auto_deploy()
	check(s.start().is_empty(),"start")
	var gate=Vector3i(-11,11,0)
	check(not s.move_unit(lynn,gate).is_empty(),"gate reachable on turn one")
	check(s.wait_unit(lynn) and s.get_unit(lynn).get("layer","")=="","wait leaves unit at gate")
	var before=saved(s)
	check(before.ok,"pending save: "+before.message)
	if not before.ok:quit(1);return
	Saves.restore(s,before)
	var other_position=s.get_unit(escort).cell
	finish_round(s)
	var actor=s.get_unit(lynn)
	var cave=actor.get("layer","")
	check(cave=="map_lynn_cave" and actor.cell==Vector3i(-4,3,1) and not actor.acted,"arrival next player phase")
	check(s.get_unit(escort).cell==other_position and s.can_control(escort),"surface escort still active")
	check(s.local_units(cave).size()==1,"separate boards")
	check(not Rules.can_attack(s.get_unit("enemy_0"),actor,Catalog.action(s.get_unit("enemy_0"))),"cross-map attack forbidden")
	var after=saved(s)
	check(after.ok,"cave save and rewind frames: "+after.message)
	if not after.ok:quit(1);return
	Saves.restore(s,after)
	check(s.view_layer==cave,"view restored")
	check(s.wait_unit(lynn),"wait for return")
	s.get_unit(escort).cell=gate
	finish_round(s)
	check(s.get_unit(lynn).layer==cave and not s.get_unit(lynn).acted and not s.get_unit(lynn).has("pending_entry") and "占用" in s.transfer_report,"blocked transfer")
	s.get_unit(escort).cell=other_position
	s.wait_unit(lynn)
	finish_round(s)
	check(s.get_unit(lynn).layer=="" and s.get_unit(lynn).cell==gate,"return to surface")
	check(s.rewind_to(2) and s.get_unit(lynn).layer==cave,"rewind cave")
	check(s.rewind_to(1) and s.get_unit(lynn).get("layer","")=="" and not s.get_unit(lynn).has("pending_entry"),"rewind before entry")
	s.move_unit(lynn,gate)
	s.wait_unit(lynn)
	s.get_unit(lynn).hp=0
	s.settle()
	check(s.result=="DEFEAT" and s.get_unit(lynn).is_empty(),"escort killed before transfer")
	print("Cave transfers: ",failures," failures")
	quit(1 if failures else 0)

