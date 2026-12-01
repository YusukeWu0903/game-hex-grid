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
 for i in range(4):await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(title+".png"))==OK,title)
func page():return app.battle_hud.modal.find_child("VictoryPresentation",true,false)
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.level.mapId="map_tutorial";app.begin_deployment(app.level);app.battle.auto_deploy();app.phase_banners_enabled=false;app.start_battle()
 app.battle.pending_exp["player_swordsman_01"]=450
 app.battle.pending_loot={"potion":2};app.battle.inventory.potion+=2
 for u in app.battle.units:
  if u.faction=="ENEMY":u.hp=0
 app.battle.settle();app.battle.end_player_turn();app.battle.next_round();app.after_action();await process_frame;await process_frame
 check(app.battle.settled,"victory saved")
 check(page()!=null and page().stage==0,"victory intro replaces list")
 await create_timer(0.7).timeout;await shot("victory-01-title")
 var bag=app.party.inventory.duplicate(true);var xp=app.party.progression.duplicate(true)
 var left_click=InputEventMouseButton.new();left_click.button_index=MOUSE_BUTTON_LEFT;left_click.pressed=true;left_click.position=app.size*0.5;root.push_input(left_click,true);await process_frame
 check(page().stage==0,"left click keeps victory title")
 var right=InputEventMouseButton.new();right.button_index=MOUSE_BUTTON_RIGHT;right.pressed=true;right.position=app.size*0.5;root.push_input(right,true);await process_frame
 check(page().stage==1,"right click goes directly to combined results")
 check(page().find_child("NextResultStage",true,false)==null,"no paging button")
 var left=page().find_child("GrowthColumn",true,false);var loot=page().find_child("LootColumn",true,false)
 check(left.get_global_rect().end.x<=loot.global_position.x,"growth left and loot right")
 root.push_input(right,true);await process_frame
 check(page().stage==1 and app.mode=="RESULT","right click on last page does not exit")
 check(page().find_child("StatGain_player_swordsman_01",true,false)!=null,"multi level growth shown alongside loot")
 await shot("victory-combined")
 check(app.party.inventory==bag and app.party.progression==xp,"presentation never grants twice")
 app.battle_hud.close_modal();app.battle_hud.open_result();await process_frame
 check(page().stage==1,"reopen keeps stage")
 check(app.party.inventory==bag and app.party.progression==xp,"reopening preserves rewards")
 app.battle.pending_loot={};app.battle.campaign_reward={};page().show_stage();await shot("victory-05-empty")
 root.size=Vector2i(1100,720);await shot("victory-06-small")
 check(app.battle_hud.sheet.get_global_rect().encloses(page().find_child("ResultContinue",true,false).get_global_rect()),"small viewport continue visible")
 app.reduced_motion=true;page().stage=0;page().show_stage()
 check(page().find_child("VictoryTitle",true,false).modulate.a==1,"reduced motion skips animation")
 # Controlled presentation stress fixture: eight portraits and capped EXP.
 for id in preload("res://core/catalog.gd").roster_ids():
  app.battle.pending_exp[id]=30
  app.battle.experience_results[id]={"before":preload("res://core/progression.gd").threshold(20),"after":preload("res://core/progression.gd").threshold(20),"gained":0}
 page().stage=1;page().show_stage();await process_frame
 check(page().find_children("Growth_*","Label",true,false).size()==8,"eight actors displayed")
 check(page().find_children("StatGain_*","Label",true,false).is_empty(),"capped actors do not fake stat gains")
 await shot("victory-07-eight-capped-small")
 for bar in page().find_children("*","ProgressBar",true,false):
  check(bar.get_global_rect().end.x<app.battle_hud.sheet.get_global_rect().end.x,"growth bars fit sheet width")
 app.battle.settled=false;app.party.error="測試：無法寫入存檔";app.battle_ui();app.battle_hud.victory_stage=1;app.battle_hud.open_result();await process_frame
 var retry=page().find_child("RetrySettlement",true,false)
 check(retry!=null,"unsaved reward offers retry")
 await click(root,retry.get_global_rect().get_center());await process_frame
 check(not app.battle.settled and app.party.inventory==bag,"failed retry cannot grant again")
 app.queue_free();await process_frame
 print("VICTORY_UI_TESTS: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
