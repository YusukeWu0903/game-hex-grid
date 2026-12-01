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
func run() -> void:
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.combat_cinematics=false;app.reduced_motion=true
 app.level.mapId="map_tutorial";app.begin_deployment(app.level);app.battle.auto_deploy();app.phase_banners_enabled=false;app.start_battle()
 var p=app.battle.get_unit("player_swordsman_01")
 app.select_unit(p.id)
 check(not app.board.reachable.is_empty(),"range visible on selection")
 app.wait_selected();await process_frame
 check(app.confirm_dialog.visible and not p.acted,"unmoved rest asks")
 await click_dialog_button(app.confirm_dialog.get_cancel_button())
 check(not p.acted and app.selection==p.id and not app.board.reachable.is_empty(),"cancel rest preserves selection and movement")
 app.wait_selected();await click_dialog_button(app.confirm_dialog.get_ok_button())
 check(p.acted,"confirm unmoved rest commits")
 var q=app.battle.get_unit("player_swordsman_02")
 var reach=app.battle.reachable(q.id).costs
 for cell_key in reach:
  var cell=preload("res://core/hex_rules.gd").cell(cell_key)
  if cell!=q.cell and not app.battle.move_unit(q.id,cell).is_empty():break
 check(q.moved,"real movement succeeded")
 app.select_unit(q.id);app.wait_selected()
 check(q.acted and not app.confirm_dialog.visible,"moved rest commits without prompt")
 # Advance authoritative rounds without AI damage to isolate history/UI selection.
 for i in range(2):
  app.battle.end_player_turn()
  for u in app.battle.units:
   if u.faction=="ENEMY":u.acted=true
  check(app.battle.next_round(),"round advances")
 app.battle_ui();app.save_battle();app.load_battle(false);await process_frame
 check(app.battle.turn==3 and app.battle.history.size()==3,"save/load preserves three rounds")
 var hud=app.battle_hud
 for target in [2,1]:
  hud.open_commands();await process_frame;await process_frame
  var picker=hud.modal.find_child("RewindRounds",true,false)
  check(picker.item_count==app.battle.history.size(),"all history rows visible")
  var rect=picker.get_item_rect(target-1)
  await click(root,picker.global_position+rect.get_center())
  check(int(picker.get_item_metadata(picker.get_selected_items()[0]))==target,"mouse selects earlier round")
  if target==2 and DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("rewind-round-list.png"))
  for b in hud.modal.find_children("*","Button",true,false):
   if b.text=="回溯到選定回合":await click(root,b.get_global_rect().get_center());break
  check(app.confirm_dialog.visible,"rewind asks confirmation")
  await click_dialog_button(app.confirm_dialog.get_ok_button())
  check(app.battle.turn==target and app.battle.history.size()==target,"rewind restores selected round and truncates future")
 app.selection="";app.inspected_id=""
 var third=app.battle.units[0].duplicate(true)
 third.id="neutral_fixture";third.name="第三方";third.faction="NEUTRAL"
 app.battle.units.append(third)
 var order=[]
 for faction in ["PLAYER","ENEMY","NEUTRAL"]:
  for unit in app.battle.units:
   if unit.faction==faction and unit.hp>0:order.append(unit.id)
 order.append(order[0])
 for id in order:
  app.on_cell_clicked(Vector3i.ZERO,MOUSE_BUTTON_RIGHT)
  check(app.inspected_id==id and app.board.focus_target_cell==app.battle.get_unit(id).cell,"right-click focus "+id)
 app.queue_free();await process_frame
 print("BATTLE_CONTROL_TESTS: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)

