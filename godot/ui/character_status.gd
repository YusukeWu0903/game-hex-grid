extends RefCounted
const Catalog = preload("res://core/catalog.gd")
const Prep = preload("res://core/preparation.gd")
const Growth = preload("res://core/progression.gd")
const Art = preload("res://ui/equipment_art.gd")
const Page = preload("res://ui/equipment_page.gd")

static func open_preparation(hub) -> void:
	var layout = Page.actor_canvas(hub,"status",func():open_preparation(hub))
	var party = hub.app.party
	var id = hub.app.party_selected
	var unit = Prep.unit(party,id,party.loadouts.get(id,{}))
	var stage: Control = layout.stage
	var plaque=Panel.new()
	plaque.position=Vector2(17,447)
	plaque.size=Vector2(148,118)
	plaque.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel",preload("res://ui/game_chrome.gd").surface(Color("38322ad8"),Color("968466")))
	stage.add_child(plaque)
	var name_label = Page.placed_text(stage,unit.name,Rect2(30,450,220,40),30)
	Page.light_text(name_label)
	Page.light_text(Page.placed_text(stage,"%s · Lv.%d" % [Catalog.data().jobs[unit.job].name,unit.level],Rect2(30,493,240,28),20))
	var gear = []
	for slot in Page.Slots:
		var item=unit.equipment.get(slot,"")
		if item!="":gear.append(Catalog.item_name(item))
	Page.light_text(Page.placed_text(stage,"、".join(gear),Rect2(30,522,420,36),18))
	var sheet=layout.canvas
	dashboard(sheet,unit,party.progression)
	var equip=Page.button(sheet,"調整裝備",func():Page.show(hub))
	equip.position=Vector2(1085,665)
	Page.skin_action(equip)

static func dashboard(sheet,unit:Dictionary,experience:Dictionary):
	ink(sheet,"角色狀態",704,148,510,37,32)
	var level=int(unit.level)
	var earned=int(experience.get(unit.id,0))-Growth.threshold(level)
	var goal=Growth.threshold(level+1)-Growth.threshold(level) if level<Growth.CAP else 0
	resource_row(sheet,"生命 HP",unit.hp,unit.max_hp,200,"78835c")
	resource_row(sheet,"魔力 MP",unit.mp,unit.max_mp,242,"5d7887")
	if unit.faction=="PLAYER":resource_row(sheet,"經驗 EXP",earned,goal,284,"ad8d55")
	else:ink(sheet,"敵方單位",704,284,480,32,22)
	var rates=Catalog.combat_rates(unit)
	for rect in [Rect2(698,343,252,29),Rect2(980,343,258,29),Rect2(698,527,540,29)]:
		tint(sheet,rect,Color("6b553419"))
	for row_y in [412,446,480]:
		for col_x in [704,986]:tint(sheet,Rect2(col_x,row_y,239,1),Color("5349394d"))
	for row_y in [588,620,652]:tint(sheet,Rect2(704,row_y,532,1),Color("5349394d"))
	ink(sheet,"戰鬥能力",704,342,235,32,23)
	ink(sheet,"戰鬥機率",986,342,240,32,23)
	var left=[["物攻加成","%+d" % unit.attack_bonus],["魔攻加成","%+d" % unit.magic_bonus],["物理防禦",unit.defense],["魔法防禦",unit.resistance]]
	var right=[["基礎命中","%d%%" % rates.accuracy],["閃避","%d%%" % rates.evasion],["暴擊","%d%%" % rates.critical],["移動","%d 格" % unit.movement]]
	for i in left.size():
		stat(sheet,left[i],704,381+i*34)
		stat(sheet,right[i],986,381+i*34)
	ink(sheet,"招式",704,525,460,30,24)
	var xs=[704,863,993,1130]
	for i in 4:ink(sheet,["名稱","威力","射程","消耗"][i],xs[i],562,125,25,18)
	for i in 2:
		var action=Catalog.action(unit,i==1)
		var reach=str(action.range_min) if action.range_min==action.range_max else "%d–%d" % [action.range_min,action.range_max]
		var fields=[action.name,"雙防 +%d" % action.guard if action.get("effect")=="guard" else str(action.damage),reach+" 格","%d MP" % action.mp_cost]
		for j in 4:ink(sheet,fields[j],xs[j],591+i*32,135,30,19)

static func tint(parent,rect:Rect2,color:Color):
	var strip=ColorRect.new()
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.position=rect.position
	strip.size=rect.size
	strip.color=color
	parent.add_child(strip)

static var bold_font: FontVariation
static func ink(parent,value:String,x:int,y:int,w:int,h:int,points:int) -> Label:
	if bold_font==null:
		bold_font=FontVariation.new()
		bold_font.base_font=preload("res://assets/fonts/NotoSansTC.ttf")
		bold_font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700}
	var label=Page.text(parent,value,points)
	label.position=Vector2(x,y)
	label.size=Vector2(w,h)
	label.add_theme_font_override("font",bold_font)
	label.add_theme_color_override("font_color",Color("302b25"))
	return label

static func stat(parent,pair:Array,x:int,y:int):
	ink(parent,str(pair[0]),x,y,150,30,20)
	var number=ink(parent,str(pair[1]),x+145,y,94,30,20)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

static func resource_row(parent,title:String,current:int,maximum:int,y:int,color:String):
	ink(parent,title,704,y,132,32,22)
	var track=ColorRect.new()
	track.mouse_filter=Control.MOUSE_FILTER_IGNORE
	track.color=Color("625b4c")
	track.position=Vector2(850,y+11)
	track.size=Vector2(238,12)
	parent.add_child(track)
	var fill=ColorRect.new()
	fill.color=Color(color)
	fill.position=Vector2(1,1)
	fill.size=Vector2(236*clampf(float(current)/maxi(maximum,1),0,1),10)
	track.add_child(fill)
	var value=ink(parent,"%d / %d" % [current,maximum] if maximum>0 else "MAX",1092,y,140,32,21)
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

static func render(body,unit:Dictionary,experience:Dictionary,in_battle:bool):
	var frame=Control.new()
	frame.clip_contents=true
	frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(frame)
	var sheet=Control.new()
	sheet.size=Vector2(1280,720)
	frame.add_child(sheet)
	var texture=Art.character_art(unit.id) if unit.faction=="PLAYER" else load("res://assets/portraits/%s.png" % Catalog.data().jobs[unit.job].enemy_portrait)
	Art.image(sheet,texture,Rect2(85,138,570,582))
	ink(sheet,unit.name,30,530,280,44,32)
	ink(sheet,"%s · Lv.%d" % [Catalog.data().jobs[unit.job].name,unit.level],30,580,280,32,22)
	if in_battle:
		var state="行動結束" if unit.acted else ("已移動" if unit.moved else "尚未行動")
		ink(sheet,state,30,621,280,32,21)
		if unit.guard>0:ink(sheet,"盾牆 +%d" % unit.guard,30,660,280,32,20)
	var loadout=[]
	for slot in Page.Slots:
		var id=unit.get("equipment",{}).get(slot,"")
		if id!="":loadout.append(Catalog.item_name(id))
	ink(sheet,"、".join(loadout),704,670,500,32,20)
	dashboard(sheet,unit,experience)
	var fit=func():
		var zoom=minf(frame.size.x/1280.0,frame.size.y/600.0)
		sheet.scale=Vector2.ONE*zoom
		sheet.position=Vector2((frame.size.x-1280*zoom)/2,-120*zoom)
	frame.resized.connect(fit)
	fit.call_deferred()
