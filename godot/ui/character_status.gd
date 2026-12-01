extends RefCounted
const Catalog = preload("res://core/catalog.gd")
const Prep = preload("res://core/preparation.gd")
const Growth = preload("res://core/progression.gd")
const Art = preload("res://ui/equipment_art.gd")
const Page = preload("res://ui/equipment_page.gd")

static func open_preparation(hub) -> void:
	var body = Page.page(hub,"status")
	var roster = HFlowContainer.new()
	body.add_child(roster)
	for row in Catalog.roster():
		var actor_id = row.id
		var tab = Page.button(roster,row.name,func():
			hub.app.party_selected=actor_id
			open_preparation(hub),actor_id==hub.app.party_selected)
		tab.icon=Art.character_art(actor_id,true)
		tab.expand_icon=true
		tab.custom_minimum_size=Vector2(104,44)
	var party=hub.app.party
	var id=hub.app.party_selected
	render(body,Prep.unit(party,id,party.loadouts.get(id,{})),party.progression,false)
	Page.button(body,"調整裝備",func():Page.show(hub))

static func entry(parent, value: String, points: int=19) -> Label:
	var label=Page.text(parent,value,points)
	label.add_theme_color_override("font_color",Color("#302a24"))
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return label

static func meter(parent, title: String, current: int, maximum: int, color: Color) -> void:
	var row=HBoxContainer.new()
	parent.add_child(row)
	var caption=entry(row,"%s  %d／%d" % [title,current,maximum],17)
	caption.custom_minimum_size.x=155
	var bar=ProgressBar.new()
	bar.show_percentage=false
	bar.max_value=maxi(maximum,1)
	bar.value=current
	bar.custom_minimum_size=Vector2(140,9)
	bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	for state in ["background","fill"]:
		var style=StyleBoxFlat.new()
		style.bg_color=color if state=="fill" else Color("#574f42")
		bar.add_theme_stylebox_override(state,style)
	row.add_child(bar)

static func render(body, unit: Dictionary, experience: Dictionary, in_battle: bool) -> void:
	var columns=HBoxContainer.new()
	columns.add_theme_constant_override("separation",28)
	body.add_child(columns)
	var portrait=TextureRect.new()
	portrait.texture=Art.character_art(unit.id) if unit.faction=="PLAYER" else load("res://assets/portraits/%s.png" % Catalog.data().jobs[unit.job].enemy_portrait)
	portrait.custom_minimum_size=Vector2(210,300)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	columns.add_child(portrait)
	var details=VBoxContainer.new()
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	columns.add_child(details)
	entry(details,"%s　%s　Lv.%d" % [unit.name,Catalog.data().jobs[unit.job].name,unit.get("level",1)],28)
	if unit.faction=="PLAYER" and int(unit.get("level",1))<Growth.CAP:
		var level=int(unit.get("level",1))
		var exp_value=int(experience.get(unit.id,0))
		meter(details,"EXP",exp_value-Growth.threshold(level),Growth.threshold(level+1)-Growth.threshold(level),Color("#ab8750"))
	meter(details,"HP",unit.hp,unit.max_hp,Color("#697650"))
	meter(details,"MP",unit.mp,unit.max_mp,Color("#536d80"))
	if in_battle:
		entry(details,("行動結束" if unit.acted else ("已移動" if unit.moved else "尚未行動"))+("　盾牆 +%d" % unit.guard if unit.guard>0 else ""))
	Page.line(details)
	var rates=Catalog.combat_rates(unit)
	entry(details,"命中 %d%%　閃避 %d%%　暴擊 %d%%" % [rates.accuracy,rates.evasion,rates.critical],22)
	entry(details,"移動 %d　物攻加成 %+d　魔攻加成 %+d　物防 %d　魔防 %d" % [unit.movement,unit.attack_bonus,unit.magic_bonus,unit.defense,unit.resistance])
	for use_skill in [false,true]:
		var move=Catalog.action(unit,use_skill)
		if move.get("effect","")=="guard":entry(details,"%s　雙防 +%d　消耗 %d MP" % [move.name,move.guard,move.mp_cost])
		else:entry(details,"%s　%s威力 %d　射程 %d–%d　消耗 %d MP" % [move.name,"魔法" if move.damage_type=="magic" else "物理",move.damage,move.range_min,move.range_max,move.mp_cost])
	Page.line(details)
	var gear_row=HFlowContainer.new()
	details.add_child(gear_row)
	for slot in Page.Slots:
		var item=unit.get("equipment",{}).get(slot,"")
		var card=VBoxContainer.new()
		card.custom_minimum_size.x=104
		gear_row.add_child(card)
		var icon=TextureRect.new()
		icon.custom_minimum_size=Vector2(62,62)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture=Art.texture(item if item!="" else "base")
		card.add_child(icon)
		var label=entry(card,Page.Slots[slot]+" · "+(Catalog.item_name(item) if item!="" else "空"),16)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if item!="":icon.tooltip_text=Prep.description(item)
