extends Control
const Campaign = preload("res://core/campaign.gd")
const Catalog = preload("res://core/catalog.gd")
const Mission = preload("res://core/mission_rules.gd")
const Chrome = preload("res://ui/game_chrome.gd")
const MapChrome = preload("res://ui/battle_chrome.gd")
const TAVERN_INTERIOR=preload("res://assets/ui/world/tavern.webp")
const HubPanels = preload("res://ui/hub_panels.gd")
var command_bar: HBoxContainer
var modal: Control
var modal_sheet: PanelContainer
var modal_body: VBoxContainer
var prior_equipment_aspect: int = -1
var modal_return: Control
var resume_button: Button
const Chapter = preload("res://ui/chapter_flow.gd")
var app
var selected = ""
var selected_marker: Button
var viewport: SubViewport
var map_environment: Environment
var sunlight: DirectionalLight3D
var camera: Camera3D
var scenery
var marker_layer: Control
var markers = {}
var info: PanelContainer
var content: VBoxContainer
var heading: Label
var reset: Button
var back: Button
var town_mode = false
var focus = Vector3.ZERO
var world_focus = Vector3.ZERO
var world_zoom = 23.0
var dragging = false
var material_nodes_before = 0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var view = SubViewportContainer.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.handle_input_locally = false
	viewport.msaa_3d = Viewport.MSAA_2X
	view.add_child(viewport)
	scenery = preload("res://ui/world_map_scene.gd").new()
	viewport.add_child(scenery)
	var environment = WorldEnvironment.new()
	var settings = Environment.new()
	map_environment = settings
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("#bdcbb7")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("#fff0d5")
	settings.ambient_light_energy = 0.55
	environment.environment = settings
	viewport.add_child(environment)
	var light = DirectionalLight3D.new()
	sunlight = light
	light.rotation_degrees = Vector3(-55,-25,0)
	light.light_color = Color("#fff0d1")
	light.light_energy = 0.65
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 55.0
	light.shadow_blur = 2.0
	viewport.add_child(light)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = world_zoom
	viewport.add_child(camera)
	camera.current = true
	marker_layer = Control.new()
	marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(marker_layer)
	Chrome.apply(self)
	var header = PanelContainer.new()
	header.position = Vector2(30,26)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel",MapChrome.plate())
	add_child(header)
	heading = Label.new()
	heading.theme_type_variation="SectionHeading"
	heading.add_theme_font_size_override("font_size",25)
	header.add_child(heading)
	heading.add_theme_color_override("font_color",Color("e4dece"))
	back = Button.new()
	back.text = "‹ 返回世界地圖"
	back.accessibility_name="返回世界地圖"
	MapChrome.button(back)
	back.pressed.connect(close_town)
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left=-208;back.offset_right=-34;back.offset_top=28;back.offset_bottom=80
	reset=Chrome.icon_button("reset","重置視角",reset_view,null,52)
	reset.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	reset.offset_left=-86;reset.offset_right=-34;reset.offset_top=28;reset.offset_bottom=80
	MapChrome.button(reset)
	add_child(reset)
	info = PanelContainer.new()
	info.position=Vector2(100,150)
	info.size=Vector2(430,448)
	add_child(info)
	info.add_theme_stylebox_override("panel",Chrome.Art.style("sheet"))
	info.visibility_changed.connect(func():
		if not info.visible and is_instance_valid(selected_marker):
			selected_marker.add_theme_stylebox_override("normal",MapChrome.plate()))
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	info.add_child(scroll)
	content=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",12)
	scroll.add_child(content)
	var dock=PanelContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dock.offset_left=-435;dock.offset_right=435;dock.offset_top=-105;dock.offset_bottom=-18
	dock.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	add_child(dock)
	command_bar=HBoxContainer.new()
	command_bar.alignment=BoxContainer.ALIGNMENT_CENTER
	command_bar.add_theme_constant_override("separation",10)
	dock.add_child(command_bar)
	var hint=Label.new()
	hint.text="拖曳移動 · 滾輪縮放"
	hint.position=Vector2(30,0)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left=30;hint.offset_top=-45;hint.offset_bottom=-15
	hint.add_theme_font_size_override("font_size",14)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_hint(hint)
	add_child(hint)
	var esc=Label.new()
	esc.text="Esc  選單 / 返回"
	esc.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	esc.offset_left=-170;esc.offset_right=-20;esc.offset_top=-45;esc.offset_bottom=-15
	esc.add_theme_font_size_override("font_size",14)
	map_hint(esc)
	add_child(esc)
	modal=Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var dim=ColorRect.new()
	dim.color=Color(0.08,0.07,0.05,0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var sheet=PanelContainer.new()
	modal_sheet=sheet
	sheet.add_theme_stylebox_override("panel",Chrome.Art.style("sheet"))
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left=65;sheet.offset_right=-65;sheet.offset_top=70;sheet.offset_bottom=-90
	modal.add_child(sheet)
	modal_body=VBoxContainer.new()
	modal_body.add_theme_constant_override("separation",15)
	sheet.add_child(modal_body)
	modal.visibility_changed.connect(func():
		if not modal.is_visible_in_tree(): restore_equipment_viewport())
	modal.hide()
	resized.connect(func(): call_deferred("redraw_map"))
	visibility_changed.connect(func():
		dragging = false
		if not visible: modal.hide()
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED)
	hide()
func map_hint(label: Label) -> void:
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",Color("fff3dd"))
	label.add_theme_color_override("font_outline_color",Color("28251f"))
	label.add_theme_constant_override("outline_size",4)

func text(parent, value: String, font_size: int = 17) -> Label:
	var label = Label.new()
	label.text = value
	if font_size>=20:label.theme_type_variation="SectionHeading"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label
func action(title: String, callback: Callable, disabled: bool = false) -> Button:
	var button = Button.new()
	button.text = title
	button.custom_minimum_size.y = 42
	button.disabled = disabled
	button.pressed.connect(callback)
	content.add_child(button)
	Chrome.bind(button,app)
	MapChrome.button(button)
	return button
func clear_info(title: String) -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	info.show()
	var row=HBoxContainer.new()
	content.add_child(row)
	var plaque=PanelContainer.new()
	plaque.add_theme_stylebox_override("panel",MapChrome.plate())
	plaque.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(plaque)
	var title_label=text(plaque,title,23)
	title_label.add_theme_color_override("font_color",Color("fff1d4"))
	row.add_child(Chrome.icon_button("close","收起情報",func(): info.hide(),app,38))
func open(owner_app) -> void:
	app = owner_app
	modal.hide()
	set_map_focus(true)
	build_commands()
	show()
	info.hide()
	town_mode = false
	focus = world_focus
	camera.size = world_zoom
	scenery.set_view(false)
	scenery.select("")
	scenery.update_flags(app.party.campaign)
	refresh_markers()
	redraw_map()
func discovered(id: String) -> bool:
	if Campaign.unlocked(id,app.party.campaign): return true
	for report_id in app.party.intel:
		if Catalog.data().get("town_intel",{}).get(report_id,{}).get("mission","")==id: return true
	return false
func refresh_markers() -> void:
	for child in marker_layer.get_children():
		marker_layer.remove_child(child)
		child.queue_free()
	markers.clear()
	back.visible = town_mode
	reset.text="重置視角" if town_mode else ""
	reset.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT if town_mode else HORIZONTAL_ALIGNMENT_CENTER
	reset.add_theme_constant_override("h_separation",10)
	reset.offset_left=-383 if town_mode else -86
	reset.offset_right=-219 if town_mode else -34
	heading.text = "邊境城鎮" if town_mode else "第一章　邊境行動"
	var positions = scenery.town_places if town_mode else scenery.landmarks
	for id in positions:
		var button = Button.new()
		button.custom_minimum_size=Vector2(48,38)
		button.add_theme_font_size_override("font_size",17)
		if town_mode:
			button.icon=load("res://assets/ui/commands/"+("party" if id=="barracks" else "cup")+".svg")
			button.text="駐地" if id=="barracks" else "酒館"
			button.tooltip_text="駐地 · 隊伍整備" if id=="barracks" else "酒館 · 打探情報"
			button.pressed.connect(func():
				if id=="barracks": open_barracks()
				else: open_tavern())
		elif id=="town":
			button.text="邊境城鎮"
			button.tooltip_text="進入城鎮"
			button.pressed.connect(open_town)
		else:
			var known = discovered(id)
			var done = app.party.campaign.get(id,{}).get("completed",false)
			button.text = (Campaign.nodes()[id].name if known else "未確認地點")+("　已完成" if done else ("　可出擊" if Campaign.unlocked(id,app.party.campaign) else ""))
			button.tooltip_text = "可出擊" if Campaign.unlocked(id,app.party.campaign) else "前置任務尚未完成；可在酒館打探情報"
			button.pressed.connect(func(): select_mission(id))
		button.accessibility_name=button.tooltip_text if town_mode else button.text
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",28)
		Chrome.bind(button,app)
		MapChrome.button(button)
		marker_layer.add_child(button)
		markers[id] = button
func redraw_map() -> void:
	if is_instance_valid(sunlight):
		sunlight.shadow_enabled = town_mode
		sunlight.light_energy = 0.65 if town_mode else 1.1
		map_environment.ambient_light_energy = 0.55 if town_mode else 0.65
	if not is_instance_valid(camera): return
	camera.position = focus+Vector3(18,25.46,18)
	camera.look_at(focus,Vector3.UP)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	call_deferred("position_markers")
func position_markers() -> void:
	if not is_instance_valid(camera) or viewport.size.y<=0: return
	var positions = scenery.town_places if town_mode else scenery.landmarks
	for id in markers:
		var screen = camera.unproject_position(positions[id]+Vector3(0,2.5 if town_mode else 1.5,0))
		var button = markers[id]
		button.position = screen-Vector2(button.size.x/2,48)
		button.visible = Rect2(Vector2.ZERO,size).grow(-8).has_point(screen)
func _gui_input(event: InputEvent) -> void:
	if modal.visible:
		accept_event()
		return
	if app==null or app.busy: return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			accept_event()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(-1.5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.5)
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		pan_by(event.relative)
		accept_event()
func pan_by(delta: Vector2) -> void:
	var ratio = camera.size/maxf(size.y,1)
	var change = -camera.global_basis.x*delta.x+camera.global_basis.y*delta.y
	change.y=0
	focus+=change*ratio
	focus.x=clampf(focus.x,-8,8)
	focus.z=clampf(focus.z,-6,6)
	if not town_mode: world_focus=focus
	redraw_map()
func zoom_by(amount: float) -> void:
	camera.size=clampf(camera.size+amount,12.0 if town_mode else 16.0,32.0)
	if not town_mode: world_zoom=camera.size
	redraw_map()
func reset_view() -> void:
	focus=Vector3.ZERO
	camera.size=17.0 if town_mode else 23.0
	if not town_mode: world_focus=focus; world_zoom=camera.size
	redraw_map()
func open_town() -> void:
	town_mode=true
	info.hide()
	focus=Vector3.ZERO
	camera.size=17.0
	scenery.set_view(true)
	refresh_markers()
	redraw_map()
	app.context_label.text="邊境城鎮"
func close_town() -> void:
	open(app)
	app.context_label.text="邊境世界地圖"
func select_mission(id: String) -> void:
	if is_instance_valid(selected_marker):
		selected_marker.add_theme_stylebox_override("normal",MapChrome.plate())
	selected_marker=markers.get(id)
	if is_instance_valid(selected_marker):
		selected_marker.add_theme_stylebox_override("normal",MapChrome.plate("focus"))
	place_popup(id)
	selected=id
	app.campaign_selected=id
	scenery.select(id)
	redraw_map()
	if not discovered(id):
		clear_info("尚未確認的地點")
		text(content,"酒館裡的旅人或許知道更多。完成前置任務，也會自動確認前往路線。")
		action("前往城鎮打探",open_town)
		return
	var rule=Campaign.nodes()[id]
	var config=Campaign.level(id)
	clear_info(rule.name)
	text(content,"%s難度　·　最多出戰 %d 人" % [rule.difficulty,rule.deploy_limit],17)
	text(content,rule.brief,18)
	content.add_child(HSeparator.new())
	for condition in Mission.description(config).split("\n"):
		var parts=condition.split("：",true,1)
		if parts.size()==2:
			var line=HBoxContainer.new();content.add_child(line)
			var term=text(line,parts[0],18);term.theme_type_variation="SectionHeading";term.custom_minimum_size.x=52
			var body=text(line,parts[1],17);body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:text(content,condition,17)
	text(content,"首通獎勵　%s ×%d%s" % [Catalog.item_name(rule.reward),rule.reward_count,"（已領取）" if app.party.campaign.get(id,{}).get("rewarded",false) else ""],17)
	if not Campaign.unlocked(id,app.party.campaign): text(content,"需先完成："+Campaign.nodes()[rule.previous].name,15)
	action("重新挑戰" if app.party.campaign.get(id,{}).get("completed",false) else "進入關卡",func():
		var launch=func(): Chapter.enter(app,config)
		if not app.party.campaign_attempt.is_empty(): app.confirm("開始新任務將取代尚未結算的出擊。",launch)
		else: launch.call(),not Campaign.unlocked(id,app.party.campaign) or not app.party.error.is_empty() or not app.party.pending_ending.is_empty())
func open_tavern() -> void:
	place_popup("tavern")
	clear_info("邊境酒館")
	location_banner(TAVERN_INTERIOR)
	var reports: Dictionary=Catalog.data().get("town_intel",{})
	var read_count=0
	for id in reports:
		if app.party.intel.has(id):read_count+=1
	var summary=text(content,"旅人傳聞　　已記錄 %d／%d" % [read_count,reports.size()],18)
	summary.theme_type_variation="SectionHeading"
	for id in reports:
		var heard=app.party.intel.has(id)
		var report=reports[id]
		var button=action(report.name,func():talk(id),not app.party.error.is_empty())
		button.custom_minimum_size.y=46
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size",18)
		button.accessibility_name=report.name+("，已記錄，可以重聽" if heard else "，尚未打聽")
		button.tooltip_text="重聽這則傳聞" if heard else "向旅人打聽"
		# Reserve space on the right so long report titles never cover the state.
		var normal=MapChrome.plate().duplicate()
		normal.content_margin_right=84
		button.add_theme_stylebox_override("normal",normal)
		var status=Label.new()
		status.text="重聽" if heard else "打聽"
		status.mouse_filter=Control.MOUSE_FILTER_IGNORE
		status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		status.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		status.offset_left=-69;status.offset_right=-12
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		status.add_theme_font_size_override("font_size",16)
		status.add_theme_color_override("font_color",Color("cdc7bc") if heard else Color("ffdb90"))
		button.add_child(status)

func talk(id: String) -> void:
	if app.busy: return
	var report=Catalog.data().town_intel[id]
	app.mode="TOWN_DIALOGUE"
	app.busy=true
	app.story_continuation=func():
		var failure=app.party.learn_intel(id)
		app.mode="MENU"
		if not failure.is_empty(): app.notice(failure)
		else: app.notice("已記錄情報："+report.name+"。地圖已更新。")
		refresh_markers()
		redraw_map()
		open_tavern()
	app.story_overlay.play(Catalog.data().dialogues[report.section],{"seen":[],"log":[]},TAVERN_INTERIOR)

func build_commands() -> void:
	for child in command_bar.get_children():
		command_bar.remove_child(child);child.queue_free()
	for row in [["party","隊伍",func(): HubPanels.party(self)],["bag","行囊",func(): HubPanels.bag(self)],["intel","情報",func(): HubPanels.journal(self)],["home","城鎮",open_town],["play","接續",resume_campaign],["system","系統",func(): HubPanels.settings(self)]]:
		var col=VBoxContainer.new()
		col.alignment=BoxContainer.ALIGNMENT_END
		command_bar.add_child(col)
		var button=Button.new()
		button.text=row[1]
		button.tooltip_text=row[1]
		button.icon=Chrome.Art.texture(row[0]) if row[0] in ["party","bag","intel"] else load("res://assets/ui/commands/"+row[0]+".svg")
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",44 if row[0] in ["party","bag","intel"] else 28)
		button.add_theme_constant_override("h_separation",8)
		button.custom_minimum_size=Vector2(128 if row[0] in ["party","bag","intel"] else 104,58)
		button.pressed.connect(row[2])
		Chrome.bind(button,app)
		MapChrome.button(button)
		col.add_child(button)
		if row[0]=="play":
			resume_button=button
			button.disabled=not app.can_resume_battle() and Chapter.entry(app).is_empty() and app.party.pending_ending.is_empty()
func resume_campaign() -> void:
	if not app.party.pending_ending.is_empty(): Chapter.ending(app)
	elif not Chapter.entry(app).is_empty(): Chapter.resume_entry(app)
	elif app.can_resume_battle(): app.load_battle()
func place_popup(id: String) -> void:
	var point=markers[id].position if markers.has(id) else size*0.5
	info.position=Vector2(clampf(point.x+80,24,size.x-455),clampf(point.y-50,108,maxf(108,size.y-555)))
	info.size=Vector2(430,448)
func location_banner(texture: Texture2D) -> void:
	var scene=TextureRect.new()
	scene.texture=texture
	scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.custom_minimum_size.y=104
	scene.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_child(scene)

func open_barracks() -> void:
	place_popup("barracks")
	clear_info("駐地")
	location_banner(preload("res://assets/ui/world/barracks.webp"))
	text(content,"出戰前全員恢復 HP／MP。",17)
	action("隊伍與裝備",func(): HubPanels.party(self))
	action("查看行囊",func(): HubPanels.bag(self))
func use_equipment_viewport() -> void:
	if prior_equipment_aspect < 0:
		prior_equipment_aspect = get_window().content_scale_aspect
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func restore_equipment_viewport() -> void:
	if prior_equipment_aspect >= 0:
		get_window().content_scale_aspect = prior_equipment_aspect
		prior_equipment_aspect = -1

func show_sheet(title: String, compact: bool = false) -> VBoxContainer:
	restore_equipment_viewport()
	modal_sheet.add_theme_stylebox_override("panel",Chrome.Art.style("sheet"))
	if compact:
		modal_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		modal_sheet.offset_left=-310;modal_sheet.offset_right=310;modal_sheet.offset_top=-340;modal_sheet.offset_bottom=340
	else:
		modal_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		modal_sheet.offset_left=65;modal_sheet.offset_right=-65;modal_sheet.offset_top=70;modal_sheet.offset_bottom=-90
	info.hide()
	modal_return=get_viewport().gui_get_focus_owner()
	for child in modal_body.get_children():
		modal_body.remove_child(child);child.queue_free()
	var row=HBoxContainer.new();modal_body.add_child(row)
	var label=text(row,title,28);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var close=Chrome.icon_button("close","返回地圖 [Esc]",close_sheet,app,44);row.add_child(close)
	set_map_focus(false)
	modal.show();close.grab_focus()
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;modal_body.add_child(scroll)
	var body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",16);scroll.add_child(body)
	return body
func close_sheet() -> void:
	modal.hide()
	set_map_focus(true)
	if is_instance_valid(modal_return) and modal_return.is_visible_in_tree(): modal_return.grab_focus()
func handle_escape() -> void:
	if modal.visible: close_sheet()
	elif info.visible: info.hide()
	else: HubPanels.settings(self)

func set_map_focus(enabled: bool) -> void:
	for node in find_children("*","BaseButton",true,false):
		if not modal.is_ancestor_of(node): node.focus_mode=Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
