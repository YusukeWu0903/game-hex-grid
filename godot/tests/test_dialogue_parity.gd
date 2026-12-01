extends SceneTree
var checks = 0
var failures = 0
var d
var completions = 0
func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1;push_error(title)
func _initialize() -> void:
	root.size = Vector2i(1440,900)
	call_deferred("run")
func line(id: String, speaker: String, portrait: String, side: String) -> Dictionary:
	return {"id":id,"speaker":speaker,"portrait":portrait,"side":side,"text":"前方就是集結區。先確認彼此的位置，再一起推進。"}
func click(button: MouseButton) -> void:
	var event = InputEventMouseButton.new();event.button_index=button;event.pressed=true
	Input.parse_input_event(event);Input.flush_buffered_events()
func capture(file: String) -> void:
	await process_frame;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(file+".png"))==OK,file)
func check_toolbar_alignment():
	var bounds: Rect2 = d.toolbar.get_global_rect()
	var panel_bounds: Rect2 = d.panel.get_global_rect()
	check(absf(bounds.end.x-panel_bounds.end.x)<1.5,"toolbar aligned with right edge of dialogue panel")
	check(bounds.end.y<=panel_bounds.position.y,"toolbar clears dialogue panel")
	for kind in ["history","hide","play","pause","skip"]:
		var glyph: Image = d.tool_icon(kind).get_image()
		check(glyph.get_used_rect()==Rect2i(Vector2i.ZERO,glyph.get_size()),"no uneven empty margin on "+kind)

	for control in d.toolbar.get_children():
		check(absf(control.get_global_rect().get_center().y-bounds.get_center().y)<1.5,"aligned control "+str(control.name))
func run() -> void:
	d = load("res://ui/story_dialogue.gd").new();root.add_child(d)
	d.finished.connect(func(): completions += 1)
	await process_frame
	var queue = [line("p1","","","LEFT"),line("p2","艾爾","player_swordsman_01","LEFT"),line("p3","帝國騎士","knight_enemy","RIGHT"),line("p4","","","LEFT"),line("p5","艾爾","player_swordsman_01","LEFT")]
	d.motion_enabled=false;d.play(queue,{"seen":[],"log":[]});d.set_process(false)
	check(d.cache.size()==2,"section assets preloaded")
	check(d.narration and not d.panel.visible and d.narration_layer.visible,"independent narration")
	check(d.body.visible_characters_behavior==TextServer.VC_GLYPHS_LTR,"narration uses full layout and reveals leftmost glyphs first")
	d._process(0.08);await capture("narration-first")
	d._process(0.08);check(d.body.visible_characters==2,"narration 80ms")
	d._process(0.72);await capture("narration-middle")
	d.reveal();await capture("parity-narration")
	d.advance();d._process(0.056);check(d.body.visible_characters==2,"speech 28ms")
	d.speed=50;d.elapsed=0;d._process(0.056);check(d.body.visible_characters==1,"50 percent")
	d.speed=150;d.elapsed=0;d._process(0.056);check(d.body.visible_characters==3,"150 percent")
	d.speed=100;d.reveal();d.toggle_auto();d._process(1.0)
	check(d.index==1,"auto waits after full reveal")
	d.toggle_history();d._process(5);check(d.index==1,"history pauses auto")
	d.toggle_history();d._process(1.0);check(d.index==1,"history resumes with fresh dwell")
	d.toggle_hidden();d._process(5);check(d.index==1 and not d.panel.visible,"hidden pauses auto")
	click(MOUSE_BUTTON_LEFT);check(not d.ui_hidden and d.index==1,"restore click never advances")
	d._process(1.6);check(d.index==2,"auto advances after 1500ms")
	check(d.actors.size()==2 and d.actors.LEFT.visible and d.actors.RIGHT.visible,"two actors retained")
	check(d.actors.LEFT.modulate.r<d.actors.RIGHT.modulate.r,"listener dimming")
	d.reveal();d.toggle_auto();await capture("parity-two-actors");check_toolbar_alignment()
	root.size=Vector2i(1100,720);await capture("parity-small");check_toolbar_alignment()
	check(d.toolbar.get_global_rect().end.x<=d.size.x,"toolbar fits small window")
	d.request_skip();d._process(5);check(d.index==2,"skip confirmation pauses")
	d.skip_dialog.hide();d.advance();check(d.narration and not d.portrait_stage.visible,"return to narration hides actors")
	d.reveal();d.advance();check(d.actors.RIGHT.visible,"return restores retained listener")
	d.finish();check(completions==1 and d.cache.is_empty() and d.actors.is_empty(),"finish releases resources")
	d.finish();check(completions==1,"finish is idempotent")
	d.motion_enabled=true;d.play(queue,{"seen":[],"log":[]});d.reveal();d.advance()
	check(d.transitioning,"narration to dialogue transition")
	d.advance();check(d.index==1,"transition blocks advance")
	await create_timer(1.4).timeout
	check(not d.transitioning and d.panel.modulate.a==1.0,"transition completes")
	d.reveal();d.advance();d.abort();await create_timer(1.4).timeout
	check(not d.visible and d.cache.is_empty() and not d.transitioning,"cancel mid-transition cannot resurrect scene")
	d.play(queue,{"seen":[],"log":[]});check(d.index==0 and not d.auto_play and d.speed==100,"new section resets tools")
	d.abort();d.motion_enabled=false
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game);game.campaign_hub.open_town()
	await process_frame
	d.play([line("a","艾爾","player_swordsman_01","LEFT"),line("b","琳恩","player_archer_01","RIGHT")],{"seen":[],"log":[]})
	check(d.portrait.texture.resource_path.ends_with("player_swordsman_01.webp"),"uses approved Al dialogue art")
	d.reveal();d.advance();d.reveal()
	check(d.portrait.texture.resource_path.ends_with("player_archer_01.webp"),"uses approved Lynn dialogue art")
	check(not d.portrait.flip_h and d.portrait.position.x>d.actors.LEFT.position.x,"left-facing Lynn stays on right")
	check(not d.scene_backplate.visible,"default dialogue shows the existing scene")
	for actor in d.actors.values():
		check(actor.get_global_rect().end.y >= d.panel.get_global_rect().end.y,"portrait extends behind the text panel")
	check(d.portrait_stage.get_global_rect().end.y >= d.panel.get_global_rect().end.y,"portrait stage does not cut off lower body")
	await capture("dialogue-updated-party")
	game.queue_free()
	d.abort();d.queue_free();await process_frame
	print("DIALOGUE_PARITY: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
