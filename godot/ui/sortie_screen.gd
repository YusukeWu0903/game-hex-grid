extends Control
const Mission=preload("res://core/mission_rules.gd")
const Catalog=preload("res://core/catalog.gd")
const Prep=preload("res://core/preparation.gd")
const Art=preload("res://ui/equipment_art.gd")
const Chrome=preload("res://ui/game_chrome.gd")
const Plate=preload("res://ui/battle_chrome.gd")
const PAGE_SIZE=8
var app
var canvas=Control.new()
var page=0
var presets_open=false
var featured=""
var portrait:TextureRect

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size=Vector2(1440,900)
	resized.connect(fit)
	fit()

func fit():
	canvas.scale=size/Vector2(1440,900)

func place(parent,node,rect:Rect2):
	parent.add_child(node)
	node.position=rect.position
	node.size=rect.size
	return node

func panel(parent,rect:Rect2,color:Color):
	var node=ColorRect.new()
	node.color=color
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return place(parent,node,rect)

func label(parent,caption:String,rect:Rect2,points:int):
	var node=Label.new()
	node.text=caption
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.theme_type_variation="SectionHeading"
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",Color("f6ebd7"))
	node.add_theme_color_override("font_shadow_color",Color("1e1b18"))
	node.add_theme_constant_override("shadow_offset_y",2)
	return place(parent,node,rect)

func action(parent,caption:String,rect:Rect2,callback:Callable):
	var node=Button.new()
	node.text=caption
	Plate.button(node)
	Chrome.bind(node,app)
	node.pressed.connect(callback)
	return place(parent,node,rect)

func show_actor(id:String):
	featured=id
	var tex=Art.character_art(id)
	if tex==null:
		portrait.texture=null
		return
	var crop=AtlasTexture.new()
	crop.atlas=tex
	crop.region=Rect2(0,0,tex.get_width(),tex.get_height()*0.65)
	portrait.texture=crop
	var height=minf(555.0,510.0*crop.get_height()/crop.get_width())
	portrait.size=Vector2(510,height)
	portrait.position.y=555-height

func refresh():
	for node in canvas.get_children():
		canvas.remove_child(node)
		node.queue_free()
	var config:Dictionary=app.squad_config
	var required=Mission.required(config)
	var ordered=required.duplicate()
	for id in config.playerIds:
		if not ordered.has(id):ordered.append(id)
	var pages=maxi(1,ceili(float(ordered.size())/PAGE_SIZE))
	page=clampi(page,0,pages-1)
	var bg=Art.image(canvas,preload("res://assets/ui/world/muster.webp"),Rect2(0,0,1440,555))
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait=Art.image(canvas,null,Rect2(676,0,510,555))
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not ordered.is_empty():show_actor(featured if featured in ordered else str(ordered[0]))
	label(canvas,"出戰編成",Rect2(34,15,640,70),52)
	label(canvas,config.name,Rect2(37,88,680,45),30)
	var note=panel(canvas,Rect2(32,431,650,111),Color("1c201fd9"))
	var details=label(note,Mission.description(config),Rect2(17,6,617,99),19)
	details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var map_plate=panel(canvas,Rect2(1128,308,285,235),Color("302b24e8"))
	label(map_plate,"作戰地圖",Rect2(12,3,230,34),19)
	var map=preload("res://ui/tactical_overview.gd").new()
	map.app=app
	map.briefing=true
	map.show_deployment=true
	map_plate.add_child(map)
	map.custom_minimum_size=Vector2.ZERO
	map.position=Vector2(3,34)
	map.size=Vector2(279,198)
	map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel(canvas,Rect2(0,554,1440,346),Color("241f1cff"))
	panel(canvas,Rect2(0,554,1440,2),Color("96805b"))
	label(canvas,"出戰名單",Rect2(32,562,170,52),31)
	label(canvas,"出戰 %d／%d" % [app.squad_ids.size(),Mission.limit(config)],Rect2(204,569,270,40),23)
	if pages>1:
		action(canvas,"‹",Rect2(920,568,48,44),func():page-=1;refresh()).disabled=page==0
		label(canvas,"%d／%d" % [page+1,pages],Rect2(985,571,72,38),20)
		action(canvas,"›",Rect2(1060,568,48,44),func():page+=1;refresh()).disabled=page==pages-1
	action(canvas,"編隊預設",Rect2(1234,565,177,48),func():presets_open=true;refresh())
	for i in range(page*PAGE_SIZE,mini(ordered.size(),(page+1)*PAGE_SIZE)):
		add_card(ordered[i],i%PAGE_SIZE,required)
	action(canvas,"返回選單",Rect2(30,833,155,52),app.show_menu)
	var deploy=action(canvas,"確認出戰並部署",Rect2(1115,827,295,58),func():
		app.begin_deployment(config,app.squad_map,app.squad_ids)
		if is_instance_valid(app.sortie):details.text=app.current_notice)
	deploy.disabled=not Mission.selection_errors(config,app.squad_ids).is_empty()
	if presets_open:
		for button in canvas.find_children("*","BaseButton",true,false):button.focus_mode=Control.FOCUS_NONE
		show_presets()

func add_card(id:String,slot:int,required:Array):
	var unit=Prep.unit(app.party,id,app.party.loadouts.get(id,{}))
	var selected=id in app.squad_ids
	var full=app.squad_ids.size()>=Mission.limit(app.squad_config)
	var card=Button.new()
	card.name="Card_"+id
	card.accessibility_name=unit.name
	card.tooltip_text="%s　HP %d · MP %d · 移動 %d　物防 %d · 魔防 %d" % [unit.name,unit.max_hp,unit.max_mp,unit.movement,unit.defense,unit.resistance]
	card.disabled=id in required or (full and not selected)
	var skin=Chrome.surface(Color("453e35"),Color("bd9e70") if selected else Color("746b60"))
	for state in ["normal","disabled","pressed"]:card.add_theme_stylebox_override(state,skin)
	card.modulate=Color(.45,.45,.45,1) if full and not selected else Color.WHITE
	place(canvas,card,Rect2(30+slot*174,622,164,185))
	var face=Art.image(card,Art.face(unit),Rect2(3,3,158,109))
	face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	panel(card,Rect2(2,112,160,71),Color("282420"))
	label(card,unit.name,Rect2(10,113,143,35),24)
	label(card,"%s · Lv.%d" % [Catalog.data().jobs[unit.job].name,unit.level],Rect2(10,147,150,30),17)
	if selected:
		var mark=panel(card,Rect2(100 if id in required else 126,4,60 if id in required else 34,32),Color("322a20ef"))
		label(mark,"必出" if id in required else "✓",Rect2(5,0,50,32),19)
	card.mouse_entered.connect(func():show_actor(id))
	card.focus_entered.connect(func():show_actor(id))
	card.pressed.connect(func():
		if selected:app.squad_ids.erase(id)
		else:app.squad_ids.append(id)
		featured=id
		app.audio.play("click")
		refresh()
		app.Chapter.checkpoint(app,"SQUAD"))

func show_presets():
	var shade=panel(canvas,Rect2(0,0,1440,900),Color("10100ed9"))
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	var scroll=ScrollContainer.new()
	place(shade,scroll,Rect2(395,70,650,700))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var section=VBoxContainer.new()
	section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(section)
	preload("res://ui/preparation_panels.gd").squad_presets(app,section)
	action(shade,"返回出戰名單",Rect2(585,780,270,60),func():presets_open=false;refresh()).grab_focus()

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if presets_open:
			presets_open=false
			refresh()
		else:app.show_menu()