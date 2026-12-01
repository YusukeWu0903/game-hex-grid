extends Control
signal finished
signal music_cue(cue: String)
const Story = preload("res://core/story_dialogue.gd")
const Catalog = preload("res://core/catalog.gd")
var lines: Array = []
var index = 0
var state: Dictionary
var elapsed = 0.0
var body: RichTextLabel
var nameplate: Label
var scene_backplate: TextureRect
var portrait: TextureRect
var empty_portrait: TextureRect
var portrait_stage: Control
var history_panel: PanelContainer
var transcript: RichTextLabel
var advance_button: Button
var skip_dialog: ConfirmationDialog
var cache: Dictionary = {}
var panel: PanelContainer
var column: VBoxContainer
var toolbar: HBoxContainer
var narration_layer: ColorRect
var narration_box: VBoxContainer
var auto_button: Button
var speed_select: OptionButton
var actors: Dictionary = {}
var auto_play = false
var auto_elapsed = 0.0
var speed = 100
var ui_hidden = false
var narration = false
var transitioning = false
var transition: Tween
var motion_enabled = true
const TOOL_PATHS = {
	"history":"M5 4h14v16H5zM8 8h8M8 12h8M8 16h5",
	"hide":"m3 3 18 18M10 5a12 12 0 0 1 11 7 15 15 0 0 1-3 4M6 6a15 15 0 0 0-3 6s3 7 9 7a11 11 0 0 0 5-1",
	"play":"m9 5 11 7-11 7z", "pause":"M8 5v14M16 5v14",
	"skip":"m3 5 9 7-9 7zM14 5l9 7-9 7z"
}

func tool_icon(kind: String) -> Texture2D:
	var image = Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#e4d8bd" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="'+TOOL_PATHS[kind]+'"/></svg>')
	return ImageTexture.create_from_image(image.get_region(image.get_used_rect()))

func tool_button(kind: String, caption: String, callback: Callable) -> Button:
	var b = Button.new()
	b.name = kind.capitalize()
	b.icon = tool_icon(kind)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("h_separation",0)
	b.tooltip_text = caption
	b.accessibility_name = caption
	b.custom_minimum_size = Vector2(42,38)
	var backing = StyleBoxFlat.new()
	backing.bg_color = Color("14171ccc");backing.border_color = Color("82755e66")
	backing.set_border_width_all(1);backing.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal",backing)
	var hover = backing.duplicate();hover.bg_color = Color("39362de6")
	b.add_theme_stylebox_override("hover",hover)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(callback)
	toolbar.add_child(b)
	return b

func _ready() -> void:
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	scene_backplate = preload("res://ui/portrait_backplate.gd").new()
	add_child(scene_backplate)
	scene_backplate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade = ColorRect.new()
	shade.color = Color(0.02,0.03,0.06,0.16)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# Portraits extend behind the translucent text panel to the viewport edge.
	portrait_stage = Control.new()
	portrait_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_stage.clip_contents = true
	portrait_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait_stage)
	portrait = TextureRect.new()
	empty_portrait = portrait
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_stage.add_child(portrait)
	resized.connect(layout_portrait)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.anchor_left = 0.05
	panel.anchor_right = 0.95
	panel.anchor_top = 0.70
	panel.anchor_bottom = 0.96
	var style = StyleBoxFlat.new()
	style.bg_color = Color("10141a88")
	style.border_color = Color("82755e66")
	style.set_border_width_all(1)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	column = VBoxContainer.new()
	panel.add_child(column)
	nameplate = Label.new()
	nameplate.add_theme_font_size_override("font_size",24)
	nameplate.add_theme_color_override("font_color",Color("e4c68a"))
	column.add_child(nameplate)
	body = RichTextLabel.new()
	body.bbcode_enabled = false
	body.add_theme_font_size_override("normal_font_size",22)
	body.add_theme_color_override("default_color",Color("f1eee7"))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)
	var actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(actions)
	advance_button = Button.new()
	advance_button.text = "▼"
	advance_button.tooltip_text = "顯示全文／下一句 · 左鍵 / Space / Enter"
	advance_button.focus_mode = Control.FOCUS_NONE
	actions.add_child(advance_button)
	advance_button.pressed.connect(advance)
	panel.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance();accept_event())
	narration_layer = ColorRect.new()
	narration_layer.color = Color.BLACK
	narration_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	narration_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(narration_layer)
	narration_box = VBoxContainer.new()
	narration_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	narration_box.anchor_left = 0.11; narration_box.anchor_right = 0.89
	narration_box.anchor_top = 0.13; narration_box.anchor_bottom = 0.84
	narration_box.alignment = BoxContainer.ALIGNMENT_CENTER
	narration_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	narration_layer.add_child(narration_box)
	# Align the last button with the right edge of the dialogue panel.
	toolbar = HBoxContainer.new()
	add_child(toolbar)
	toolbar.anchor_left = panel.anchor_right
	toolbar.anchor_right = panel.anchor_right
	toolbar.anchor_top = panel.anchor_top
	toolbar.anchor_bottom = panel.anchor_top
	toolbar.offset_bottom = -8
	toolbar.offset_top = -46
	toolbar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toolbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toolbar.alignment = BoxContainer.ALIGNMENT_END
	toolbar.add_theme_constant_override("separation",8)
	tool_button("history","對話歷史 [H]",toggle_history)
	speed_select = OptionButton.new()
	speed_select.name = "ReadingSpeed"
	speed_select.custom_minimum_size = Vector2(90,38)
	speed_select.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for value in [50,100,150]: speed_select.add_item("%d%%" % value,value)
	speed_select.select(1)
	speed_select.tooltip_text = "文字播放速度"
	speed_select.accessibility_name = "文字播放速度"
	speed_select.focus_mode = Control.FOCUS_NONE
	speed_select.item_selected.connect(func(i): speed = speed_select.get_item_id(i))
	toolbar.add_child(speed_select)
	tool_button("hide","隱藏對話介面 [右鍵 / Esc]",toggle_hidden)
	auto_button = tool_button("play","自動播放",toggle_auto)
	tool_button("skip","略過本段",request_skip)
	history_panel = PanelContainer.new()
	history_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	history_panel.anchor_left = 0.12
	history_panel.anchor_right = 0.88
	history_panel.anchor_top = 0.08
	history_panel.anchor_bottom = 0.90
	var history_style = style.duplicate()
	history_style.bg_color = Color("14171ce6")
	history_panel.add_theme_stylebox_override("panel",history_style)
	add_child(history_panel)
	var history_box = VBoxContainer.new()
	history_panel.add_child(history_box)
	transcript = RichTextLabel.new()
	transcript.add_theme_font_size_override("normal_font_size",22)
	transcript.add_theme_color_override("default_color",Color("f1eee7"))
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_box.add_child(transcript)
	var back = Button.new()
	back.text = "返回對話  H / Esc"
	back.pressed.connect(toggle_history)
	history_box.add_child(back)
	skip_dialog = ConfirmationDialog.new()
	skip_dialog.dialog_text = "略過本段對話？未閱讀的台詞不會加入歷史。"
	skip_dialog.confirmed.connect(finish)
	skip_dialog.canceled.connect(func(): auto_elapsed = 0.0)
	add_child(skip_dialog)
	hide()
	set_process(false)

func play(queue: Array, story_state: Dictionary, background: Texture2D = null) -> void:
	abort()
	scene_backplate.texture = background
	scene_backplate.visible = background != null
	lines = queue
	state = story_state
	index = 0
	if lines.is_empty(): finished.emit();return
	auto_play = false; auto_elapsed = 0.0; speed = 100; ui_hidden = false
	speed_select.select(1);auto_button.icon = tool_icon("play")
	# Prepare this section's static portraits before its first visible line.
	for line in lines:
		var path = str(line.portrait)
		if not path.is_empty() and not cache.has(path):
			var resource_path = "res://assets/portraits/"+path+".png"
			cache[path] = preload("res://ui/equipment_art.gd").character_art(path)
			if cache[path] == null and ResourceLoader.exists(resource_path): cache[path] = load(resource_path)
	history_panel.hide()
	show()
	set_process(true)
	show_line()

func show_line() -> void:
	stop_transition()
	var line = lines[index]
	var section=Catalog.data().dialogue_sections.get(line.get("section",""),{})
	music_cue.emit(str(section.get("music","")))
	var was_narration = narration
	var prior_texture = actors[str(line.side)].texture if actors.has(str(line.side)) else null
	narration = str(line.speaker).is_empty() and str(line.portrait).is_empty()
	elapsed = 0.0; auto_elapsed = 0.0
	if body.get_parent() != (narration_box if narration else column):
		body.reparent(narration_box if narration else column)
		if not narration: column.move_child(body,1)
	body.fit_content = narration
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER if narration else Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size",36 if narration else 22)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narration else HORIZONTAL_ALIGNMENT_LEFT
	body.visible_characters_behavior = TextServer.VC_GLYPHS_LTR if narration else TextServer.VC_CHARS_BEFORE_SHAPING
	body.text = line.text
	body.visible_characters = 0
	nameplate.text = line.speaker
	nameplate.visible = not line.speaker.is_empty()
	advance_button.text = "▼"
	var path = str(line.portrait)
	portrait_stage.visible = not narration
	narration_layer.visible = narration
	panel.visible = not narration
	toolbar.show()
	if not path.is_empty():
		var side = str(line.side)
		if not actors.has(side):
			var actor = TextureRect.new()
			actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait_stage.add_child(actor);actors[side] = actor
		portrait = actors[side]
		portrait.texture = cache[path]
		# Adopted portraits can face either direction in their source artwork.
		var art: Dictionary = preload("res://core/catalog.gd").data().character_art.get(path,{})
		var faces_left = art.get("facing","RIGHT") == "LEFT"
		portrait.flip_h = (side == "RIGHT") != faces_left
		portrait.set_meta("right_side",side == "RIGHT")
		portrait.show()
	for actor in actors.values():
		actor.modulate = Color.WHITE if actor == portrait else Color(0.62,0.62,0.62,1)
		actor.visible = not narration
	if narration: portrait.hide()
	layout_portrait()
	var actor_changed = not path.is_empty() and prior_texture != portrait.texture
	if motion_enabled and index > 0 and (was_narration != narration or actor_changed):
		transitioning = true
		transition = create_tween()
		var target: CanvasItem = narration_layer if narration else (portrait_stage if was_narration else portrait)
		target.modulate.a = 0.0
		transition.tween_property(target,"modulate:a",1.0,0.8)
		if not narration and was_narration:
			panel.modulate.a = 0.0
			transition.tween_property(panel,"modulate:a",1.0,0.45)
		transition.tween_callback(func(): transitioning = false)

func layout_portrait() -> void:
	for actor in actors.values():
		if actor.texture == null: continue
		var dimensions = actor.texture.get_size()
		var height_ratio = 0.96 if actor.texture.resource_path.ends_with(".webp") else 1.06
		var scale_factor = minf(size.y * height_ratio / dimensions.y, size.x * 0.60 / dimensions.x)
		actor.size = dimensions * scale_factor
		var center_x = size.x * (0.70 if actor.get_meta("right_side",false) else 0.30)
		actor.position = Vector2(center_x - actor.size.x / 2.0, size.y * 0.04)

func stop_transition() -> void:
	if transition != null: transition.kill();transition = null
	transitioning = false
	if is_instance_valid(panel): panel.modulate.a = 1.0
	if is_instance_valid(portrait_stage): portrait_stage.modulate.a = 1.0
	if is_instance_valid(narration_layer): narration_layer.modulate.a = 1.0

func toggle_auto() -> void:
	auto_play = not auto_play;auto_elapsed = 0.0
	auto_button.icon = tool_icon("pause" if auto_play else "play")
	auto_button.tooltip_text = "停止自動播放" if auto_play else "自動播放"

func toggle_hidden() -> void:
	ui_hidden = not ui_hidden;auto_elapsed = 0.0
	panel.visible = not ui_hidden and not narration
	body.visible = not ui_hidden
	toolbar.visible = not ui_hidden

func request_skip() -> void:
	auto_elapsed = 0.0
	skip_dialog.popup_centered()

func reveal() -> void:
	if lines.is_empty() or transitioning: return
	body.visible_characters = -1
	Story.record(state,lines[index].id)
	auto_elapsed = 0.0

func advance() -> void:
	if not visible or history_panel.visible or skip_dialog.visible or ui_hidden or transitioning: return
	if body.visible_characters != -1:
		reveal()
		return
	index += 1
	if index >= lines.size(): finish()
	else: show_line()

func finish() -> void:
	if not visible: return
	abort()
	finished.emit()

func abort() -> void:
	stop_transition()
	auto_play = false;auto_elapsed = 0.0;ui_hidden = false
	hide()
	set_process(false)
	if is_instance_valid(skip_dialog): skip_dialog.hide()
	lines = []
	cache.clear()
	if is_instance_valid(portrait): portrait.texture = null
	for actor in actors.values(): actor.texture = null;actor.queue_free()
	actors.clear()
	portrait = empty_portrait
	if is_instance_valid(body): body.show()

func toggle_history() -> void:
	auto_elapsed = 0.0
	if history_panel.visible:
		history_panel.hide()
		return
	var lookup = {}
	for script in Catalog.data().get("dialogues",{}).values():
		for line in script: lookup[line.id] = line
	var text = ""
	for id in state.log:
		if lookup.has(id): text += (lookup[id].speaker+"\n" if lookup[id].speaker!="" else "")+lookup[id].text+"\n\n"
	transcript.text = text if not text.is_empty() else "尚無已讀台詞。"
	history_panel.show()

func _process(delta: float) -> void:
	var paused = history_panel.visible or skip_dialog.visible or ui_hidden
	if transition != null and transitioning:
		if paused: transition.pause()
		elif not transition.is_running(): transition.play()
	if paused or transitioning: return
	if body.visible_characters == -1:
		if auto_play:
			auto_elapsed += delta
			if auto_elapsed >= 1.5: advance()
		return
	elapsed += delta * float(speed)/100.0
	body.visible_characters = int(elapsed / (0.080 if narration else 0.028))
	if body.visible_characters >= body.get_total_character_count(): reveal()

func _input(event: InputEvent) -> void:
	if not visible: return
	if skip_dialog.visible: return
	if event is InputEventMouseButton and event.pressed:
		if ui_hidden:
			toggle_hidden();get_viewport().set_input_as_handled();return
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if history_panel.visible: toggle_history()
			else: toggle_hidden()
			get_viewport().set_input_as_handled();return
		if narration and event.button_index == MOUSE_BUTTON_LEFT and not history_panel.visible and not toolbar.get_global_rect().has_point(get_global_mouse_position()):
			advance();get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo and not skip_dialog.visible:
		if ui_hidden: toggle_hidden()
		elif event.keycode == KEY_H or (event.keycode == KEY_ESCAPE and history_panel.visible): toggle_history()
		elif event.keycode == KEY_ESCAPE: toggle_hidden()
		elif event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: advance()
	if event is InputEventKey and not skip_dialog.visible: get_viewport().set_input_as_handled()
