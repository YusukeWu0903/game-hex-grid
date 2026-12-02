extends Control
const MapGenerator = preload("res://core/map_generator.gd")
const MapEditor = preload("res://core/map_editor.gd")
var map_editor = MapEditor.new()
var brush_radius = 0
var fill_brush = false
var generator_seed = 20261125
var generator_ratio = 0.25
var editor_radius = 4
var generator_preview: Dictionary = {}
var stroke_active = false
var performance_label: Label
var performance_clock = 0.0
const Hex = preload("res://core/hex_rules.gd")
const Rules = preload("res://core/battle_rules.gd")
const Catalog = preload("res://core/catalog.gd")
const Party = preload("res://core/party_store.gd")
const Mission = preload("res://core/mission_rules.gd")
const MissionUI = preload("res://ui/mission_ui.gd")
var squad_config: Dictionary = {}
var squad_map: Dictionary = {}
var squad_ids: Array = []
const RPGUI = preload("res://ui/rpg_ui.gd")
var party
var selected_item = ""
var party_selected = "player_swordsman_01"
const Session = preload("res://core/battle_session.gd")
const Store = preload("res://core/data_store.gd")
const Board = preload("res://ui/hex_board.gd")
const Audio = preload("res://ui/game_audio.gd")
const Preferences = preload("res://core/preferences.gd")
const Saves = preload("res://core/battle_save.gd")
const Cinematic = preload("res://ui/combat_cinematic.gd")
const RadialActions = preload("res://ui/radial_actions.gd")

var campaign_directory=""
var preferences
var settings_timer: Timer
var store
var battle
var board
var audio
var cinematic
var story_overlay
var web_import_callback
const Story = preload("res://core/story_dialogue.gd")
const Campaign = preload("res://core/campaign.gd")
var battle_hud
var combat_layout = false
var shell_root: Control
var settings_controls = {}
var campaign_hub
var campaign_selected = ""
const Chapter = preload("res://ui/chapter_flow.gd")
var story_continuation: Callable
var intro_story: Dictionary = {"seen":[],"log":[]}
var combat_cinematics = true
var radial_actions
var sidebar: VBoxContainer
var state_label: Label
var status_label: Label
var detail_label: Label
var message_label: Label
var context_label: Label
var sortie
var mode = "MENU":
	set(next):
		if next!="SQUAD" and is_instance_valid(sortie):
			remove_child(sortie)
			sortie.queue_free()
			sortie=null
			shell_root.show()
		mode=next
		if is_instance_valid(audio): audio.scene_changed(next)
var inspected_id = ""
var show_all_threats = false
var selection = ""
var action_mode = "MOVE"
var busy = false
var generation = 0
var active_tween: Tween
var reduced_motion = false
var level: Dictionary = {}
var editing_map: Dictionary = {}
var editing_level: Dictionary = {}
var brush = "PLAIN"
var selected_map_index = 0
var current_notice = ""
var saved_notice = ""
var file_dialog: FileDialog
var help_dialog: AcceptDialog
var confirm_dialog: ConfirmationDialog
var confirm_action: Callable
var name_input: LineEdit
var map_picker: OptionButton
var level_picker: OptionButton
var forecast_details = false
var movement_search: Dictionary = {}
var landing_cache: Dictionary = {}
var hover_cell = Vector3i(999,999,999)
var attack_button: Button
var skill_button: Button
var wait_button: Button

var phase_banner
var phase_banners_enabled=true
var announced_phase=""
func announce_phase(phase: String) -> void:
	var key="%s:%d:%s" % [battle.battle_id,battle.turn,phase]
	if announced_phase==key or not phase_banners_enabled:return
	announced_phase=key
	var token=generation
	busy=true;sync_board()
	await phase_banner.play(phase,battle.turn,reduced_motion)
	if token!=generation:return
	busy=false;sync_board()

func _ready() -> void:
	Engine.max_fps = 60
	get_window().min_size = Vector2i(1100,720)
	store = Store.new()
	if campaign_directory.is_empty():campaign_directory=store.storage_path.get_base_dir()
	party = Party.new(campaign_directory.path_join("party.json"))
	preferences = Preferences.new(store.storage_path.get_base_dir().path_join("settings.json"))
	reduced_motion = preferences.values.reduced_motion
	combat_cinematics = preferences.values.cinematics
	battle = Session.new()
	build_theme()
	build_shell()
	campaign_hub = preload("res://ui/campaign_hub.gd").new()
	add_child(campaign_hub)
	campaign_hub.visibility_changed.connect(func(): shell_root.visible = not campaign_hub.visible)
	battle_hud = preload("res://ui/battle_hud.gd").new()
	battle_hud.app = self
	add_child(battle_hud)
	story_overlay = preload("res://ui/story_dialogue.gd").new()
	add_child(story_overlay)
	story_overlay.motion_enabled = not reduced_motion
	story_overlay.finished.connect(story_finished)
	story_overlay.music_cue.connect(audio.section_music)
	story_overlay.visibility_changed.connect(func():
		if not story_overlay.visible:audio.section_music(""))
	phase_banner=preload("res://ui/phase_banner.gd").new()
	add_child(phase_banner)
	level = store.levels[0].duplicate(true)
	show_menu()
	if not store.last_error.is_empty():
		notice(store.last_error)
	if not preferences.error.is_empty():
		notice(preferences.error)
	set_process_unhandled_key_input(true)
	for arg in OS.get_cmdline_user_args() if not get_tree().has_meta("mission_shortcut_used") else []:
		if arg.begins_with("--mission="):
			var id=arg.trim_prefix("--mission=")
			if Campaign.has(id) and Campaign.unlocked(id,party.campaign):
				campaign_hub.hide()
				get_tree().set_meta("mission_shortcut_used",true)
				Chapter.enter(self,Campaign.level(id))
			break


func build_theme() -> void:
	var t = Theme.new()
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei","Noto Sans CJK TC","Arial"])
	t.default_font = font
	if OS.has_feature("web"):
		var web_font = FontVariation.new()
		web_font.base_font = preload("res://assets/fonts/NotoSansTC.ttf")
		web_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):400.0}
		t.default_font = web_font
	t.default_font_size = 16
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("#303c37")
		style.border_color = Color("#7e8063")
		if state == "hover": style.bg_color = Color("#465448")
		if state == "pressed": style.bg_color = Color("#59644d")
		if state == "focus": style.border_color = Color("#e3c68c")
		if state == "disabled": style.bg_color = Color("#131e29")
		style.set_border_width_all(1 if state != "focus" else 2)
		style.set_corner_radius_all(5)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		t.set_stylebox(state,"Button",style)
		t.set_stylebox(state,"OptionButton",style)
	t.set_color("font_color","Label",Color("#d9e3ec"))
	t.set_color("font_color","Button",Color("#e5edf4"))
	t.set_color("font_disabled_color","Button",Color("#76889a"))
	var dialog_panel = StyleBoxFlat.new()
	dialog_panel.bg_color = Color("#222f2d")
	dialog_panel.border_color = Color("#7e8063")
	dialog_panel.set_border_width_all(1)
	dialog_panel.content_margin_left = 18
	dialog_panel.content_margin_right = 18
	dialog_panel.content_margin_top = 16
	dialog_panel.content_margin_bottom = 16
	t.set_stylebox("panel","AcceptDialog",dialog_panel)
	var window_border = dialog_panel.duplicate()
	window_border.expand_margin_top = 28
	t.set_stylebox("embedded_border","Window",window_border)
	t.set_color("title_color","Window",Color("#e4d4b7"))
	t.set_font("normal_font","RichTextLabel",t.default_font)
	t.set_font("bold_font","RichTextLabel",t.default_font)
	t.set_font_size("normal_font_size","RichTextLabel",18)
	t.set_font_size("bold_font_size","RichTextLabel",19)
	t.set_color("default_color","RichTextLabel",Color("#d9e3ec"))
	t.set_constant("separation","VBoxContainer",9)
	t.set_constant("separation","HBoxContainer",10)
	theme = t
	preload("res://ui/game_chrome.gd").apply(self,false)

func build_shell() -> void:
	var margin = MarginContainer.new()
	shell_root = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left","margin_right","margin_top","margin_bottom"]:
		margin.add_theme_constant_override(key,20)
	add_child(margin)
	var root = VBoxContainer.new()
	margin.add_child(root)
	var top = HBoxContainer.new()
	root.add_child(top)
	var title = Label.new()
	title.text = "HEX TACTICS"
	title.add_theme_font_size_override("font_size",25)
	title.add_theme_color_override("font_color",Color("#ecd5a7"))
	top.add_child(title)
	state_label = Label.new()
	state_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(state_label)
	var sound = CheckButton.new()
	settings_controls.sound = sound
	sound.text = "音效"
	sound.button_pressed = preferences.values.sound
	top.add_child(sound)
	var motion = CheckButton.new()
	settings_controls.reduced_motion = motion
	motion.text = "減少動態"
	motion.button_pressed = reduced_motion
	top.add_child(motion)
	motion.toggled.connect(func(value):
		reduced_motion = value
		if is_instance_valid(story_overlay): story_overlay.motion_enabled = not value
		preferences.values.reduced_motion = value
		persist_preferences())
	audio = Audio.new()
	add_child(audio)
	audio.scene_changed(mode)
	audio.enabled = preferences.values.sound
	audio.set_volume(preferences.values.volume)
	audio.set_channel("Music",preferences.values.music_volume)
	audio.set_channel("SFX",preferences.values.sfx_volume)
	sound.toggled.connect(func(value):
		audio.enabled = value
		preferences.values.sound = value
		persist_preferences())
	var volume = HSlider.new()
	settings_controls.volume = volume
	volume.custom_minimum_size.x = 85
	volume.min_value = 0
	volume.max_value = 100
	volume.step = 5
	volume.value = preferences.values.volume
	volume.tooltip_text = "總音量 %d%%" % preferences.values.volume
	volume.accessibility_name = "總音量"
	top.add_child(volume)
	settings_timer = Timer.new()
	settings_timer.one_shot = true
	settings_timer.wait_time = 0.3
	settings_timer.timeout.connect(persist_preferences)
	add_child(settings_timer)
	volume.value_changed.connect(func(value):
		preferences.values.volume = int(value)
		audio.set_volume(value)
		volume.tooltip_text = "總音量 %d%%" % int(value)
		settings_timer.start())
	var cinema_toggle = CheckButton.new()
	settings_controls.cinematics = cinema_toggle
	cinema_toggle.text = "戰鬥演出"
	cinema_toggle.button_pressed = combat_cinematics
	cinema_toggle.toggled.connect(func(value):
		combat_cinematics = value
		preferences.values.cinematics = value
		persist_preferences())
	top.add_child(cinema_toggle)
	var help_button = Button.new()
	help_button.text = "?"
	help_button.tooltip_text = "操作與地形說明 [F1]"
	help_button.accessibility_name = "操作與地形說明"
	help_button.pressed.connect(show_help)
	top.add_child(help_button)
	root.add_child(HSeparator.new())
	var body = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.x = 290
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	sidebar = VBoxContainer.new()
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.custom_minimum_size.x = 280
	scroll.add_child(sidebar)
	var board_column = VBoxContainer.new()
	board_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(board_column)
	context_label = Label.new()
	context_label.add_theme_color_override("font_color",Color("#b6c3cf"))
	context_label.text = "六角戰棋"
	board_column.add_child(context_label)
	board = Board.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.custom_minimum_size = Vector2(400,400)
	board_column.add_child(board)
	performance_label = Label.new()
	performance_label.position = Vector2(12,12)
	performance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	performance_label.add_theme_color_override("font_color",Color.WHITE)
	performance_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	performance_label.add_theme_constant_override("shadow_offset_x",2)
	performance_label.add_theme_constant_override("shadow_offset_y",2)
	performance_label.visible = false
	board.add_child(performance_label)
	radial_actions = RadialActions.new()
	board.add_child(radial_actions)
	radial_actions.board = board
	radial_actions.action_requested.connect(on_radial_action)
	board.cell_clicked.connect(on_cell_clicked)
	board.cell_hovered.connect(on_cell_hovered)
	board.stroke_finished.connect(func(): stroke_active = false)
	board.cell_dragged.connect(func(cell):
		if mode == "MAP_EDITOR" and not fill_brush: paint_cell(cell))
	detail_label = Label.new()
	detail_label.custom_minimum_size.y = 44
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board_column.add_child(detail_label)
	root.add_child(HSeparator.new())
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y = 26
	root.add_child(status_label)
	file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.json ; 地圖 JSON"])
	file_dialog.file_selected.connect(on_file_selected)
	add_child(file_dialog)
	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.title = "確認"
	confirm_dialog.ok_button_text = "確定"
	confirm_dialog.cancel_button_text = "取消"
	confirm_dialog.confirmed.connect(func(): if confirm_action.is_valid(): confirm_action.call())
	add_child(confirm_dialog)
	cinematic = Cinematic.new()
	add_child(cinematic)
	cinematic.impact.connect(func():
		if cinematic.landed: audio.play("hit"))
	help_dialog = AcceptDialog.new()
	help_dialog.title = "操作與戰鬥規則"
	help_dialog.ok_button_text = "返回遊戲"
	add_child(help_dialog)
	var help = RichTextLabel.new()
	help.custom_minimum_size = Vector2(620,440)
	help.bbcode_enabled = true
	help.text = """[b]每回合的行動[/b]
每名角色可先移動一次，再攻擊、使用技能或待機一次。攻擊後行動結束。
選目標時右鍵／Esc 返回指令；移動後尚未行動時再按可撤回移動。每場新戰鬥恢復全部 HP／MP。

[b]角色周圍指令[/b]
選取角色即顯示移動範圍，直接點可走格移動。
上半圓由左至右：攻擊 [A]、技能 [S]、道具 [I]、休息 [W]。
站在未開寶箱上時，休息改為開箱；開箱後結束行動。
右鍵／Esc：取消。
選指令後點目的地或敵人。右鍵 / Esc 返回行動選單，再按一次取消選取。
滑鼠停留在圖示上可查看效果、消耗及停用原因。

[b]觀察戰場[/b]
未選攻擊目標時，點敵人或已行動的我方可查看資料。
[T] 顯示全部敵方威脅；紫紅色格與小圓點表示移動後可能普攻到的位置。
範圍依目前占位計算，不保證 AI 選擇該位置；單位移動後會重新計算。
滾輪縮放；中鍵拖曳平移；[F] 定位所選角色；[Home] 重置視角。
右下小地圖可定位；邊緣捲動；[F3] 開關效能監視（60 FPS 上限）。

[b]地形[/b]
[color=#acbccf]■ 平地[/color]：移動成本 1
[color=#7eb39b]■ 森林[/color]、[color=#b4b984]■ 沼澤[/color]、[color=#c5a882]■ 丘陵[/color]：移動成本 2
[color=#a6adb8]■ 山脈[/color]、[color=#6ea8ca]■ 水域[/color]：不可通行
單位不能穿越其他單位。地形目前不加防禦，也不遮擋箭矢。

[b]攻擊與技能[/b]
攻擊先判定命中，再判定暴擊。落空仍會消耗 MP 與行動。
劍士：普攻射程 1；重擊消耗 10 MP、傷害 7。
弓箭手：普攻射程 2–3；強力射擊消耗 15 MP、傷害 6、射程 2–4。
我方普攻傷害 4，敵方普攻傷害 3。敵方目前僅使用普通攻擊。

[b]演出與保存[/b]
戰鬥演出中可按 Space / Esc 跳過；跳過仍正常結算一次。
頂端可調整音效、音量、減少動態及演出開關，設定會保存。
可在我方回合、沒有動畫時儲存戰鬥 [Ctrl+S]，從主選單「繼續戰鬥」讀取。
讀檔保留資源與行動狀態；上一份存檔可從主選單「讀取上一份備份」恢復。
敵方全滅即勝利，我方全滅即失敗。
"""
	help_dialog.add_child(help)

func clear_sidebar() -> void:
	for child in sidebar.get_children():
		sidebar.remove_child(child)
		child.queue_free()
	attack_button = null
	skill_button = null
	wait_button = null

func label(text: String, font_size: int = 16) -> Label:
	var item = Label.new()
	item.text = text
	if font_size>=20:item.theme_type_variation="SectionHeading"
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size",font_size)
	sidebar.add_child(item)
	return item

func button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var item = Button.new()
	item.text = text
	item.disabled = disabled
	item.custom_minimum_size.y = 42
	item.pressed.connect(func():
		audio.play("click")
		callback.call())
	sidebar.add_child(item)
	return item

func notice(text: String) -> void:
	current_notice = text
	status_label.text = text
	if is_instance_valid(battle_hud): battle_hud.tip.text = text

func confirm(text: String, callback: Callable) -> void:
	confirm_action = callback
	confirm_dialog.dialog_text = text
	confirm_dialog.popup_centered(Vector2i(460,160))

func invalidate_animation() -> void:
	if is_instance_valid(battle_hud):
		battle_hud.close_modal()
		battle_hud.hide()
	set_combat_layout(false)
	if is_instance_valid(campaign_hub): campaign_hub.hide()
	generation += 1
	announced_phase=""
	if is_instance_valid(phase_banner):phase_banner.abort()
	story_continuation = Callable()
	if is_instance_valid(story_overlay): story_overlay.abort()
	if cinematic != null:
		cinematic.abort()
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()
	board.visual_positions.clear()
	if radial_actions != null:
		radial_actions.hide()
	board.effects.clear()
	board.opened_chests = {}
	board.area_cells = {}
	board.objective_cells = {}
	board.objective_roles = {}
	board.portal_cells={}
	board.landing_tag=""
	board.threat_cells.clear()
	board.inspected_id = ""
	inspected_id = ""
	board.camera_locked = false
	board.dragging = false
	busy = false

func show_menu(free_play: bool = false) -> void:
	if free_play and Campaign.has(str(level.get("levelId",""))): level = store.levels[0].duplicate(true)
	invalidate_animation()
	battle.abandon()
	mode = "MENU"
	selection = ""
	board.selected_id = ""
	board.units = []
	board.reachable = {}
	board.target_cells = {}
	board.path = []
	board.area_cells = {}
	board.objective_cells = {}
	board.objective_roles = {}
	board.show_spawns = false
	var preview = store.map_by_id(level.get("mapId","map_custom"))
	board.map = preview if not preview.is_empty() else store.maps[0]
	state_label.text = "作戰準備"
	context_label.text = "六角戰場"
	clear_sidebar()
	if not free_play:
		state_label.text = "戰間整備"
		context_label.text = "邊境世界地圖"
		label("世界地圖",24)
		button("進入邊境城鎮",func(): campaign_hub.open_town())
		button("隊伍／裝備／道具",func(): RPGUI.show_party(self))
		if not party.pending_ending.is_empty(): button("接續已結算的結尾劇情",func(): Chapter.ending(self))
		elif not Chapter.entry(self).is_empty(): button("繼續戰前劇情／佈陣",func(): Chapter.resume_entry(self))
		button("繼續戰鬥",load_battle,not can_resume_battle() or not party.pending_ending.is_empty())
		if not party.campaign_attempt.is_empty() and party.pending_ending.is_empty():
			button("放棄本次任務",func(): confirm("放棄尚未結算的任務？本場道具消耗、經驗與戰利品將一併取消。",abandon_campaign))
		label("出戰前全員恢復 HP／MP。
換裝會自動保存。",16)
		sidebar.add_child(HSeparator.new())
		button("自由演練／關卡編輯",func(): show_menu(true))
		detail_label.text = "藍旗：已完成　金旗：可出擊　灰旗：未解鎖。城鎮的酒館可打探情報。"
		campaign_hub.open(self)
		notice(party.error if not party.error.is_empty() else "先整備隊伍，再選擇下一場任務。")
		board.queue_redraw()
		return
	button("返回整備據點",show_menu)
	label("選擇關卡",22)
	level_picker = OptionButton.new()
	for i in range(store.levels.size()):
		if Campaign.has(str(store.levels[i].levelId)): continue
		level_picker.add_item(store.levels[i].name)
		level_picker.set_item_metadata(level_picker.item_count-1,i)
		if store.levels[i].levelId == level.get("levelId",""):
			level_picker.select(level_picker.item_count-1)
	sidebar.add_child(level_picker)
	level_picker.item_selected.connect(func(index):
		level = store.levels[int(level_picker.get_item_metadata(index))].duplicate(true)
		show_menu(true))
	var map = store.map_by_id(level.mapId)
	label(map.get("name","未知地圖"),18)
	label(Mission.description(level))
	label("可出戰 %d 人 · 敵方 %d 人" % [level.playerIds.size(),level.enemyIds.size()])
	button("進入關卡" if Chapter.enabled(level) else "開始部署",func(): Chapter.enter(self,level),not party.pending_ending.is_empty())
	if not party.pending_ending.is_empty(): button("接續已結算的結尾劇情",func(): Chapter.ending(self))
	elif not Chapter.entry(self).is_empty(): button("繼續戰前劇情／佈陣",func(): Chapter.resume_entry(self))
	button("繼續戰鬥",load_battle,not FileAccess.file_exists(battle_save_path()))
	if FileAccess.file_exists(battle_save_path()+".bak"):
		button("讀取上一份備份",func(): load_battle(true))
	sidebar.add_child(HSeparator.new())
	button("隊伍／裝備／道具",func(): RPGUI.show_party(self))
	button("關卡編輯",func(): open_level_editor(level))
	button("地圖編輯",func(): open_map_editor(board.map))
	label("滑鼠滾輪縮放棋盤",13)
	detail_label.text = "四種職業，六種地形。每回合先移動，再攻擊或待機。"
	notice("選擇關卡，開始部署。")
	board.queue_redraw()

func begin_deployment(config: Dictionary, map_override: Dictionary = {}, selected_ids: Array = []) -> void:
	var errors: Array[String] = []
	if map_override.is_empty():
		errors = store.validate_level(config)
	if not errors.is_empty():
		notice("\n".join(errors))
		return
	if selected_ids.is_empty() and config.playerIds.size()>Mission.limit(config):
		MissionUI.open(self,config,map_override)
		return
	if Campaign.has(str(config.get("levelId",""))) and not Campaign.unlocked(config.levelId,party.campaign):
		notice("請先完成前置關卡。")
		return
	var roster = config.playerIds if selected_ids.is_empty() else selected_ids
	invalidate_animation()
	var prepared = battle.prepare(store.map_by_id(config.mapId) if map_override.is_empty() else map_override,roster,config.enemyIds,config)
	if not prepared.is_empty():
		notice("\n".join(prepared))
		return
	var campaign_error = party.begin_campaign(battle)
	if not campaign_error.is_empty():
		show_menu()
		notice(campaign_error)
		return
	battle.inventory = party.inventory.duplicate(true)
	battle.loadouts = party.loadouts.duplicate(true)
	battle.progression = party.progression.duplicate(true)
	if Chapter.enabled(config) and Story.valid(intro_story,str(config.get("levelId",""))): battle.story = intro_story.duplicate(true)
	level = config.duplicate(true)
	board.reset_camera()
	mode = "DEPLOYMENT"
	selection = ""
	action_mode = "MOVE"
	refresh_deployment()
	if int(battle.map.radius)>4:
		for key in battle.map.spawnPoints:
			if battle.map.spawnPoints[key]=="PLAYER":
				board.focus_cell(Hex.cell(key))
				break
	notice("開啟部署名單選角色，再點我方出生格；右鍵可收回已部署角色。")
	if not battle.map.get("briefingRoutes",[]).is_empty(): battle_hud.open_briefing()

func refresh_deployment() -> void:
	Chapter.checkpoint(self,"DEPLOY")
	clear_sidebar()
	label("戰前部署",22)
	label(level.name,18)
	for id in battle.allowed_ids:
		var data = Catalog.player(id,Vector3i.ZERO)
		var deployed = not battle.get_unit(id).is_empty()
		var caption = ("%s  %s" % [data.name,Catalog.data().jobs[data.job].name])
		if deployed: caption += " · 已部署"
		var item = button(caption,func():
			selection = id
			refresh_deployment()
			notice("將 %s 放入我方出生格。" % data.name))
		item.toggle_mode = true
		item.button_pressed = selection == id
	label("出戰時恢復全部 HP／MP",13)
	button("自動部署",func():
		battle.auto_deploy()
		selection = ""
		refresh_deployment())
	var count = battle.units.filter(func(u): return u.faction == "PLAYER").size()
	button("開始戰鬥  %d 人" % count,start_battle,count == 0)
	button("返回選單",show_menu)
	sync_board()
	state_label.text = "部署階段"
	context_label.text = "%s  ·  藍色我方／紅色敵方出生點" % battle.map.name
	detail_label.text = "從部署名單選角色後再選位置；右鍵收回。敵方配置已顯示。"

func start_battle() -> void:
	if mode != "DEPLOYMENT":
		return
	var errors = battle.start()
	if not errors.is_empty():
		notice("\n".join(errors))
		return
	mode = "BATTLE"
	selection = ""
	if Chapter.enabled(level):
		Chapter.checkpoint(self,"BATTLE")
		save_battle()
	if battle.phase=="RESULT":
		after_action()
		return
	battle_ui()
	notice("第 1 回合：選擇我方角色。")
	after_action()

func selected_unit() -> Dictionary:
	return battle.get_unit(selection)

func battle_ui() -> void:
	clear_sidebar()
	if mode == "RESULT":
		show_result_controls()
		return
	label("第 %d 回合" % battle.turn,23)
	label("我方回合" if battle.phase == "PLAYER" else "敵方行動中",18)
	label(Mission.description(level),14)
	if level.get("winCondition")=="CHEST_AND_ALL": label(Chapter.progress_text(battle),16)
	RPGUI.add_rewind(self)
	var selected = battle.get_unit(inspected_id) if not inspected_id.is_empty() else selected_unit()
	if selected.is_empty():
		label("選擇我方角色；點敵人查看資料")
	else:
		label(selected.name + " · " + Catalog.data().jobs[selected.job].name,20)
		label("HP %d / %d    MP %d / %d" % [selected.hp,selected.max_hp,selected.mp,selected.max_mp])
		label("已行動" if selected.acted else ("已移動 · 尚可行動" if selected.moved else "尚未移動或行動"),14)
		label("我方" if selected.faction == "PLAYER" else "敵方 · 下次行動威脅以紫紅色標示",14)
		var normal = Catalog.action(selected)
		label("移動 %d  ·  普攻威力 %d
射程 %d–%d 格" % [selected.movement,normal.damage,normal.range_min,normal.range_max],14)
		if selected.faction == "PLAYER":
			var skill = Catalog.action(selected,true)
			if skill.get("effect","")=="guard": label("盾牆：物防／魔防 +%d，維持到下次我方回合" % skill.guard,14)
			label("%s · %d MP
威力 %d · 射程 %d–%d 格" % [skill.name,skill.mp_cost,skill.damage,skill.range_min,skill.range_max],14)
		else:
			label("敵方依法術資源與職業規劃行動。",13)

	RPGUI.battle_controls(self)
	sidebar.add_child(HSeparator.new())
	for unit in battle.units:
		if unit.faction == "PLAYER":
			button("%s  HP %d/%d%s" % [unit.name,unit.hp,unit.max_hp," · 完成" if unit.acted else (" · 已移動" if unit.moved else "")],
				func(): select_unit(unit.id),busy or battle.phase != "PLAYER" or unit.acted)
	var threat_toggle = CheckButton.new()
	threat_toggle.text = "全部敵方威脅 [T]"
	threat_toggle.button_pressed = show_all_threats
	threat_toggle.tooltip_text = "依目前占位預估敵人下次移動後的普攻範圍；不是 AI 必定攻擊的位置。"
	threat_toggle.toggled.connect(func(value):
		show_all_threats = value
		sync_board())
	sidebar.add_child(threat_toggle)
	button("定位角色 [F]",focus_inspected,selected.is_empty() or busy)
	button("重置視角 [Home]",func(): board.reset_camera(),busy)
	button("儲存戰鬥 [Ctrl+S]",request_save_battle,busy or battle.phase != "PLAYER")
	button("結束我方回合",func(): confirm("讓尚未行動的角色全部待機？",end_turn),busy or battle.phase != "PLAYER")
	button("返回選單",func(): confirm("離開這場戰鬥？下次出戰會恢復全部 HP／MP。",show_menu))
	label("右鍵 / Esc：返回或取消\n滾輪：縮放 · 中鍵拖曳：平移",13)
	sync_board()

func sync_radial_actions() -> void:
	attack_button = radial_actions.buttons.ATTACK
	skill_button = radial_actions.buttons.SKILL
	wait_button = radial_actions.buttons.WAIT
	var selected = selected_unit()
	if mode == "BATTLE" and action_mode == "COMMAND" and not busy and battle.can_control(selection):
		radial_actions.configure(selected,board.map.get("chests",{}).has(Hex.key(selected.cell)) and not battle.opened_chests.has(Hex.key(selected.cell)),str(battle.portal_for(selected).get("name","")))
	else:
		radial_actions.hide()

func on_radial_action(action: String) -> void:
	if busy or mode != "BATTLE" or not battle.can_control(selection):
		return
	audio.play("click")
	match action:
		"WAIT": wait_selected()
		"CANCEL": cancel_selection()
		"ITEM": choose_action(action)
		_: choose_action(action)

func view_battle_layer(layer: String) -> void:
	if mode!="BATTLE" or not battle.layers.has(layer):return
	if layer!=battle.view_layer or board.map!=battle.layer_map(layer):
		battle.view_layer=layer
		selection=""
		inspected_id=""
		action_mode="MOVE"
		board.effects.clear()
		board.visual_positions.clear()
		sync_board()
		board.reset_camera()
		for unit in board.units:
			if unit.faction=="PLAYER":
				board.focus_cell(unit.cell)
				break

func select_unit(id: String) -> void:
	if busy or not battle.can_control(id):
		return
	view_battle_layer(battle.get_unit(id).get("layer",""))
	selection = id
	if int(board.map.radius)>4: board.focus_cell(battle.get_unit(id).cell)
	inspected_id = ""
	action_mode = "COMMAND"
	battle_ui()
	notice("直接點選可走格移動，或在角色周圍選擇攻擊、技能與休息。")

func choose_action(value: String) -> void:
	if busy or not battle.can_control(selection) or value not in ["MOVE","ATTACK","SKILL","ITEM"]:
		return
	var unit = selected_unit()
	if value=="ATTACK" and unit.mp<int(Catalog.action(unit).mp_cost):
		notice("MP 不足，無法施放魔彈。")
		return
	if value == "MOVE" and unit.moved:
		return
	if value == "SKILL" and unit.mp < Catalog.action(unit,true).mp_cost:
		notice("MP 不足，無法施放技能。")
		return
	if value=="SKILL" and Catalog.action(unit,true).get("effect","")=="guard":
		if battle.guard_unit(selection):
			selection = ""
			after_action()
		return
	action_mode = value
	selected_item = ""
	battle_ui()
	if value=="ITEM":
		battle_hud.open_items()
		return
	notice({"MOVE":"點選可達格移動。","ITEM":"按下方「選擇道具」，再點自己或相鄰友軍。"}.get(value,"點選射程內的敵人。")+"右鍵 / Esc 返回行動選單。")

func inspect_next_unit() -> void:
	var ordered: Array = []
	for faction in ["PLAYER","ENEMY","NEUTRAL"]:
		for unit in battle.units:
			if unit.hp>0 and unit.faction==faction: ordered.append(unit.id)
	if ordered.is_empty(): return
	var index = (ordered.find(inspected_id)+1) % ordered.size()
	var unit = battle.get_unit(ordered[index])
	view_battle_layer(unit.get("layer",""))
	inspected_id=unit.id
	board.focus_cell(unit.cell)
	battle_ui()
	notice("查看 %s　%s" % [unit.name,Hex.coordinate_label(unit.cell)])

func cancel_selection() -> void:
	if busy:
		return
	audio.play("back")
	inspected_id = ""
	if action_mode in ["MOVE","ATTACK","SKILL","ITEM"] and not selection.is_empty():
		action_mode = "COMMAND"
		notice("已返回角色行動選單；尚未消耗的行動保留。")
	elif not selection.is_empty() and selected_unit().get("moved",false):
		undo_selected_move()
		return
	else:
		selection = ""
		action_mode = "MOVE"
		notice("已取消選取。")
	battle_ui()

func undo_selected_move() -> void:
	if busy or mode!="BATTLE":return
	if battle.undo_move(selection):
		action_mode="COMMAND";selected_item="";battle_ui()
		notice("已退回移動前的位置，可以重新移動。")
	else:notice("無法撤回：原格被占用、已完成行動，或舊存檔沒有移動原點。")

func wait_selected() -> void:
	if busy or mode != "BATTLE" or not battle.can_control(selection):
		return
	var actor_id = selection
	var cell: Vector3i = selected_unit().cell
	if board.map.get("chests",{}).has(Hex.key(cell)) and not battle.opened_chests.has(Hex.key(cell)):
		if battle.open_chest(actor_id,cell):
			audio.play("obtain")
			selection=""
			after_action()
		else:notice("寶箱資料無效，行動未消耗。")
		return
	var portal=battle.portal_for(selected_unit())
	if not portal.is_empty():
		confirm(("" if selected_unit().moved else "這名角色還沒移動。")+"在%s休息，下次我方回合轉移？" % portal.name,func(): finish_wait(actor_id))
	elif not selected_unit().moved:
		confirm("這名角色還沒移動，確定休息並結束行動？",func(): finish_wait(actor_id))
	else:
		finish_wait(actor_id)

func finish_wait(actor_id: String) -> void:
	if busy or mode != "BATTLE" or not battle.can_control(actor_id): return
	if battle.wait_unit(actor_id):
		selection = ""
		after_action()

func end_turn() -> void:
	if busy or mode != "BATTLE":
		return
	battle.end_player_turn()
	selection = ""
	after_action()

func after_action() -> void:
	if play_story(): return
	if battle.phase == "RESULT":
		mode = "RESULT"
		busy = false
		selection = ""
		if battle.result == "VICTORY":
			audio.play("victory")
			var settlement_error = party.claim(battle)
			if not settlement_error.is_empty(): notice(settlement_error)
		else: audio.play("defeat")
		battle_ui()
		return
	battle_ui()
	if battle.phase == "ENEMY":
		run_enemy_turn()
	elif battle.phase=="PLAYER" and not busy:
		announce_phase("PLAYER")

func sync_board() -> void:
	movement_search.clear()
	landing_cache.clear()
	board.landing_tag=""
	if is_instance_valid(battle_hud): battle_hud.hover("")
	board.area_cells = {}
	board.objective_roles = {}
	if mode in ["BATTLE","DEPLOYMENT","RESULT"]:
		for id in level.get("protectedIds",[]): board.objective_roles[id] = "[保護] "
		if level.get("winCondition")=="TARGET": board.objective_roles["enemy_%d" % int(level.get("targetEnemyIndex",0))] = "[目標] "
	board.objective_cells = MissionUI.goal_cells(level,battle.map) if battle.view_layer.is_empty() and mode in ["BATTLE","DEPLOYMENT","RESULT"] else {}
	if mode in ["BATTLE","DEPLOYMENT","RESULT"]:
		board.map = battle.layer_map(battle.view_layer)
		board.portal_cells=battle.portals(battle.view_layer)
		board.invalid_cells = {}
		board.units = battle.local_units(battle.view_layer)
		board.opened_chests = battle.opened_chests
	board.selected_id = selection
	board.inspected_id = inspected_id
	board.camera_locked = busy
	board.threat_cells = {}
	if mode == "BATTLE" and not busy:
		for enemy in board.units:
			if enemy.faction == "ENEMY" and (show_all_threats or enemy.id == inspected_id):
				board.threat_cells.merge(Rules.threat_cells(board.map,enemy,board.units,Catalog.action(enemy)))
	board.show_spawns = mode in ["DEPLOYMENT","MAP_EDITOR"]
	board.reachable = {}
	board.target_cells = {}
	board.path = []
	if mode == "BATTLE":
		state_label.text = "第 %d 回合  ·  %s" % [battle.turn,"我方回合" if battle.phase == "PLAYER" else "敵方回合"]
		context_label.text = "%s  ·  %s" % [board.map.name,Mission.victory_text(level)]
		detail_label.text = "選擇角色，在棋子周圍下達指令；右鍵 / Esc 返回或取消。"
		var unit = selected_unit()
		if not busy and not unit.is_empty() and battle.can_control(selection):
			if action_mode in ["MOVE","COMMAND"] and not selected_unit().get("moved",true):
				movement_search = battle.reachable(selection)
				board.reachable = movement_search.get("costs",{}).duplicate()
				board.reachable.erase(Hex.key(unit.cell))
			elif action_mode in ["ATTACK","SKILL"]:
				var action = Catalog.action(unit,action_mode == "SKILL")
				if unit.mp >= action.mp_cost:
					for cell in Hex.map_cells(board.map):
						var distance = Hex.distance(unit.cell,cell)
						if distance >= action.range_min and distance <= action.range_max:
							board.target_cells[Hex.key(cell)] = true
	RPGUI.sync_targets(self)
	sync_radial_actions()
	if is_instance_valid(battle_hud): battle_hud.sync()
	board.queue_redraw()

func on_cell_hovered(cell: Vector3i) -> void:
	if is_instance_valid(battle_hud) and battle_hud.visible and battle_hud.modal.visible: return
	board.area_cells = {}
	board.landing_tag=""
	hover_cell = cell
	if not Hex.contains(board.map,cell):
		detail_label.text = ""
		if is_instance_valid(battle_hud): battle_hud.hover("")
		board.path = []
		board.queue_redraw()
		return
	var terrain = board.map.terrains.get(Hex.key(cell),"PLAIN")
	var terrain_names = {"PLAIN":"平地","FOREST":"森林","SWAMP":"沼澤","HILLS":"丘陵","MOUNTAIN":"山脈","WATER":"水域"}
	var cost = Hex.terrain_cost(board.map,cell)
	var detail = "%s · %s" % [terrain_names.get(terrain,terrain),"不可通行" if cost < 0 else "移動成本 %d" % cost]
	if board.portal_cells.has(Hex.key(cell)):
		detail += "　｜　%s · 休息後於下次我方回合轉移" % board.portal_cells[Hex.key(cell)].name
	var target = Rules.unit_at(board.units,cell)
	if not target.is_empty():
		detail += "  |  %s  HP %d/%d  MP %d/%d" % [target.name,target.hp,target.max_hp,target.mp,target.max_mp]
	if mode == "BATTLE" and not busy and battle.can_control(selection):
		var unit = selected_unit()
		if action_mode in ["MOVE","COMMAND"] and not selected_unit().get("moved",true):
			board.path = Hex.route(movement_search,cell)
			if not board.path.is_empty():
				if not landing_cache.has(cell):
					landing_cache[cell]=Rules.landing_threats(board.map,board.units,unit,cell)
				var threats: Array=landing_cache[cell]
				if not threats.is_empty():
					board.landing_cell=cell
					board.landing_tag="%d 名敵軍可普攻" % threats.size()
					detail+="\n"+("、".join(threats) if forecast_details else "按住 Shift 查看威脅來源與普攻射程")
		elif action_mode in ["ATTACK","SKILL"] and not target.is_empty():
			var action = Catalog.action(unit,action_mode == "SKILL")
			if Rules.can_attack(unit,target,action):
				var odds = Rules.forecast(unit,target,action)
				detail = "%s　→　%s　｜　%s" % [unit.name,target.name,action.name]
				detail += "\n對此目標命中　%d%%\n命中後暴擊　%d%%\n一般傷害　%d　／　暴擊傷害　%d" % [odds.hit,odds.critical,odds.normal_damage,odds.critical_damage]
				if forecast_details:
					detail += "\n自身命中 %d　招式 %+d　敵方迴避 −%d　（下限 %d%%／上限 %d%%）" % [odds.accuracy,odds.action_accuracy,odds.evasion,odds.hit_min,odds.hit_max]
				else:
					detail += "\n按住 Shift 查看命中明細"
				if int(action.get("radius",0))>0:
					for offset in Hex.cells(int(action.radius)):
						if Hex.contains(board.map,cell+offset): board.area_cells[Hex.key(cell+offset)] = true
					detail += " · 範圍內只傷敵人"
			else:
				detail += "  |  "+Rules.attack_error(unit,target,action)
	detail_label.text = detail
	if is_instance_valid(battle_hud): battle_hud.hover(detail)
	board.queue_redraw()

func on_cell_clicked(cell: Vector3i, mouse_button: int) -> void:
	if is_instance_valid(battle_hud) and battle_hud.visible and battle_hud.modal.visible: return
	if mode == "MAP_EDITOR":
		if mouse_button == MOUSE_BUTTON_LEFT:
			paint_cell(cell)
		return
	if mode == "DEPLOYMENT":
		if mouse_button == MOUSE_BUTTON_RIGHT:
			battle.recall(cell)
			refresh_deployment()
		elif mouse_button == MOUSE_BUTTON_LEFT:
			if selection.is_empty():
				notice("先選擇左側要部署的角色。")
			elif battle.deploy(selection,cell):
				selection = ""
				refresh_deployment()
			else:
				notice("請選擇可通行的我方出生格。")
		return
	if mode != "BATTLE" or busy or battle.phase != "PLAYER":
		return
	if mouse_button == MOUSE_BUTTON_RIGHT:
		if selection.is_empty(): inspect_next_unit()
		else: cancel_selection()
		return
	if mouse_button != MOUSE_BUTTON_LEFT:
		return
	if action_mode=="ITEM":
		var friend = Rules.unit_at(board.units,cell)
		if battle.use_item(selection,str(friend.get("id","")),selected_item):
			audio.play("obtain")
			selection = ""
			selected_item = ""
			action_mode = "MOVE"
			after_action()
		else: notice("先選道具，再點需要回復的自己或相鄰友軍；無效操作不消耗。")
		return
	var clicked = Rules.unit_at(board.units,cell)
	if not clicked.is_empty() and (selection.is_empty() or action_mode == "COMMAND") and not battle.can_control(clicked.id):
		selection = ""
		inspected_id = clicked.id
		action_mode = "COMMAND"
		battle_ui()
		notice("查看角色資料；右鍵查看下一名，Esc 關閉。紫紅色標示為依目前占位預估的下一次普攻威脅。")
		return
	if not clicked.is_empty() and clicked.faction == "PLAYER" and action_mode not in ["ATTACK","SKILL"]:
		select_unit(clicked.id)
		return
	if not battle.can_control(selection):
		return
	if action_mode in ["MOVE","COMMAND"] and not selected_unit().get("moved",true):
		var unit = selected_unit()
		var origin: Vector3i = unit.cell
		var path = battle.move_unit(selection,cell)
		if path.is_empty():
			notice("無法移動到這裡；請選擇範圍內的空格。")
			return
		busy = true
		var token = generation
		var id = selection
		battle_ui()
		await animate_movement(id,origin,path,token)
		if token != generation:
			return
		busy = false
		if battle.phase=="RESULT":
			after_action()
			return
		action_mode = "COMMAND"
		battle_ui()
		notice("移動完成。從角色周圍選擇攻擊、技能或待機。")
		play_story()
	elif action_mode in ["ATTACK","SKILL"]:
		var attacker_snapshot = selected_unit().duplicate(true)
		var target_snapshot = clicked.duplicate(true)
		var attack_action = Catalog.action(attacker_snapshot,action_mode == "SKILL")
		var result = battle.attack(selection,str(clicked.get("id","")),action_mode == "SKILL")
		if not result.ok:
			notice(Rules.attack_error(attacker_snapshot,target_snapshot,attack_action)+" 行動未消耗。")
			return
		var token = generation
		await present_combat(attacker_snapshot,target_snapshot,attack_action,result)
		if token != generation:
			return
		for hit in result.get("hits",[{"cell":cell,"damage":result.damage}]):
			board.add_damage(hit.cell,int(hit.damage),hit.get("landed",true),hit.get("critical",false))
		selection = ""
		action_mode = "MOVE"
		after_action()

func present_combat(actor: Dictionary, target: Dictionary, action: Dictionary, result: Dictionary) -> void:
	var strike="spell" if action.get("damage_type")=="magic" else ("bow" if actor.job=="archer" else "blade")
	audio.play(strike)
	if not combat_cinematics:
		if result.get("landed",true): audio.play("hit")
		return
	var token = generation
	busy = true
	sync_board()
	cinematic.begin(actor,target,action,int(result.damage),maxi(0,int(target.hp)-int(result.damage)),reduced_motion,result.get("landed",true),result.get("critical",false))
	await cinematic.finished
	if token == generation:
		busy = false

func animate_movement(id: String, origin: Vector3i, path: Array, token: int) -> void:
	var previous = origin
	for cell in path:
		if int(battle.map.radius)>4: board.focus_cell(cell)
		if token != generation:
			return
		# Store logical cells, not cached pixels, so resize cannot detach a moving unit.
		board.visual_positions[id] = {"from":previous,"to":cell,"weight":0.0}
		if reduced_motion:
			board.visual_positions[id].weight = 1.0
		else:
			active_tween = create_tween()
			active_tween.tween_method(func(value):
				if token == generation and board.visual_positions.has(id):
					board.visual_positions[id].weight = value
					board.queue_redraw(),0.0,1.0,0.12)
			audio.play("move")
			await get_tree().create_timer(0.13).timeout
		previous = cell
	if token == generation:
		board.visual_positions.erase(id)
		board.queue_redraw()

func run_enemy_turn() -> void:
	if busy or mode != "BATTLE":
		return
	busy = true
	var token = generation
	battle_ui()
	notice("敵方正在行動。")
	await announce_phase("ENEMY")
	if token!=generation:return
	busy=true
	var ids = battle.units.filter(func(u): return u.faction == "ENEMY").map(func(u): return u.id)
	for id in ids:
		if token != generation or battle.phase != "ENEMY":
			break
		var unit = battle.get_unit(id)
		if unit.is_empty():
			continue
		view_battle_layer(unit.get("layer",""))
		var plan = battle.enemy_plan(id)
		await animate_movement(id,unit.cell,plan.path,token)
		if token != generation:
			return
		var target = battle.get_unit(str(plan.target_id))
		var attacker_snapshot = unit.duplicate(true)
		var target_snapshot = target.duplicate(true)
		var result = battle.commit_enemy(id,plan)
		if result.get("ok",false):
			await present_combat(attacker_snapshot,target_snapshot,Catalog.action(attacker_snapshot,bool(plan.get("skill",false))),result)
			if token != generation:
				return
			busy = true
			for hit in result.hits:
				board.add_damage(hit.cell,int(hit.damage),hit.landed,hit.critical)
		battle_ui()
		if not reduced_motion:
			await get_tree().create_timer(0.2).timeout
	if token != generation:
		return
	busy = false
	if battle.phase == "RESULT":
		after_action()
	else:
		battle.next_round()
		if battle.phase=="RESULT":
			after_action()
			return
		selection = ""
		action_mode = "MOVE"
		battle_ui()
		if not battle.arrival_id.is_empty(): board.focus_cell(battle.get_unit(battle.arrival_id).cell)
		notice("第 %d 回合：我方行動。%s" % [battle.turn,battle.transfer_report])
		after_action()

func show_result_controls() -> void:
	var victory = battle.result == "VICTORY"
	label("戰鬥勝利" if victory else "戰鬥失敗",28)
	label("VICTORY" if victory else "DEFEAT",18)
	label("完成於第 %d 回合" % battle.turn)
	label(battle.result_reason if not battle.result_reason.is_empty() else ("目標已完成。" if victory else "我方全軍覆沒。"))
	RPGUI.result_controls(self)
	label("下次出戰將恢復全部 HP／MP。",14)
	if Chapter.enabled(level): Chapter.result_buttons(self)
	else:
		button("重新部署",func(): begin_deployment(level,battle.map.duplicate(true)))
		button("返回選單",show_menu)
	sync_board()
	state_label.text = "戰鬥結束"
	context_label.text = level.name
	detail_label.text = "本場戰鬥已結束；重新部署可開始新的一場。"
	notice("戰鬥結束。可重新部署或返回選單。")
	if Chapter.enabled(level):
		detail_label.text = "確認結算後觀看結尾，並返回關卡選單。" if victory else "選擇退出關卡、回合回溯或重新再戰。"
		notice(detail_label.text)

func open_level_editor(config: Dictionary) -> void:
	invalidate_animation()
	mode = "LEVEL_EDITOR"
	editing_level = config.duplicate(true)
	render_level_editor()

func render_level_editor() -> void:
	clear_sidebar()
	label("關卡編輯",22)
	name_input = LineEdit.new()
	name_input.text = editing_level.name
	name_input.placeholder_text = "關卡名稱"
	sidebar.add_child(name_input)
	name_input.text_changed.connect(func(value): editing_level.name = value)
	map_picker = OptionButton.new()
	for i in range(store.maps.size()):
		map_picker.add_item(store.maps[i].name)
		if store.maps[i].mapId == editing_level.mapId:
			map_picker.select(i)
	sidebar.add_child(map_picker)
	map_picker.item_selected.connect(func(index):
		editing_level.mapId = store.maps[index].mapId
		render_level_editor())
	label("可供玩家挑選的角色",18)
	for row in Catalog.roster():
		var item = CheckBox.new()
		item.text = row.name+" · "+Catalog.data().jobs[row.job].name
		item.button_pressed = editing_level.playerIds.has(row.id)
		item.toggled.connect(func(value):
			if value and not editing_level.playerIds.has(row.id):
				editing_level.playerIds.append(row.id)
			elif not value:
				editing_level.playerIds.erase(row.id)
				for field in ["requiredIds","protectedIds"]:
					if editing_level.has(field): editing_level[field].erase(row.id)
			render_level_editor())
		sidebar.add_child(item)
	label("敵方陣容",18)
	if not editing_level.has("enemyLevels"):
		editing_level.enemyLevels = []
		for unused in editing_level.enemyIds: editing_level.enemyLevels.append(1)
	for i in range(editing_level.enemyIds.size()):
		var row_box = HBoxContainer.new()
		sidebar.add_child(row_box)
		var picker = OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var enemy_ids = Catalog.data().enemies.keys()
		for j in range(enemy_ids.size()):
			picker.add_item(Catalog.data().enemies[enemy_ids[j]].name)
			if enemy_ids[j] == editing_level.enemyIds[i]:
				picker.select(j)
		picker.item_selected.connect(func(index):
			editing_level.enemyIds[i] = enemy_ids[index]
			render_level_editor())
		row_box.add_child(picker)
		var enemy_level = SpinBox.new()
		enemy_level.min_value = 1
		enemy_level.max_value = 20
		enemy_level.step = 1
		enemy_level.prefix = "Lv."
		enemy_level.value = editing_level.enemyLevels[i]
		enemy_level.tooltip_text = "敵軍等級（依職業固定成長）"
		enemy_level.value_changed.connect(func(value): editing_level.enemyLevels[i] = int(value))
		row_box.add_child(enemy_level)
		var remove = Button.new()
		remove.text = "−"
		remove.tooltip_text = "移除此敵人"
		remove.pressed.connect(func():
			if editing_level.get("winCondition")=="TARGET":
				var target_index = int(editing_level.get("targetEnemyIndex",0))
				editing_level.targetEnemyIndex = -1 if i==target_index else (target_index-1 if i<target_index else target_index)
			editing_level.enemyIds.remove_at(i)
			editing_level.enemyLevels.remove_at(i)
			render_level_editor())
		row_box.add_child(remove)
	button("加入敵人",func():
		editing_level.enemyIds.append("enemy_swordsman_base")
		editing_level.enemyLevels.append(1)
		render_level_editor())
	MissionUI.editor(self)
	button("儲存關卡",save_level)
	button("另存新關卡",func():
		editing_level.levelId = "level_%d" % Time.get_ticks_usec()
		save_level())
	button("試玩部署",func():
		var errors = store.validate_level(editing_level)
		if errors.is_empty(): MissionUI.open(self,editing_level)
		else: notice("\n".join(errors)))
	button("編輯這張地圖",func(): open_map_editor(store.map_by_id(editing_level.mapId)))
	button("返回選單",show_menu)
	board.map = store.map_by_id(editing_level.mapId)
	board.units = []
	board.show_spawns = true
	board.objective_cells = MissionUI.goal_cells(editing_level,board.map)
	board.reachable = {}
	board.target_cells = {}
	board.path = []
	board.selected_id = ""
	board.queue_redraw()
	state_label.text = "關卡編輯"
	context_label.text = "配置出戰名單與敵軍"
	detail_label.text = "所選角色形成候選池；玩家在戰前按上限選出本場隊伍。"
	notice("編輯後儲存，或直接試玩部署。")

func save_level() -> void:
	var errors = store.save_level(editing_level)
	if errors.is_empty():
		level = editing_level.duplicate(true)
		notice("關卡已儲存。")
	else:
		notice("\n".join(errors))

func open_map_editor(map: Dictionary) -> void:
	invalidate_animation()
	mode = "MAP_EDITOR"
	editing_map = map.duplicate(true)
	map_editor = MapEditor.new()
	editor_radius = int(map.radius)
	generator_preview = {}
	board.reset_camera()
	selection = ""
	brush = "PLAIN"
	render_map_editor()

func render_map_editor() -> void:
	generator_preview = {}
	stroke_active = false
	clear_sidebar()
	label("地圖編輯",22)
	var picker = OptionButton.new()
	for i in range(store.maps.size()):
		picker.add_item(store.maps[i].name)
		if store.maps[i].mapId == editing_map.mapId:
			picker.select(i)
	sidebar.add_child(picker)
	picker.item_selected.connect(func(index):
		confirm("載入另一張地圖？尚未儲存的編輯將捨棄。",func(): open_map_editor(store.maps[index])))
	name_input = LineEdit.new()
	name_input.text = editing_map.name
	sidebar.add_child(name_input)
	name_input.text_changed.connect(func(value): editing_map.name = value)
	label("地形筆刷",18)
	var names = {"CHEST":"放置木寶箱","ERASE_CHEST":"移除寶箱","PLAIN":"平地 · 1","FOREST":"森林 · 2","SWAMP":"沼澤 · 2","HILLS":"丘陵 · 2","MOUNTAIN":"山脈 · 禁行","WATER":"水域 · 禁行","PLAYER":"我方出生點","ENEMY":"敵方出生點","CLEAR":"清除出生點"}
	var brushes = GridContainer.new()
	brushes.columns = 2
	sidebar.add_child(brushes)
	for key in names:
		var item = Button.new()
		item.text = names[key]
		item.toggle_mode = true
		item.button_pressed = brush == key
		item.pressed.connect(func():
			brush = key
			render_map_editor())
		brushes.add_child(item)
	label("筆刷範圍 / 地圖尺寸",18)
	var brush_size = SpinBox.new()
	brush_size.min_value = 0
	brush_size.max_value = 3
	brush_size.value = brush_radius
	brush_size.prefix = "筆刷半徑 "
	brush_size.value_changed.connect(func(value): brush_radius = int(value))
	sidebar.add_child(brush_size)
	var fill_toggle = CheckButton.new()
	fill_toggle.text = "填滿同地形區域"
	fill_toggle.button_pressed = fill_brush
	fill_toggle.toggled.connect(func(value): fill_brush = value)
	sidebar.add_child(fill_toggle)
	button("復原 Ctrl+Z",func():
		editing_map = map_editor.undo(editing_map)
		render_map_editor())
	button("重做 Ctrl+Y",func():
		editing_map = map_editor.redo(editing_map)
		render_map_editor())
	var radius_input = SpinBox.new()
	radius_input.min_value = 1
	radius_input.max_value = Hex.MAX_RADIUS
	radius_input.value = editor_radius
	radius_input.prefix = "地圖半徑 "
	radius_input.value_changed.connect(func(value): editor_radius = int(value))
	sidebar.add_child(radius_input)
	button("套用尺寸（可復原）",func():
		map_editor.checkpoint(editing_map)
		map_editor.resize(editing_map,editor_radius)
		render_map_editor())
	label("規則生成",18)
	var seed_input = SpinBox.new()
	seed_input.min_value = 0
	seed_input.max_value = 2147483647
	seed_input.value = generator_seed
	seed_input.prefix = "種子 "
	seed_input.value_changed.connect(func(value): generator_seed = int(value))
	sidebar.add_child(seed_input)
	var ratio_input = SpinBox.new()
	ratio_input.min_value = 0
	ratio_input.max_value = 45
	ratio_input.value = generator_ratio*100
	ratio_input.suffix = "% 山水目標"
	ratio_input.value_changed.connect(func(value): generator_ratio = value/100.0)
	sidebar.add_child(ratio_input)
	button("一鍵生成預覽",func():
		generator_preview = MapGenerator.generate(editor_radius,generator_seed,generator_ratio)
		board.map = generator_preview
		board.invalid_cells = {}
		board.queue_redraw()
		notice("生成預覽：%d 格。套用後才改變編輯內容。" % Hex.cells(editor_radius).size()))
	button("套用生成結果",func():
		if generator_preview.is_empty():
			notice("請先生成預覽。")
			return
		map_editor.checkpoint(editing_map)
		var old_id = editing_map.mapId
		var old_name = editing_map.name
		editing_map = generator_preview.duplicate(true)
		editing_map.mapId = old_id
		editing_map.name = old_name
		generator_preview = {}
		render_map_editor())
	button("返回編輯內容",func():
		generator_preview = {}
		render_map_editor())
	button("檢查連通與山水群落",validate_editor_map)
	button("鏡頭回到中央",board.reset_camera)
	button("儲存地圖",save_map)
	button("匯出 JSON",func():
		if OS.has_feature("web"):
			var report = MapGenerator.diagnose(editing_map)
			if not report.errors.is_empty():
				validate_editor_map()
				return
			JavaScriptBridge.download_buffer(JSON.stringify(editing_map,"\t").to_utf8_buffer(),str(editing_map.mapId)+".json","application/json")
			return
		file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		file_dialog.current_file = str(editing_map.mapId)+".json"
		file_dialog.popup_centered_ratio(0.7))
	button("匯入 JSON",func():
		if OS.has_feature("web"):
			web_import_callback = JavaScriptBridge.create_callback(web_map_received)
			JavaScriptBridge.get_interface("window").hexMapImport = web_import_callback
			JavaScriptBridge.eval("var pick=document.createElement('input');pick.type='file';pick.accept='.json,application/json';pick.onchange=async()=>{const f=pick.files[0];if(f)window.hexMapImport(f.size>1048576?'':await f.text());};pick.click();")
			return
		file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		file_dialog.popup_centered_ratio(0.7))
	button("新增空白地圖",func():
		confirm("建立新地圖？尚未儲存的編輯將捨棄。",func():
			open_map_editor({"mapId":"map_%d" % Time.get_ticks_usec(),"name":"新地圖","radius":4,"terrains":{},"spawnPoints":{}})))
	button("返回關卡編輯",func():
		confirm("離開地圖編輯？請先儲存要保留的變更。",func(): open_level_editor(editing_level if not editing_level.is_empty() else level)))
	button("返回選單",func():
		confirm("返回選單？未儲存的編輯將捨棄。",show_menu))
	board.map = editing_map
	board.units = []
	board.selected_id = ""
	board.reachable = {}
	board.target_cells = {}
	board.path = []
	board.show_spawns = true
	board.invalid_cells = {}
	board.queue_redraw()
	state_label.text = "地圖編輯"
	context_label.text = "%s  ·  半徑 %d" % [editing_map.name,editing_map.radius]
	detail_label.text = "左鍵拖曳繪製 · 中鍵移動 · 滾輪縮放 · 右下小地圖定位 · Ctrl+Z / Y 復原重做"

func paint_cell(cell: Vector3i) -> void:
	if not generator_preview.is_empty():
		notice("目前為生成預覽，請先套用或返回編輯內容。")
		return
	if not stroke_active:
		map_editor.checkpoint(editing_map)
		stroke_active = true
	if brush in ["CHEST","ERASE_CHEST"]:
		if not editing_map.has("chests"): editing_map.chests = {}
		if brush=="ERASE_CHEST": editing_map.chests.erase(Hex.key(cell))
		elif Hex.terrain_cost(editing_map,cell)>0: editing_map.chests[Hex.key(cell)] = "wooden"
	else:
		map_editor.paint(editing_map,cell,brush,brush_radius,fill_brush)
	board.invalidate_terrain()
	board.invalid_cells = {}
	board.queue_redraw()

func validate_editor_map() -> void:
	var report = MapGenerator.diagnose(editing_map)
	board.invalid_cells = report.cells
	board.queue_redraw()
	notice("規則檢查通過：可走區連通，山水群落至少 3 格。" if report.errors.is_empty() else "\n".join(report.errors))

func save_map() -> void:
	var report = MapGenerator.diagnose(editing_map)
	if not report.errors.is_empty():
		validate_editor_map()
		return
	var errors = store.save_map(editing_map)
	if errors.is_empty():
		notice("地圖已儲存。")
	else:
		notice("\n".join(errors))

func on_file_selected(path: String) -> void:
	if mode != "MAP_EDITOR":
		return
	if file_dialog.file_mode == FileDialog.FILE_MODE_OPEN_FILE:
		var result = store.import_map(path)
		if result.ok:
			open_map_editor(result.map)
			notice("已載入地圖；按「儲存地圖」後才會寫入資料庫。")
		else:
			notice(result.message)
	else:
		var report = MapGenerator.diagnose(editing_map)
		if not report.errors.is_empty():
			validate_editor_map()
			return
		var error = store.export_map(path,editing_map)
		notice("地圖已匯出。" if error.is_empty() else error)

func web_map_received(args: Array) -> void:
	if mode != "MAP_EDITOR" or args.is_empty(): return
	var text = str(args[0])
	if text.is_empty() or text.to_utf8_buffer().size()>1048576:
		notice("地圖檔案為空或超過 1 MB。")
		return
	var value = JSON.parse_string(text)
	var errors = Hex.validate_map(value)
	if value is Dictionary: errors.append_array(Catalog.validate_chest_tables(value))
	if not errors.is_empty():
		notice("\n".join(errors))
		return
	open_map_editor(value)
	notice("已載入地圖；按「儲存地圖」後才會寫入資料庫。")

func focus_inspected() -> void:
	var unit = battle.get_unit(inspected_id if not inspected_id.is_empty() else selection)
	if not busy and not unit.is_empty():
		board.focus_cell(unit.cell)

func show_help() -> void:
	if not busy:
		help_dialog.popup_centered(Vector2i(680,540))

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(battle_hud) and battle_hud.visible and battle_hud.modal.visible:
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo or busy:
		return
	if confirm_dialog.visible or file_dialog.visible or help_dialog.visible:
		return
	if is_instance_valid(campaign_hub) and campaign_hub.visible and event.keycode == KEY_ESCAPE:
		campaign_hub.handle_escape()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_F3:
		performance_label.visible = not performance_label.visible
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_F1:
		show_help()
		get_viewport().set_input_as_handled()
		return
	if mode == "MAP_EDITOR" and event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]:
		editing_map = map_editor.undo(editing_map) if event.keycode == KEY_Z else map_editor.redo(editing_map)
		generator_preview = {}
		render_map_editor()
		get_viewport().set_input_as_handled()
		return
	if mode != "BATTLE":
		return
	if event.ctrl_pressed and event.keycode == KEY_S:
		request_save_battle()
		get_viewport().set_input_as_handled()
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	if event.keycode == KEY_HOME:
		board.reset_camera()
	elif event.keycode == KEY_F:
		focus_inspected()
	elif event.keycode == KEY_T:
		show_all_threats = not show_all_threats
		battle_ui()
	elif event.keycode == KEY_ESCAPE and not inspected_id.is_empty():
		cancel_selection()
	else:
		var shortcuts = {KEY_A:"ATTACK",KEY_S:"SKILL",KEY_W:"WAIT",KEY_I:"ITEM",KEY_ESCAPE:"CANCEL"}
		if not shortcuts.has(event.keycode):
			return
		on_radial_action(shortcuts[event.keycode])
	get_viewport().set_input_as_handled()

func battle_save_path() -> String:
	return party.path.get_base_dir().path_join("battle.json")

func request_save_battle() -> void:
	if busy or mode != "BATTLE" or battle.phase != "PLAYER":
		return
	if FileAccess.file_exists(battle_save_path()):
		confirm("覆寫先前的戰鬥存檔？上一份會保留為備份。",save_battle)
	else:
		save_battle()

func save_battle() -> void:
	if busy or mode != "BATTLE" or battle.phase != "PLAYER":
		return
	var error = Saves.write(battle_save_path(),Saves.snapshot(battle,level))
	notice("戰鬥已儲存；可從主選單繼續。" if error.is_empty() else error)

func load_battle(from_backup: bool = false) -> void:
	if busy or mode != "MENU":
		return
	if not party.pending_ending.is_empty():
		Chapter.ending(self)
		return
	var loaded = Saves.read(battle_save_path()+(".bak" if from_backup else ""))
	if not loaded.ok:
		notice(loaded.message)
		return
	invalidate_animation()
	if party.settled_ids.has(loaded.get("rpg",{}).get("battle_id","")):
		notice("這場戰鬥已結算，不能載入舊快照再次領取戰利品。")
		return
	if (Campaign.has(str(loaded.level.get("levelId",""))) or not party.campaign.is_empty() or not party.campaign_attempt.is_empty()) and party.campaign_attempt.get("battle_id","")!=loaded.get("rpg",{}).get("battle_id",""):
		notice("這場出擊已放棄或已被新任務取代，無法讀取。")
		return
	Saves.restore(battle,loaded)
	if loaded.get("rpg",{}).is_empty():
		battle.inventory = party.inventory.duplicate(true)
		battle.loadouts = party.loadouts.duplicate(true)
		battle.history.clear()
		battle.capture_round()
	level = loaded.level.duplicate(true)
	selection = ""
	inspected_id = ""
	action_mode = "COMMAND"
	mode = "BATTLE"
	board.reset_camera()
	battle_ui()
	notice("%s第 %d 回合；HP／MP 與已移動／已行動狀態均保留。" % ["已從備份恢復" if from_backup else "已繼續",battle.turn])
	play_story()

func persist_preferences() -> void:
	var error = preferences.save()
	if not error.is_empty() and status_label != null:
		notice("設定保存失敗："+error)

func _exit_tree() -> void:
	generation += 1
	if is_instance_valid(cinematic):
		cinematic.abort()
	if is_instance_valid(settings_timer) and not settings_timer.is_stopped():
		preferences.save()

func _process(delta: float) -> void:
	performance_clock += delta
	if performance_clock < 0.5 or performance_label == null: return
	performance_clock = 0.0
	if performance_label.visible:
		performance_label.text = "FPS %d / 60 · 引擎幀時間 %.2f ms\nGodot 記憶體 %.1f MiB · VRAM %.1f MiB · Draw %d" % [Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

func rewind_battle(target: int) -> void:
	if busy or battle.settled: return
	if battle.rewind_to(target):
		invalidate_animation()
		mode = "BATTLE"
		selection = ""
		inspected_id = ""
		action_mode = "COMMAND"
		battle_ui()
		notice("已回到第 %d 回合開始；背包、寶箱與隨機狀態同步還原。" % target)
		play_story()

func play_story() -> bool:
	if is_instance_valid(story_overlay) and story_overlay.visible: return true
	if not mode in ["BATTLE","RESULT"]: return false
	var queue = Story.collect(battle)
	if queue.is_empty(): return false
	busy = true
	selection = ""
	battle_ui()
	story_overlay.play(queue,battle.story)
	return true

func story_finished() -> void:
	busy = false
	var next = story_continuation
	story_continuation = Callable()
	if next.is_valid(): next.call()
	else: after_action()

func abandon_campaign() -> void:
	var failure = party.abandon_campaign()
	if not failure.is_empty():
		notice(failure)
		return
	var checkpoint_file = Chapter.checkpoint_path(self)
	if FileAccess.file_exists(checkpoint_file): DirAccess.remove_absolute(checkpoint_file)
	show_menu()
	notice("已返回出擊前的隊伍狀態；未結算的物品與經驗已取消。")

func can_resume_battle() -> bool:
	if not FileAccess.file_exists(battle_save_path()): return false
	var file = FileAccess.open(battle_save_path(),FileAccess.READ)
	if file==null or file.get_length()>Saves.MAX_BYTES: return false
	var parser = JSON.new()
	if parser.parse(file.get_as_text())!=OK: return true
	var value = parser.data
	if not value is Dictionary or not value.get("rpg") is Dictionary: return true
	var id = str(value.rpg.get("battle_id",""))
	if party.settled_ids.has(id): return false
	if not party.campaign.is_empty() or not party.campaign_attempt.is_empty() or (value.get("level") is Dictionary and Campaign.has(str(value.level.get("levelId","")))):
		return party.campaign_attempt.get("battle_id","")==id
	return true

func set_combat_layout(active: bool) -> void:
	if combat_layout==active or not is_instance_valid(shell_root):return
	combat_layout=active
	var column=board.get_parent()
	var body=column.get_parent()
	var root=body.get_parent()
	for child in root.get_children():
		if child!=body:child.visible=not active
	for child in body.get_children():
		if child!=column:child.visible=not active
	for child in column.get_children():
		if child!=board:child.visible=not active
	for key in ["margin_left","margin_right","margin_top","margin_bottom"]:shell_root.add_theme_constant_override(key,0 if active else 20)
	root.add_theme_constant_override("separation",0 if active else 9)
	column.add_theme_constant_override("separation",0 if active else 9)
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode==KEY_SHIFT and not event.echo:
		forecast_details=event.pressed
		if mode=="BATTLE" and action_mode in ["ATTACK","SKILL","COMMAND","MOVE"]: on_cell_hovered(hover_cell)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and not busy and not confirm_dialog.visible and not help_dialog.visible and is_instance_valid(battle_hud) and battle_hud.modal.visible and battle_hud.modal_kind=="result":
		var presentation=battle_hud.modal.find_child("VictoryPresentation",true,false)
		if presentation!=null:
			if event.button_index==MOUSE_BUTTON_LEFT:
				if presentation.stage==0: get_viewport().set_input_as_handled()
				return
			if presentation.stage==0:presentation.next_stage()
			else:presentation.finish_animation()
			get_viewport().set_input_as_handled();return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not busy and not confirm_dialog.visible and is_instance_valid(battle_hud) and battle_hud.modal.visible and battle_hud.modal_kind in ["items","status"] and not help_dialog.visible and not file_dialog.visible:
		battle_hud.close_modal();get_viewport().set_input_as_handled();return
	if not event is InputEventKey or not event.pressed or event.echo or busy:return
	if not is_instance_valid(battle_hud) or not battle_hud.visible:return
	if confirm_dialog.visible or file_dialog.visible or help_dialog.visible:return
	if event.keycode==KEY_TAB:
		battle_hud.toggle_overview();get_viewport().set_input_as_handled()
	elif event.keycode==KEY_ESCAPE:
		if battle_hud.modal.visible:
			battle_hud.close_modal();get_viewport().set_input_as_handled()
		elif selection.is_empty() and inspected_id.is_empty():
			battle_hud.open_commands();get_viewport().set_input_as_handled()
		elif mode=="BATTLE":
			cancel_selection();get_viewport().set_input_as_handled()
