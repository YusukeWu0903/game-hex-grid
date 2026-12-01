extends SceneTree
const Catalog=preload("res://core/catalog.gd")
var failures=0
var checks=0
func expect(value:bool,what:String):
	checks+=1
	if not value:
		failures+=1
		push_error(what)
func _initialize():call_deferred("run")
func run():
	var app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var audio=app.audio
	for id in Catalog.data().audio:
		var stream=audio.asset(id)
		expect(stream!=null,"packaged sound "+id)
		if stream is AudioStreamOggVorbis:
			expect(stream.loop and stream.get_length()>=45,"loop and duration "+id)
		else:expect(stream is AudioStreamWAV and stream.get_length()>0,"valid short effect "+id)
	audio.scene_changed("MENU")
	var active=audio.active_track
	audio.scene_changed("TOWN_DIALOGUE")
	expect(active==audio.active_track and audio.current=="journey","town keeps current track")
	audio.scene_changed("SQUAD")
	expect(audio.current=="muster","deployment track")
	audio.scene_changed("BATTLE")
	expect(audio.current=="battle","battle track")
	audio.section_music("silent")
	expect(audio.current=="","silent dialogue cue")
	audio.section_music("")
	expect(audio.current=="battle","resume phase")
	audio.set_channel("Music",0)
	expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"music mute")
	expect(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")),"effects remain audible")
	audio.enabled=false
	expect(not audio.tracks.any(func(track):return track.playing),"mute stops tracks")
	audio.enabled=true
	expect(audio.current=="battle","reenable music")
	app.campaign_hub.open_town()
	preload("res://ui/equipment_page.gd").show(app.campaign_hub)
	for i in 5:await process_frame
	var before=app.find_child("EquipmentPortrait",true,false).get_global_rect()
	preload("res://ui/character_status.gd").open_preparation(app.campaign_hub)
	for i in 5:await process_frame
	var after=app.find_child("EquipmentPortrait",true,false).get_global_rect()
	expect(before.is_equal_approx(after),"equipment and status share exact portrait geometry")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("al-status.png"))
	app.queue_free()
	await process_frame
	print("Audio and status release: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
