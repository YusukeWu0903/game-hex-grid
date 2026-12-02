extends SceneTree
const Slots=preload("res://core/campaign_slots.gd")
const Title=preload("res://scenes/title.tscn")
var checks=0
var failures=0

func check(ok:bool,message:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	call_deferred("run")

func button(screen,caption):
	for b in screen.find_children("*","Button",true,false):
		if b.text.begins_with(caption):return b
	return null

func click(node):
	await process_frame
	await process_frame
	var point=node.get_global_rect().get_center()
	var motion=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)
		await process_frame

func open_title():
	var title=Title.instantiate()
	root.add_child(title)
	current_scene=title
	return title

func shot(title:String):
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(title+".png"))==OK,"screenshot")

func run():
	var base=OS.get_environment("HEX_TACTICS_DATA_DIR")
	if base.is_empty() or OS.get_environment("HEX_TACTICS_TEST_DIR").is_empty() or DirAccess.dir_exists_absolute(base):
		quit(2)
		return
	var title=open_title()
	check(button(title,"繼續遊戲")==null,"fresh install has no continue")
	await shot("title-first")
	await click(button(title,"系統設定"))
	await click(button(title,"減少動態"))
	await click(button(title,"戰鬥演出"))
	await click(button(title,"遊戲聲音"))
	for slider in title.find_children("*","HSlider",true,false):
		slider.value={"總音量":65,"音樂":45,"音效":35}[slider.accessibility_name]
	check(title.audio.volume==65 and title.audio.levels.Music==45 and title.audio.levels.SFX==35 and not title.audio.enabled,"all audio settings applied")
	await shot("title-settings")
	await click(button(title,"儲存並返回"))
	check(button(title,"開始新遊戲")!=null and button(title,"繼續遊戲")==null,"saving settings returns to title without creating a campaign")
	await click(button(title,"開始新遊戲"))
	check(Slots.slots(base).size()==3,"three initial slots")
	button(title,"戰役 02").pressed.emit()
	await process_frame
	var game=current_scene
	check(game.reduced_motion and not game.combat_cinematics and not game.audio.enabled and game.audio.volume==65,"campaign inherits title settings")
	var old=game.party.path
	check(old.contains("slot_2/party.json") and FileAccess.file_exists(old),"new game writes selected slot")
	check(game.party.learn_intel("intel_ruins").is_empty(),"first slot records intel")
	game.Chapter.enter(game,game.Campaign.level("campaign_rally"))
	check(game.mode=="INTRO" and FileAccess.file_exists(game.Chapter.checkpoint_path(game)),"first campaign saves opening story")
	var checksum=FileAccess.get_sha256(old)
	check(game.battle_save_path().get_base_dir()==old.get_base_dir() and game.Chapter.checkpoint_path(game).get_base_dir()==old.get_base_dir(),"all campaign files scoped to active slot")
	game.queue_free()
	await process_frame
	title=open_title()
	check(title.preferences.values.music_volume==45 and title.preferences.values.sfx_volume==35,"settings survive restart")
	await shot("title")
	await click(button(title,"開始新遊戲"))
	check(button(title,"戰役 02").disabled,"occupied slot protected")
	button(title,"戰役 01").pressed.emit()
	await process_frame
	game=current_scene
	check(game.party.intel.is_empty() and FileAccess.get_sha256(old)==checksum,"second campaign starts independently")
	game.queue_free()
	await process_frame
	title=open_title()
	await click(button(title,"繼續遊戲"))
	await shot("slots")
	check(button(title,"戰役 03").disabled,"empty slot cannot be loaded")
	button(title,"戰役 02").pressed.emit()
	await process_frame
	game=current_scene
	check(game.party.path==old and game.party.intel.has("intel_ruins"),"reload restores selected campaign")
	check(game.mode=="INTRO" and game.story_overlay.visible,"continue resumes story in the chosen slot")
	check(Slots.create(base.path_join("campaigns/slot_3")).is_empty() and Slots.slots(base).size()==4,"full roster offers fourth slot")
	check(Slots.create(base).is_empty() and Slots.slots(base)[0].name=="既有戰役","legacy root discovered")
	check(not Slots.create(old.get_base_dir()).is_empty() and FileAccess.get_sha256(old)==checksum,"direct overwrite rejected")
	game.queue_free()
	await process_frame
	title=open_title()
	check(button(title,"離開遊戲")!=null,"desktop exit available")
	print("Title and campaign slots: %d checks, %d failures"%[checks,failures])
	if failures:
		quit(1)
	else:
		create_timer(3).timeout.connect(func():push_error("exit did not quit");quit(1))
		await click(button(title,"離開遊戲"))
