extends SceneTree
const Catalog=preload("res://core/catalog.gd")
var checks=0
var failures=0

func check(ok:bool,message:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	if OS.get_environment("HEX_TACTICS_DATA_DIR").is_empty():quit(2);return
	call_deferred("run")

func run():
	var app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.level.mapId="map_tutorial"
	app.begin_deployment(app.level)
	app.battle.auto_deploy()
	app.phase_banners_enabled=false
	app.combat_cinematics=false
	app.reduced_motion=true
	app.start_battle()
	var healer=Catalog.player("player_archer_01",Vector3i.ZERO)
	var ally=Catalog.player("player_swordsman_01",Vector3i(1,-1,0))
	var enemy=Catalog.enemy("enemy_swordsman_base",0,Vector3i(3,-3,0))
	app.battle.units=[healer,ally,enemy,Catalog.player("player_swordsman_02",Vector3i(-1,1,0))]
	preload("res://core/progression.gd").apply(ally,1)
	app.battle.inventory.potion=2
	app.battle_ui()
	app.on_cell_clicked(healer.cell,MOUSE_BUTTON_LEFT)
	app.on_radial_action("ITEM")
	app.battle_hud.modal.find_child("BattleItem_potion",true,false).pressed.emit()
	app.on_cell_clicked(ally.cell,MOUSE_BUTTON_LEFT)
	check(app.action_mode=="ITEM" and not healer.acted and app.battle.inventory.potion==2,"full HP rejected without spending action")
	ally.hp-=1
	app.on_cell_clicked(ally.cell,MOUSE_BUTTON_LEFT)
	check(healer.acted and not ally.acted and ally.hp==ally.max_hp and app.battle.inventory.potion==1 and app.battle.phase=="PLAYER","item resolves once; recipient retains turn")
	app.on_cell_clicked(ally.cell,MOUSE_BUTTON_LEFT)
	check(app.selection==ally.id and app.radial_actions.visible,"next ally can be selected by clicking its tile")
	var hud=app.battle_hud
	var status=hud.context_actions.get_children().filter(func(b):return b.text=="角色狀態")[0]
	for method in ["close","right","escape"]:
		status.pressed.emit()
		for i in 3:await process_frame
		check(hud.modal.visible and hud.modal_kind=="status","opens ally status")
		if method=="escape":
			var key=InputEventKey.new()
			key.keycode=KEY_ESCAPE;key.pressed=true;root.push_input(key,true)
		else:
			var close=hud.modal_body.get_child(0).get_children().back()
			var at=close.get_global_rect().get_center() if method=="close" else root.size/2
			var motion=InputEventMouseMotion.new()
			motion.position=at;root.push_input(motion,true)
			for down in [true,false]:
				var mouse=InputEventMouseButton.new()
				mouse.position=at;mouse.button_index=MOUSE_BUTTON_LEFT if method=="close" else MOUSE_BUTTON_RIGHT
				mouse.pressed=down;root.push_input(mouse,true)
				await process_frame
		check(not hud.modal.visible and not app.board.camera_locked and app.selection==ally.id,"status returns via "+method)
		if hud.modal.visible:hud.close_modal()
	var dest=Vector3i(2,-2,0)
	await app.on_cell_clicked(dest,MOUSE_BUTTON_LEFT)
	check(ally.cell==dest and ally.moved,"next ally can move")
	app.on_radial_action("ATTACK")
	await app.on_cell_clicked(enemy.cell,MOUSE_BUTTON_LEFT)
	check(ally.acted and app.battle.inventory.potion==1,"next ally can attack without consuming another potion")
	print("Item handoff: %d checks, %d failures" % [checks,failures])
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)
