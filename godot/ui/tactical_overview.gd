extends Control
const Hex=preload("res://core/hex_rules.gd")
const Board=preload("res://ui/hex_board.gd")
signal cell_chosen(cell: Vector3i)
var app
var points=[]
var radius=10.0
var offset=Vector2.ZERO
func _ready():
 mouse_filter=Control.MOUSE_FILTER_STOP
 custom_minimum_size=Vector2(460,400)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 size_flags_vertical=Control.SIZE_EXPAND_FILL
 resized.connect(queue_redraw)
func _draw():
 if app==null or app.battle.map.is_empty():return
 var cells=Hex.map_cells(app.battle.map);var bounds=Rect2();var first=true
 for c in cells:
  var p=Hex.to_pixel(c,1.0)
  if first:bounds=Rect2(p,Vector2.ZERO);first=false
  else:bounds=bounds.expand(p)
 radius=minf((size.x-34)/(bounds.size.x+2),(size.y-34)/(bounds.size.y+2))
 offset=size*0.5-bounds.get_center()*radius
 points.clear()
 for c in cells:
  var key=Hex.key(c)
  var at=offset+Hex.to_pixel(c,radius)
  var poly=PackedVector2Array()
  for i in range(6):poly.append(at+Vector2(cos(deg_to_rad(60*i-30)),sin(deg_to_rad(60*i-30)))*radius*0.94)
  draw_colored_polygon(poly,Board.COLORS.get(app.battle.map.terrains.get(key,"PLAIN"),Board.COLORS.PLAIN))
  points.append({"cell":c,"at":at})
  if app.board.objective_cells.has(key):draw_arc(at,radius*0.7,0,TAU,12,Color("eee0ac"),2)
  if app.battle.map.get("chests",{}).has(key) and not app.battle.opened_chests.has(key):draw_rect(Rect2(at-Vector2(4,3),Vector2(8,6)),Color("d3ac67"))
 for unit in app.battle.units:
  if unit.hp<=0:continue
  var at=offset+Hex.to_pixel(unit.cell,radius)
  draw_circle(at,maxf(4,radius*0.52),Color("287c9c") if unit.faction=="PLAYER" else Color("b84f4c"))
  draw_arc(at,maxf(4,radius*0.52),0,TAU,16,Color("e7e5d5"),1.2)
func _gui_input(event):
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var cell=Hex.from_pixel(event.position-offset,radius)
  if Hex.contains(app.battle.map,cell):cell_chosen.emit(cell)
  accept_event()
