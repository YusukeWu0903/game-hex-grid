extends Control
const Slots=preload("res://core/campaign_slots.gd")
const Store=preload("res://core/data_store.gd")
const Chrome=preload("res://ui/game_chrome.gd")
const Game=preload("res://scenes/main.tscn")
var base:String
var menu=VBoxContainer.new()
var choosing=false
var editing_settings=false
var preferences
var audio
var settings_error:Label
var entering=false

func _ready():
	Engine.max_fps=60
	get_window().min_size=Vector2i(1100,720)
	base=Store.default_directory()
	if not get_tree().has_meta("mission_shortcut_used"):
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--mission="):
				enter.call_deferred(base,false)
				return
	preferences=preload("res://core/preferences.gd").new(base.path_join("settings.json"))
	audio=preload("res://ui/game_audio.gd").new()
	add_child(audio)
	apply_audio()
	audio.scene_changed("MENU")
	Chrome.apply(self,false)
	var cover=TextureRect.new()
	cover.texture=preload("res://assets/ui/world/title.webp")
	cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_top=0.12
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu.alignment=BoxContainer.ALIGNMENT_CENTER
	menu.custom_minimum_size.x=495
	menu.add_theme_constant_override("separation",10)
	center.add_child(menu)
	home()

func clear_menu():
	for node in menu.get_children():
		menu.remove_child(node)
		node.queue_free()

func heading(caption:String,points:int,color:Color):
	var label=Label.new()
	label.text=caption
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color("10191d"))
	label.add_theme_constant_override("shadow_offset_y",3)
	menu.add_child(label)

func option(parent,caption:String,callback:Callable,enabled:bool=true) -> Button:
	var button=Button.new()
	button.text=caption
	button.disabled=not enabled
	button.custom_minimum_size.y=52
	button.add_theme_font_size_override("font_size",24)
	for state in ["normal","pressed","hover","focus","disabled"]:
		var active=state in ["focus","hover","pressed"]
		var skin=Chrome.surface(Color("182329db") if active else Color("0d191e73"))
		if active:
			skin.border_color=Color("c2a571")
			skin.border_width_bottom=1
			skin.border_width_top=1
		button.add_theme_stylebox_override(state,skin)
	button.add_theme_color_override("font_color",Color("f4e8cf"))
	button.add_theme_color_override("font_disabled_color",Color("b4b6b5"))
	parent.add_child(button)
	button.pressed.connect(func():audio.play("click"))
	button.pressed.connect(callback)
	return button

func home():
	choosing=false
	clear_menu()
	heading("六 角 戰 棋",76,Color("f5dfb3"))
	heading("H E X   T A C T I C S",25,Color("edcd88"))
	menu.add_child(HSeparator.new())
	var fresh=option(menu,"開始新遊戲",func():pick(true))
	var existing=Slots.slots(base).any(func(slot):return slot.used)
	if existing:option(menu,"繼續遊戲",func():pick(false)).grab_focus()
	else:fresh.grab_focus()
	option(menu,"系統設定",open_settings)
	if not OS.has_feature("web"):option(menu,"離開遊戲",func():get_tree().quit())

func pick(new_game:bool):
	choosing=true
	clear_menu()
	heading("選擇存檔槽位",44,Color("f4deb1"))
	heading("開始新戰役" if new_game else "讀取戰役",21,Color("edd7ae"))
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(480,288)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	menu.add_child(scroll)
	var rows=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var first:Button
	for slot in Slots.slots(base):
		var caption=slot.name+"　│　"+(Slots.summary(slot.directory) if slot.used else "空槽")
		var available=(not slot.used) if new_game else slot.used
		var b=option(rows,caption,func():select_slot(slot,new_game),available)
		b.add_theme_font_size_override("font_size",20)
		if available and first==null:first=b
	option(menu,"返回",home)
	if first!=null:first.grab_focus()

func select_slot(slot:Dictionary,new_game:bool):
	if entering:return
	if new_game:
		var error=Slots.create(slot.directory)
		if not error.is_empty():
			pick(true)
			heading(error,17,Color("fad1bf"))
			return
	enter(slot.directory,not new_game)

func enter(directory:String,resume:bool):
	if entering:return
	entering=true
	var game=Game.instantiate()
	game.campaign_directory=directory
	var tree=get_tree()
	tree.root.add_child(game)
	tree.current_scene=game
	if resume and game.party.error.is_empty():game.campaign_hub.resume_campaign()
	queue_free()

func _unhandled_key_input(event):
	if editing_settings and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish_settings()
	elif choosing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		home()

func apply_audio():
	audio.set_volume(preferences.values.volume)
	audio.set_channel("Music",preferences.values.music_volume)
	audio.set_channel("SFX",preferences.values.sfx_volume)
	audio.enabled=preferences.values.sound

func open_settings():
	clear_menu()
	editing_settings=true
	heading("系統設定",44,Color("f4deb1"))
	var plate=PanelContainer.new()
	plate.add_theme_stylebox_override("panel",Chrome.surface(Color("15222bea"),Color("a68d60")))
	menu.add_child(plate)
	var rows=VBoxContainer.new()
	rows.add_theme_constant_override("separation",8)
	plate.add_child(rows)
	for spec in [["sound","遊戲聲音"],["volume","總音量"],["music_volume","音樂"],["sfx_volume","音效"],["reduced_motion","減少動態"],["cinematics","戰鬥演出"]]:
		var key:String=spec[0]
		if preferences.values[key] is bool:
			var toggle=CheckButton.new()
			toggle.text=spec[1]
			toggle.button_pressed=preferences.values[key]
			rows.add_child(toggle)
			toggle.toggled.connect(func(on):
				preferences.values[key]=on
				if key=="sound":
					audio.enabled=on
					audio.play("click"))
			if key=="sound":toggle.grab_focus()
		else:
			var row=HBoxContainer.new()
			rows.add_child(row)
			var caption=Label.new()
			caption.text=spec[1]
			caption.custom_minimum_size.x=80
			row.add_child(caption)
			var slider=HSlider.new()
			slider.accessibility_name=spec[1]
			slider.step=5
			slider.value=preferences.values[key]
			slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			row.add_child(slider)
			var value=Label.new()
			value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			value.custom_minimum_size.x=64
			value.text="%d%%"%int(slider.value)
			row.add_child(value)
			slider.value_changed.connect(func(amount):
				preferences.values[key]=int(amount)
				value.text="%d%%"%int(amount)
				apply_audio()
				if key=="sfx_volume":audio.play("click"))
	settings_error=Label.new()
	settings_error.hide()
	rows.add_child(settings_error)
	option(menu,"儲存並返回",finish_settings)

func finish_settings():
	var error=preferences.save()
	if not error.is_empty():
		settings_error.text=error
		settings_error.show()
		return
	editing_settings=false
	home()
	for child in menu.get_children():
		if child is Button and child.text=="系統設定":
			child.grab_focus()
			break