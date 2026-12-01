extends Node2D
const Hex = preload("res://core/hex_rules.gd")
const TYPES = ["PLAIN","FOREST","SWAMP","HILLS","MOUNTAIN","WATER"]
var map: Dictionary = {}
var cells: Array = []
var atlas: Texture2D
func _draw() -> void:
	if atlas==null: return
	for cell in cells:
		var index = TYPES.find(map.terrains.get(Hex.key(cell),"PLAIN"))
		var at = Hex.to_pixel(cell,56.0)
		if map.get("environment","")=="cave":
			draw_cave_tile(cell,at,index)
			continue
		draw_texture_rect_region(atlas,Rect2(at-Vector2(64,72),Vector2(128,144)),Rect2(Vector2(index*128,0),Vector2(128,144)))

func draw_cave_tile(cell: Vector3i, at: Vector2, terrain: int) -> void:
	var seed_value=absi(hash(cell))
	var stone=Color("4b4b56").lightened((seed_value%9)*0.009)
	var rim=PackedVector2Array()
	for i in 6:rim.append(at+Vector2.from_angle(deg_to_rad(60*i-30))*55)
	draw_colored_polygon(rim,stone)
	rim.append(rim[0])
	draw_polyline(rim,Color("686574"),1.6,true)
	var seam=at+Vector2(seed_value%27-13,seed_value%19-9)
	draw_polyline(PackedVector2Array([seam+Vector2(-25,-4),seam,seam+Vector2(13,7),seam+Vector2(22,6)]),Color("393941"),1.5,true)
	if terrain in [3,4]:
		var h=40 if terrain==4 else 15
		for dx in [-18,13]:
			var foot=at+Vector2(dx,12+dx*.2)
			var peak=foot+Vector2(6,-h)
			draw_colored_polygon(PackedVector2Array([foot+Vector2(-17,3),peak,foot]),Color("8a8493"))
			draw_colored_polygon(PackedVector2Array([foot,peak,foot+Vector2(15,3)]),Color("55505f"))
