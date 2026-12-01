extends SceneTree
var app
var checks=0
var failures=0
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(message)
func _initialize() -> void:
 root.size=Vector2i(1440,900)
 call_deferred("run")
func click(viewport: Viewport, at: Vector2) -> void:
 var motion=InputEventMouseMotion.new()
 motion.position=at
 viewport.push_input(motion,true)
 var down=InputEventMouseButton.new()
 down.position=at
 down.button_index=MOUSE_BUTTON_LEFT
 down.pressed=true
 viewport.push_input(down,true)
 await process_frame
 var up=InputEventMouseButton.new()
 up.position=at
 up.button_index=MOUSE_BUTTON_LEFT
 viewport.push_input(up,true)
 await process_frame
func click_dialog_button(button: Button) -> void:
 await process_frame
 await process_frame
 var window = button.get_window()
 await click(root,Vector2(window.position)+button.get_global_rect().get_center())
func shot(title):
 for i in range(3):await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(title+".png"))==OK,title)
func idle():
 for i in range(240):
  if not app.busy:return
  await create_timer(0.02).timeout
 check(false,"phase completes within bound")
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.combat_cinematics=false
 app.level.mapId="map_tutorial";app.begin_deployment(app.level);app.battle.auto_deploy();app.start_battle()
 check(app.busy and app.phase_banner.visible and app.phase_banner.active_phase=="PLAYER","opening player phase blocks input")
 var id=app.battle.allowed_ids[0]
 app.select_unit(id);check(app.selection.is_empty(),"cannot select during banner")
 await create_timer(0.25).timeout;await shot("phase-player");await idle()
 check(not app.phase_banner.visible and not app.busy,"player phase unlocks after banner")
 app.select_unit(id)
 check(not app.board.reachable.is_empty() and not app.busy,"selection does not replay phase")
 var p=app.battle.get_unit(id);p.cell=Vector3i.ZERO
 app.battle.map.chests={"0,0,0":"wooden"};app.battle.history.clear();app.battle.capture_round()
 app.select_unit(id);await shot("upper-ring-chest")
 check(app.radial_actions.buttons.size()==4,"exactly four commands")
 check(app.radial_actions.buttons.WAIT.action_id=="CHEST","standing chest replaces rest")
 await click(root,app.radial_actions.buttons.WAIT.get_global_rect().get_center())
 check(app.battle.opened_chests.has("0,0,0") and p.acted,"one click chest ends actor action")
 check(not app.confirm_dialog.visible,"opening chest skips unmoved rest warning")
 var bag=app.battle.inventory.duplicate(true);app.wait_selected();check(app.battle.inventory==bag,"repeat click cannot loot twice")
 app.rewind_battle(1);p=app.battle.get_unit(id);p.cell=Vector3i(1,-1,0);app.select_unit(id)
 check(app.radial_actions.buttons.WAIT.action_id=="WAIT","adjacent chest keeps rest")
 check(not app.battle.open_chest(id,Vector3i.ZERO),"cannot open adjacent chest")
 app.battle.opened_chests["0,0,0"]=true;p.cell=Vector3i.ZERO;app.select_unit(id)
 check(app.radial_actions.buttons.WAIT.action_id=="WAIT","opened chest keeps rest")
 app.reduced_motion=true;app.end_turn()
 check(app.phase_banner.visible and app.phase_banner.active_phase=="ENEMY" and app.busy,"enemy banner precedes AI")
 check(app.battle.units.filter(func(u):return u.faction=="ENEMY").all(func(u):return not u.acted),"AI waits for banner")
 await shot("phase-enemy");await idle()
 check(app.battle.turn==2 and app.battle.phase=="PLAYER" and app.phase_banner.active_phase=="PLAYER","player banner returns without empty neutral phase")
 app.begin_deployment(app.level);app.battle.auto_deploy();app.start_battle();app.show_menu();await create_timer(1.0).timeout
 check(app.mode=="MENU" and not app.busy and not app.phase_banner.visible,"leaving battle cancels pending phase callback")
 var nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
 for i in range(6):await app.phase_banner.play("NEUTRAL",3,true)
 check(app.phase_banner.heading.text=="第三方回合" and not app.phase_banner.visible,"neutral presentation ready without inserting game phase")
 check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)==nodes,"repeated banners do not grow nodes")
 app.queue_free();await process_frame
 print("TURN_PRESENTATION_TESTS: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
