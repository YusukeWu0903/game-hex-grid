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
func capture(title):
 for i in range(4):await process_frame
 await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 image.save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(title+".png"))
 return image
func brightness(image,at,radius):
 var total=0.0;var count=0
 for y in range(int(at.y-radius),int(at.y+radius)):
  for x in range(int(at.x-radius),int(at.x+radius)):
   if Vector2(x,y).distance_to(at)>radius:continue
   var c=image.get_pixel(x,y);total+=(c.r+c.g+c.b)/3.0;count+=1
 return total/count
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.phase_banners_enabled=false;app.combat_cinematics=false;app.reduced_motion=true
 app.level.mapId="map_tutorial";app.begin_deployment(app.level);app.battle.auto_deploy();app.start_battle()
 var id=app.battle.allowed_ids[0];var p=app.battle.get_unit(id);p.cell=Vector3i.ZERO;app.battle_ui()
 var before=await capture("unit-ready")
 app.select_unit(id);app.wait_selected();await click_dialog_button(app.confirm_dialog.get_cancel_button())
 check(not p.acted,"cancel rest keeps ready")
 app.wait_selected();await click_dialog_button(app.confirm_dialog.get_ok_button())
 check(p.acted,"confirmed rest ends action")
 var after=await capture("unit-rested")
 var at=app.board.global_position+app.board.position_of(p.cell)
 check(brightness(after,at,app.board.hex_size()*0.34)<brightness(before,at,app.board.hex_size()*0.34)*0.65,"whole token including white glyph visibly darkens")
 var bar_at=at+Vector2(0,app.board.hex_size()*0.37+8)
 check(after.get_pixelv(bar_at).g<before.get_pixelv(bar_at).g*0.6,"HP bar dims too without changing HP")
 var hp=p.hp
 app.save_battle();app.load_battle();p=app.battle.get_unit(id)
 check(p.acted and p.hp==hp,"load preserves exhausted status and HP")
 app.battle.end_player_turn()
 for u in app.battle.units:
  if u.faction=="ENEMY":u.acted=true
 app.battle.next_round();app.battle_ui()
 check(not p.acted,"next round resets exhausted flag")
 var restored=await capture("unit-next-round")
 check(absf(brightness(restored,at,app.board.hex_size()*0.34)-brightness(before,at,app.board.hex_size()*0.34))<0.02,"next round restores normal brightness")
 app.battle.wait_unit(id);app.rewind_battle(2)
 check(not app.battle.get_unit(id).acted,"rewind restores actionable appearance state")
 app.queue_free();await process_frame
 print("UNIT_EXHAUSTED_UI: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
