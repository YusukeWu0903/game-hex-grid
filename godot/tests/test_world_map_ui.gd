extends SceneTree
const Party = preload("res://core/party_store.gd")
const Campaign = preload("res://core/campaign.gd")
var app
var checks=0
var failures=0
func check(ok: bool,title: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(title)
func _initialize() -> void:
	if OS.get_environment("HEX_TACTICS_TEST_DIR").is_empty() or OS.get_environment("HEX_TACTICS_DATA_DIR").is_empty():
		push_error("World map UI test requires isolated output and save directories.")
		quit(2)
		return
	call_deferred("run")
func capture(name: String) -> void:
	for i in range(3): await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(name+".png"))==OK,"capture "+name)
func click_at(point: Vector2, button: int = MOUSE_BUTTON_LEFT) -> void:
	var motion=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	var down=InputEventMouseButton.new()
	down.position=point;down.button_index=button;down.pressed=true
	root.push_input(down,true)
	await process_frame
	var up=InputEventMouseButton.new()
	up.position=point;up.button_index=button;up.pressed=false
	root.push_input(up,true)
	await process_frame
func run() -> void:
	app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var hub=app.campaign_hub
	check(hub.visible and hub.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"3D orthographic map")
	check(absf(hub.camera.rotation_degrees.x+45)<1,"45 degree view")
	check(hub.markers.size()==5,"town plus four missions")
	await capture("world-map")
	if DisplayServer.get_name()!="headless":
		var before_pixels=hash(hub.viewport.get_texture().get_image().get_data())
		hub.scenery.world.position.x=1.0
		for i in range(3): await process_frame
		await RenderingServer.frame_post_draw
		check(hash(hub.viewport.get_texture().get_image().get_data())==before_pixels,"idle 3D texture stays cached without redraw request")
		hub.redraw_map()
		for i in range(3): await process_frame
		await RenderingServer.frame_post_draw
		check(hash(hub.viewport.get_texture().get_image().get_data())!=before_pixels,"redraw request updates changed 3D scene")
		hub.scenery.world.position.x=0.0
		hub.redraw_map()
	check(not hub.discovered("campaign_treasure"),"unknown ruins initially")
	hub.select_mission("campaign_rally")
	await capture("mission-intel")
	hub.info.hide()
	var before=hub.camera.position
	var point=hub.global_position+Vector2(120,230)
	var down=InputEventMouseButton.new()
	down.position=point;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
	root.push_input(down,true)
	var motion=InputEventMouseMotion.new()
	motion.position=point+Vector2(100,40);motion.relative=Vector2(100,40);motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	var up=InputEventMouseButton.new()
	up.position=motion.position;up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false
	root.push_input(up,true)
	await process_frame
	check(hub.camera.position.distance_to(before)>0.1,"camera pan")
	var zoom=hub.camera.size
	await click_at(point,MOUSE_BUTTON_WHEEL_UP)
	check(hub.camera.size<zoom,"camera zoom")
	await capture("world-pan-zoom")
	hub.reset_view()
	check(hub.focus==Vector3.ZERO and hub.camera.size==23.0,"reset camera")
	await process_frame
	await click_at(hub.markers.town.get_global_rect().get_center())
	check(hub.town_mode and hub.scenery.town.visible and not hub.scenery.world.visible,"enter town")
	await capture("town")
	preload("res://ui/hub_panels.gd").journal(hub)
	await capture("journal-empty")
	hub.close_sheet()
	preload("res://ui/hub_panels.gd").settings(hub)
	await capture("settings")
	hub.close_sheet()
	await click_at(hub.markers.tavern.get_global_rect().get_center())
	await capture("tavern")
	hub.talk("intel_ruins")
	check(app.mode=="TOWN_DIALOGUE" and app.busy and app.story_overlay.visible,"tavern uses dialogue")
	app.story_overlay.reveal()
	await capture("tavern-dialogue")
	app.story_overlay.finish()
	check(app.mode=="MENU" and not app.busy and app.party.intel.has("intel_ruins"),"intel committed after dialogue")
	check(Party.new(app.party.path).intel.has("intel_ruins"),"intel survives reload")
	check(not Campaign.unlocked("campaign_treasure",app.party.campaign),"rumor does not bypass unlock")
	var stamp=FileAccess.get_modified_time(app.party.path)
	check(app.party.learn_intel("intel_ruins").is_empty() and FileAccess.get_modified_time(app.party.path)==stamp,"repeat rumor no write")
	check(hub.back.get_global_rect().get_center().x>hub.size.x*0.8,"town return is in upper right")
	await click_at(hub.back.get_global_rect().get_center())
	check(not hub.town_mode and hub.scenery.world.visible and not hub.info.visible,"pointer click exits tavern and returns to world")
	check(hub.discovered("campaign_treasure") and hub.markers.campaign_treasure.text.contains("中央"),"map reveals reported landmark")
	hub.select_mission("campaign_treasure")
	var disabled=false
	for child in hub.content.get_children():
		if child is Button and child.text=="進入關卡": disabled=child.disabled
	check(disabled,"known locked mission cannot launch")
	await capture("revealed-locked-mission")
	root.size=Vector2i(1100,720)
	hub.info.hide()
	await capture("world-1100")
	preload("res://ui/hub_panels.gd").journal(hub)
	await capture("journal")
	hub.close_sheet()
	hub.select_mission("campaign_rally")
	for child in hub.content.get_children():
		if child is Button and child.text=="進入關卡": child.pressed.emit(); break
	check(app.mode=="INTRO" and not hub.visible,"landmark launches story")
	await process_frame
	check(hub.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden 3D does not render")
	app.story_overlay.finish()
	check(app.mode=="SQUAD","story continues to squad")
	app.show_menu()
	hub.open_town()
	hub.markers.barracks.pressed.emit()
	check(hub.info.visible,"barracks opens anchored action menu")
	await capture("barracks")
	preload("res://ui/hub_panels.gd").party(hub)
	check(hub.modal.visible and hub.visible,"equipment opens game overlay")
	await capture("party-overlay")
	hub.close_sheet()
	app.show_menu()
	await capture("world-return")
	print("World map UI: %d checks, %d failures" % [checks,failures])
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)
