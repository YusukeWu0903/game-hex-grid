extends SceneTree
const Catalog=preload("res://core/catalog.gd")
const Rules=preload("res://core/battle_rules.gd")
const Session=preload("res://core/battle_session.gd")
const Store=preload("res://core/data_store.gd")
const Save=preload("res://core/battle_save.gd")
var failures=0
var checks=0
func check(ok:bool,title:String):
	checks+=1
	if not ok: failures+=1;push_error(title)
func _initialize():
	var bow=Catalog.player("player_archer_01",Vector3i.ZERO)
	var knight=Catalog.enemy("enemy_knight_base",0,Vector3i(2,-2,0))
	var action=Catalog.action(bow)
	var odds=Rules.forecast(bow,knight,action)
	check(odds.hit==85 and odds.critical==10,"archer against knight")
	var sword=Catalog.player("player_swordsman_01",Vector3i.ZERO)
	var guard=Catalog.enemy("enemy_heavy_guard",0,Vector3i(1,-1,0))
	guard.guard=3
	var shield=Rules.forecast(sword,guard,Catalog.action(sword))
	check(shield.hit==90 and shield.normal_damage==1 and shield.critical_damage==2,"armored target has low evasion and absorbs damage before crit")
	action.accuracy=-100;action.critical=100
	odds=Rules.forecast(bow,knight,action)
	check(odds.hit==10 and odds.critical==50,"chance caps")
	var db=Store.new(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("library.json"))
	var level=db.levels[1]
	var s=Session.new()
	check(s.prepare(db.map_by_id(level.mapId),level.playerIds,level.enemyIds,level).is_empty(),"prepare")
	s.auto_deploy();s.start()
	var mage=s.get_unit("player_mage_01")
	var enemy=s.get_unit("enemy_0")
	var second=s.get_unit("enemy_1")
	mage.cell=Vector3i.ZERO;enemy.cell=Vector3i(2,-2,0);second.cell=Vector3i(2,-1,-1)
	var skill=Catalog.action(mage,true)
	var original=s.units.duplicate(true)
	var observed={}
	var mixed=false
	for seed_value in range(100):
		s.units=original.duplicate(true)
		mage=s.get_unit("player_mage_01");enemy=s.get_unit("enemy_0")
		s.rng.seed=seed_value
		var state=s.rng.state
		Rules.forecast(mage,enemy,skill)
		check(s.rng.state==state,"read-only odds")
		var hp=enemy.hp
		var mp=mage.mp
		var first=s.resolve_attack(mage,enemy,skill)
		observed[Rules.impact_text(first.damage,first.landed,first.critical)]=true
		mixed=mixed or first.hits[0].landed!=first.hits[1].landed
		check(mage.mp==mp-skill.mp_cost and mage.acted and enemy.hp==hp-first.damage,"cost once and damage applied")
		var after=s.rng.state
		check(not s.resolve_attack(mage,enemy,skill).ok and s.rng.state==after,"invalid repeat consumes nothing")
		s.rng.state=state;s.units=original.duplicate(true)
		check(s.resolve_attack(s.get_unit("player_mage_01"),s.get_unit("enemy_0"),skill)==first,"same state reproduces every target")
	check(mixed and observed.has("MISS") and observed.size()>=3,"mixed area outcomes with misses and criticals")
	s.units=original;s.history.clear();s.capture_round()
	var original_state=s.rng.state
	var strike=s.resolve_attack(s.get_unit("player_mage_01"),s.get_unit("enemy_0"),skill)
	check(s.rewind_to(1) and s.rng.state==original_state,"rewind restores roll state")
	check(s.resolve_attack(s.get_unit("player_mage_01"),s.get_unit("enemy_0"),skill)==strike,"rewind repeats area outcomes")
	var saved=Session.new()
	saved.prepare(db.map_by_id(level.mapId),level.playerIds,level.enemyIds,level)
	saved.auto_deploy();saved.start();saved.rng.seed=910
	var decoded=Save.validate(JSON.parse_string(JSON.stringify(Save.snapshot(saved,level))))
	check(decoded.ok,"JSON save validates")
	if decoded.ok:
		var restored=Session.new()
		Save.restore(restored,decoded)
		var attacker=saved.get_unit("player_mage_01")
		var target=saved.get_unit("enemy_0")
		var move=Catalog.action(attacker,true)
		var a=Rules.roll_damage(attacker,target,move,saved.rng)
		var b=Rules.roll_damage(restored.get_unit(attacker.id),restored.get_unit(target.id),move,restored.rng)
		check(a==b and saved.rng.state==restored.rng.state,"next combat roll survives save/load")
	print("Combat odds: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
