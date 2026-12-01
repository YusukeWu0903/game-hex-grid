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
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.phase_banners_enabled=false;app.level.mapId="map_tutorial";app.begin_deployment(app.level);app.battle.auto_deploy();app.start_battle()
 var id=app.battle.allowed_ids[0];var p=app.battle.get_unit(id);var origin=p.cell
 var destination=origin
 for key in app.battle.reachable(id).costs:
  if key!=preload("res://core/hex_rules.gd").key(origin):destination=preload("res://core/hex_rules.gd").cell(key);break
 check(not app.battle.move_unit(id,destination).is_empty(),"move succeeds")
 app.select_unit(id);await process_frame
 check(app.radial_actions.find_child("UndoMovement",true,false)==null,"no undo button")
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("move-undo.png"))
 app.choose_action("ATTACK");app.cancel_selection()
 check(p.cell==destination and p.moved,"target cancel only returns to commands")
 app.cancel_selection();await process_frame
 check(p.cell==origin and not p.moved and app.selection==id,"cancel restores origin and selection")
 check(not app.board.reachable.is_empty() ,"undo restores movement range")
 app.battle.move_unit(id,destination);app.select_unit(id);app.save_battle();app.load_battle()
 app.select_unit(id);app.on_cell_clicked(destination,MOUSE_BUTTON_RIGHT)
 p=app.battle.get_unit(id)
 check(p.cell==origin and not p.moved,"right click undoes after save/load")
 app.choose_action("ITEM");await process_frame
 check(app.battle_hud.modal.visible and app.battle_hud.modal_kind=="items","I flow opens list directly")
 var right=InputEventMouseButton.new();right.pressed=true;right.button_index=MOUSE_BUTTON_RIGHT;right.position=app.size*0.5;root.push_input(right,true);await process_frame
 check(not app.battle_hud.modal.visible and not app.board.reachable.is_empty(),"right click closes item list and restores range")
 check(app.action_mode=="COMMAND" and not p.acted,"cancel list consumes nothing")
 app.choose_action("ITEM");await process_frame
 var item_id=""
 for b in app.battle_hud.modal.find_children("*","Button",true,false):
  if b.accessibility_name.begins_with("治療藥水"):
   await click(root,b.get_global_rect().get_center());item_id="potion";break
 check(item_id!="" and app.action_mode=="ITEM" and app.selected_item=="potion" and not app.battle_hud.modal.visible,"item selection goes straight to targeting")
 app.cancel_selection();app.battle.move_unit(id,destination)
 var other=app.battle.get_unit(app.battle.allowed_ids[1]);var other_cell=other.cell;other.cell=origin
 check(not app.battle.undo_move(id),"occupied origin rejected")
 other.cell=other_cell;app.battle.wait_unit(id)
 check(not app.battle.undo_move(id),"finished action cannot undo")
 app.queue_free();await process_frame
 print("MOVE_UNDO_UI: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
