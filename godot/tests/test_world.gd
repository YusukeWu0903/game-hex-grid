extends SceneTree
const Hex = preload("res://core/hex_rules.gd")
const Generator = preload("res://core/map_generator.gd")
const Editor = preload("res://core/map_editor.gd")
var checks = 0
var failures = 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var start = Time.get_ticks_msec()
	for radius in [1,4,12,24]:
		for seed_value in range(8):
			var map = Generator.generate(radius,seed_value,0.45)
			check(Generator.diagnose(map).errors.is_empty(),"generated connectivity and clusters")
			check(map.spawnPoints.size()==6,"six safe deployment cells")
			check(map == Generator.generate(radius,seed_value,0.45),"seed reproducibility")
			check(Hex.cells(radius).size()==1+3*radius*(radius+1),"hex cell count")
	var map = Generator.generate(4,37)
	var editor = Editor.new()
	var before = map.duplicate(true)
	editor.checkpoint(map)
	editor.paint(map,Vector3i.ZERO,"FOREST",2,false)
	map = editor.undo(map)
	check(map==before,"paint undo restores all terrain and spawns")
	map = editor.redo(map)
	check(map!=before,"redo restores paint")
	editor.checkpoint(map)
	editor.resize(map,1)
	check(Hex.validate_map(map).is_empty(),"shrink removes all out-of-bounds data")
	map = editor.undo(map)
	check(map.radius==4,"undo resize")
	var strip = {"mapId":"trail","name":"trail","radius":12,"explicitFootprint":true,"terrains":{"0,0,0":"PLAIN","1,-1,0":"FOREST","2,-2,0":"PLAIN"},"spawnPoints":{}}
	check(Hex.map_cells(strip).size()==3 and Hex.search(strip,Vector3i.ZERO,20).costs.size()==3,"sparse footprint limits pathfinding")
	editor.paint(strip,Vector3i.ZERO,"PLAIN",2,false)
	check(strip.terrains.size()==3 and Hex.terrain_cost(strip,Vector3i(0,1,-1))<0,"brush preserves footprint and plains")
	check(Generator.diagnose(strip).errors.is_empty(),"connected strip accepted")
	var valley = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/map_lynn_valley.json"))
	check(Generator.diagnose(valley).errors.is_empty(),"valley connectivity and terrain clusters")
	var bank_blocked = {}
	var woods_blocked = {}
	for c in Hex.map_cells(valley):
		if c.x + floori(c.z/2.0)==0:
			if c.z<=0: bank_blocked[Hex.key(c)]=true
			if c.z>=5: woods_blocked[Hex.key(c)]=true
	var start_cell = Vector3i(-12,12,0)
	var exit_key = "13,-13,0"
	var forest_cost = Hex.search(valley,start_cell,100,bank_blocked).costs.get(exit_key,-1)
	var bank_cost = Hex.search(valley,start_cell,100,woods_blocked).costs.get(exit_key,-1)
	check(bank_cost>=25 and forest_cost>bank_cost,"both crossings lead to exit and forest costs more")
	print("Valley route costs: bank %d, forest %d" % [bank_cost,forest_cost])
	var blank = {"mapId":"blank","name":"blank","radius":4,"terrains":{},"spawnPoints":{}}
	editor.paint(blank,Vector3i.ZERO,"FOREST",0,true)
	check(blank.terrains.size()==61,"flood fill")
	blank.terrains["0,0,0"]="WATER"
	check(not Generator.diagnose(blank).errors.is_empty(),"isolated water rejected")
	blank.terrains={}
	for d in Hex.DIRECTIONS: blank.terrains[Hex.key(d)]="MOUNTAIN"
	check(Generator.diagnose(blank).cells.has("0,0,0"),"enclosed land highlighted")
	print("World: %d checks, %d failures; %d ms" % [checks,failures,Time.get_ticks_msec()-start])
	quit(1 if failures else 0)
