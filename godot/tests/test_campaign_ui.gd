extends SceneTree
const Campaign = preload("res://core/campaign.gd")
const Chapter = preload("res://ui/chapter_flow.gd")
const Party = preload("res://core/party_store.gd")
var app
var checks = 0
var failures = 0
func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(title)
func _initialize() -> void:
	OS.set_environment("HEX_TACTICS_DATA_DIR",OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("campaign-ui-data"))
	call_deferred("run")
func click(title: String) -> void:
	for child in (app.sortie.find_children("*","Button",true,false) if is_instance_valid(app.sortie) else app.sidebar.get_children()):
		if child is Button and child.text==title:
			check(not child.disabled,"enabled "+title)
			child.pressed.emit()
			return
	check(false,"missing "+title)
func capture(name: String) -> void:
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(name+".png"))==OK,"capture "+name)
func run() -> void:
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	check(app.campaign_hub.visible and app.mode=="MENU","starts at camp")
	await capture("campaign-camp-start")
	Chapter.enter(app,Campaign.level("campaign_retreat"))
	check(app.mode=="MENU" and not app.story_overlay.visible,"locked launch rejected")
	app.campaign_selected="campaign_retreat"
	app.show_menu()
	await capture("campaign-locked")
	for id in Campaign.nodes():
		Chapter.enter(app,Campaign.level(id))
		check(app.mode=="INTRO" and not app.campaign_hub.visible,"intro replaces camp")
		app.story_overlay.reveal()
		await capture(id+"-intro")
		app.story_overlay.finish()
		check(app.mode=="SQUAD","intro to squad")
		click("確認出戰並部署")
		check(app.mode=="DEPLOYMENT" and app.party.campaign_attempt.level_id==id,"attempt registered")
		app.battle.auto_deploy()
		app.refresh_deployment()
		app.phase_banners_enabled=false;app.start_battle()
		check(app.mode=="BATTLE","battle started")
		if id=="campaign_treasure":
			app.battle.get_unit(app.battle.allowed_ids[0]).cell=Vector3i.ZERO
			app.selection=app.battle.allowed_ids[0]
			app.wait_selected()
			check(app.story_overlay.visible,"central chest dialogue")
			app.story_overlay.finish()
		if app.battle.mission.winCondition=="REACH":
			var goal=app.battle.mission.goalCell
			app.battle.get_unit(app.battle.mission.goalUnitId).cell=Vector3i(goal[0],goal[1],goal[2])
		else:
			for u in app.battle.units:
				if u.faction=="ENEMY": u.hp=0
		app.battle.settle()
		app.battle.end_player_turn()
		for unit in app.battle.units:
			if unit.faction=="ENEMY": unit.acted=true
		app.battle.next_round()
		app.after_action()
		check(app.mode=="RESULT" and app.battle.settled,"victory settles")
		await capture(id+"-settlement")
		# Simulate a process restart between settlement and ending.
		app.party = Party.new(app.party.path)
		app.show_menu()
		click("接續已結算的結尾劇情")
		check(app.mode=="ENDING","pending ending resumed")
		app.story_overlay.finish()
		check(app.mode=="MENU" and app.campaign_hub.visible and app.party.campaign[id].completed,"ending returns to camp")
		await capture(id+"-camp")
	check(app.party.campaign.size()==4,"four mission UI sequence")
	root.size = Vector2i(1100,720)
	await capture("campaign-camp-1100")
	print("Campaign UI: %d checks, %d failures" % [checks,failures])
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)
