extends Control
const Hex=preload("res://core/hex_rules.gd")
const Board=preload("res://ui/hex_board.gd")
signal cell_chosen(cell: Vector3i)
var briefing=false
var show_deployment=false
func route_color(i:int)->Color:
 return Color("f2ce82") if i%2==0 else Color("98e3d0")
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
 if app==null or app.board.map.is_empty():return
 var cells=Hex.map_cells(app.board.map);var bounds=Rect2();var first=true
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
  draw_colored_polygon(poly,Board.COLORS.get(app.board.map.terrains.get(key,"PLAIN"),Board.COLORS.PLAIN))
  points.append({"cell":c,"at":at})
  if show_deployment and app.board.map.get("spawnPoints",{}).has(key):
   var ally=app.board.map.spawnPoints[key]=="PLAYER"
   draw_circle(at,clampf(radius*0.45,2,5),Color("83d8ed") if ally else Color("ec907c"))
  if app.board.objective_cells.has(key):draw_arc(at,radius*0.7,0,TAU,12,Color("eee0ac"),2)
  if app.board.map.get("chests",{}).has(key) and not app.battle.opened_chests.has(key):draw_rect(Rect2(at-Vector2(4,3),Vector2(8,6)),Color("d3ac67"))
 if briefing:
  var routes=app.board.map.get("briefingRoutes",[])
  for i in routes.size():
   var line=PackedVector2Array()
   for key in routes[i].cells:
    line.append(offset+Hex.to_pixel(Hex.cell(key),radius))
   if line.size()<2:continue
   draw_polyline(line,Color("282920"),5,true)
   draw_polyline(line,route_color(i),2.5,true)
   var middle=line[line.size()/2]
   draw_circle(middle,12,Color("252b29"))
   draw_string(ThemeDB.fallback_font,middle+Vector2(-6,6),String.chr(65+i),HORIZONTAL_ALIGNMENT_LEFT,-1,17,route_color(i))
   if i==0:
    for marker in [[line[0],"起點"],[line[-1],"撤離"]]:
     var pos:Vector2=marker[0]
     var caption=pos+Vector2(-18,-10)
     draw_string_outline(get_theme_default_font(),caption,marker[1],HORIZONTAL_ALIGNMENT_LEFT,-1,18,4,Color("242421"))
     draw_string(get_theme_default_font(),caption,marker[1],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
 for key in app.board.portal_cells:
  var at=offset+Hex.to_pixel(Hex.cell(key),radius)
  draw_circle(at,maxf(5,radius*.6),Color("2e2836"))
  draw_arc(at,maxf(5,radius*.6),0,TAU,12,Color("e3bffa"),2)
 for unit in app.board.units:
  if unit.hp<=0:continue
  var at=offset+Hex.to_pixel(unit.cell,radius)
  draw_circle(at,maxf(4,radius*0.52),Color("287c9c") if unit.faction=="PLAYER" else Color("b84f4c"))
  draw_arc(at,maxf(4,radius*0.52),0,TAU,16,Color("e7e5d5"),1.2)
func _gui_input(event):
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var cell=Hex.from_pixel(event.position-offset,radius)
  if Hex.contains(app.board.map,cell):cell_chosen.emit(cell)
  accept_event()
