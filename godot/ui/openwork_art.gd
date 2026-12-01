extends RefCounted
static var cache = {}
const BASES = {"paper_base": [34,154,707,700], "leather_base": [795,163,686,689]}
const REGIONS = {"party": [32, 34, 445, 472], "bag": [540, 82, 450, 402], "intel": [1069, 88, 432, 367], "paper": [30, 713, 451, 118], "leather": [535, 709, 460, 119], "sheet": [1059, 592, 445, 335]}
const ACTIONS = {"MOVE": [54, 97, 324, 349], "ATTACK": [428, 52, 311, 414], "SKILL": [879, 40, 173, 433], "WAIT": [1237, 77, 217, 368], "CANCEL": [45, 595, 297, 333], "ITEM": [435, 571, 267, 376], "CHEST": [775, 615, 361, 296], "SHIELD": [1193, 566, 301, 398]}
static func texture(id: String) -> Texture2D:
 if cache.has(id): return cache[id]
 var action=ACTIONS.has(id)
 var base=BASES.has(id)
 var values=BASES[id] if base else (ACTIONS[id] if action else REGIONS.get(id,REGIONS.paper))
 var tex=AtlasTexture.new()
 tex.atlas=load("res://assets/ui/openwork/actions.png" if action else "res://assets/ui/openwork/atlas.png")
 if base:tex.atlas=load("res://assets/ui/openwork/button_bases.png")
 tex.region=Rect2(values[0],values[1],values[2],values[3])
 tex.filter_clip=true
 cache[id]=tex
 return tex
static func button_base(id: String, tint: Color = Color.WHITE) -> StyleBoxTexture:
 var atlas=texture(id)
 var result=StyleBoxTexture.new()
 result.texture=atlas.atlas
 result.region_rect=atlas.region
 result.modulate_color=tint
 for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:result.set_content_margin(side,8)
 return result
static func style(id: String = "paper") -> StyleBoxTexture:
 var s=StyleBoxTexture.new()
 var atlas=texture(id)
 s.texture=atlas.atlas
 s.region_rect=atlas.region
 for side in [SIDE_LEFT,SIDE_RIGHT]:
  s.set_texture_margin(side,12 if id!="sheet" else 20)
  s.set_content_margin(side,20)
 for side in [SIDE_TOP,SIDE_BOTTOM]:
  s.set_texture_margin(side,8)
  s.set_content_margin(side,9 if id!="sheet" else 20)
 return s
static func portrait(unit: Dictionary) -> Texture2D:
 var shared={"player_archer_02":"player_archer_01","player_mage_02":"player_mage_01","player_knight_02":"player_knight_01"}
 var id=shared.get(unit.get("id",""),unit.get("id",""))
 var path="res://assets/portraits/%s.png" % id
 if not ResourceLoader.exists(path): path="res://assets/portraits/%s_%s.png" % [unit.get("job","swordsman"),str(unit.get("faction","PLAYER")).to_lower()]
 if not ResourceLoader.exists(path): return texture("party")
 if cache.has(path): return cache[path]
 var original=load(path)
 var bounds=original.get_image().get_used_rect()
 var tex=AtlasTexture.new();tex.atlas=original
 tex.region=Rect2(bounds.position,Vector2(bounds.size.x,bounds.size.y*0.54))
 cache[path]=tex
 return tex
