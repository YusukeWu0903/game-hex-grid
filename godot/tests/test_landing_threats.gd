extends SceneTree
const Rules=preload("res://core/battle_rules.gd")
const Catalog=preload("res://core/catalog.gd")
const Hex=preload("res://core/hex_rules.gd")
var failures=0
func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)
func pos(x:int)->Vector3i:return Vector3i(x,-x,0)
func _initialize():
	var map={"radius":5,"explicitFootprint":true,"terrains":{}}
	for x in range(6):map.terrains[Hex.key(pos(x))]="PLAIN"
	var lynn=Catalog.player("player_archer_01",pos(1))
	var sword=Catalog.enemy("enemy_swordsman_base",0,pos(0))
	sword.movement=2
	var units=[lynn,sword]
	var before=units.duplicate(true)
	check(Rules.landing_threats(map,units,lynn,pos(3)).size()==1,"enemy moves through vacated tile")
	check(units==before,"forecast preserves both units")
	check(Rules.landing_threats(map,units,lynn,pos(4)).is_empty(),"outside reach")
	var bow=Catalog.enemy("enemy_archer_base",1,pos(0))
	check(Rules.landing_threats(map,[lynn,bow],lynn,pos(1)).is_empty(),"destination blocks passage to firing position")
	bow.cell=pos(5)
	check(Rules.landing_threats(map,[lynn,sword,bow],lynn,pos(3)).size()==2,"two distinct attackers")
	bow.layer="cave"
	check(Rules.landing_threats(map,[lynn,bow],lynn,pos(3)).is_empty(),"cross-layer enemies excluded")
	var mage=Catalog.enemy("enemy_mage_base",2,pos(0))
	mage.mp=0
	check(Rules.landing_threats(map,[lynn,mage],lynn,pos(2)).is_empty(),"ordinary attack requires MP")
	map.terrains[Hex.key(pos(1))]="FOREST"
	check(Rules.landing_threats(map,units,lynn,pos(3)).is_empty(),"terrain consumes movement")
	print("Landing threat checks: ",failures," failures")
	quit(1 if failures else 0)
