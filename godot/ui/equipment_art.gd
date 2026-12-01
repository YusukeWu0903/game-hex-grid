extends RefCounted
const MAP={"iron_sword":0,"steel_sword":1,"longbow":2,"hunters_bow":3,"oak_staff":4,"ember_staff":5,"leather_armor":6,"plate_armor":7,"ward_robe":8,"vitality_ring":9,"mana_charm":10,"border_relic":11,"potion":12,"ether":13,"elixir":12,"bag":14,"base":15}
const ICON_SIZE = 120.0
static var cache={}
static func texture(id: String) -> Texture2D:
 if cache.has(id):return cache[id]
 var atlas=load("res://assets/ui/preparation/item_icons.png")
 var index=int(MAP.get(id,14));var cell=atlas.get_size()/4.0
 var t=AtlasTexture.new();t.atlas=atlas;t.region=Rect2(Vector2(index%4,index/4)*cell,cell);t.filter_clip=true
 cache[id]=t;return t
static func character_art(id: String, face_only: bool = false) -> Texture2D:
 var row: Dictionary=preload("res://core/catalog.gd").data().character_art.get(id,{})
 if row.is_empty():return null
 var path: String=row.face if face_only else row.portrait
 if not cache.has(path):
  cache[path]=load(path) if ResourceLoader.exists(path) else null
 return cache[path]

static func face(unit: Dictionary) -> Texture2D:
 var adopted=character_art(str(unit.id),true)
 if adopted!=null:return adopted
 var key="face_"+str(unit.id)
 if cache.has(key):return cache[key]
 var source=preload("res://ui/openwork_art.gd").portrait(unit)
 if not source is AtlasTexture:return source
 var t=AtlasTexture.new();t.atlas=source.atlas
 var bounds=source.atlas.get_image().get_used_rect()
 t.region=Rect2(Vector2(bounds.position)+Vector2(bounds.size.x*.22,0),Vector2(bounds.size.x*.68,bounds.size.y*.27))
 t.filter_clip=true;cache[key]=t;return t
static func image(parent, tex: Texture2D, rect: Rect2) -> TextureRect:
 var node=TextureRect.new();node.texture=tex;node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 node.position=rect.position;node.size=rect.size;node.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(node);return node
static func tile(parent, id: String, title: String, callback: Callable, selected: bool=false, dimensions: Vector2=Vector2(144,144)) -> Button:
 var b=Button.new();b.custom_minimum_size=dimensions;b.size=dimensions;b.tooltip_text=title;b.accessibility_name=title
 for state in ["normal","hover","pressed","disabled","focus"]:
  var s=StyleBoxFlat.new();s.bg_color=Color.TRANSPARENT
  if selected or state in ["hover","focus","pressed"]:s.set_border_width_all(2);s.border_color=Color("7e8c68")
  b.add_theme_stylebox_override(state,s)
 parent.add_child(b);b.pressed.connect(callback)
 var icon_rect=Rect2(Vector2((dimensions.x-ICON_SIZE)/2.0,(dimensions.y-27.0-ICON_SIZE)/2.0),Vector2.ONE*ICON_SIZE)
 image(b,texture("base"),icon_rect)
 if not id.is_empty():
  image(b,texture(id),icon_rect)
  var potion=preload("res://core/catalog.gd").data().items.get(id,{})
  if not potion.is_empty():
   var parts=PackedStringArray()
   for key in ["hp","mp"]:
    if potion[key]>0:parts.append("+%d %s" % [potion[key],key.to_upper()])
   var effect=Label.new()
   effect.text=" · ".join(parts)
   effect.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   effect.position=Vector2(0,icon_rect.end.y-30)
   effect.size=Vector2(dimensions.x,26)
   effect.add_theme_font_size_override("font_size",17)
   effect.add_theme_color_override("font_color",Color.WHITE)
   effect.add_theme_color_override("font_outline_color",Color("2d2720"))
   effect.add_theme_constant_override("outline_size",5)
   effect.mouse_filter=Control.MOUSE_FILTER_IGNORE
   b.add_child(effect)
 var label=Label.new();label.text=title;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.position=Vector2(0,dimensions.y-27);label.size=Vector2(dimensions.x,27);label.add_theme_font_size_override("font_size",18);label.add_theme_color_override("font_color",Color("393631"));label.add_theme_color_override("font_outline_color",Color("ded5c2"));label.add_theme_constant_override("outline_size",2);label.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(label)
 return b
