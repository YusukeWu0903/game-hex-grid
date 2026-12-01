extends SceneTree
var app
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(ok, title):
 checks+=1
 if not ok:failures+=1;push_error(title)
func key(code):
 for down in [true,false]:
  var e=InputEventKey.new();e.keycode=code;e.pressed=down;root.push_input(e,true)
  await process_frame
func shot(name):
 for i in range(4):await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(name+".png"))==OK,name)
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app)
 await process_frame
 app.campaign_hub.open_town();await shot("openwork-town")
 app.level.mapId="map_tutorial";app.begin_deployment(app.level)
 var hud=app.battle_hud
 check(hud.visible and not app.sidebar.is_visible_in_tree(),"deployment replaces sidebar")
 hud.open_deploy();await process_frame
 check(hud.modal.visible and hud.modal_kind=="deploy","deployment list opens")
 check(hud.modal.find_children("*","Button",true,false).size()>1,"deployment candidates present")
 hud.close_modal();app.battle.auto_deploy();app.phase_banners_enabled=false;app.start_battle();await process_frame
 app.selection=app.battle.allowed_ids[0];app.action_mode="COMMAND";app.battle_ui()
 await shot("openwork-battle")
 check(app.board.size.x>=app.size.x-2,"battle uses entire viewport width")
 await key(KEY_TAB)
 check(hud.modal.visible and hud.modal_kind=="overview","Tab opens overview")
 check(app.board.camera_locked,"overview locks camera")
 await shot("openwork-overview")
 var selection=app.selection
 app.on_cell_clicked(Vector3i(1,-1,0),MOUSE_BUTTON_LEFT)
 check(app.selection==selection,"overview blocks board selection")
 await key(KEY_TAB)
 check(not hud.modal.visible and not app.board.camera_locked,"Tab restores battle")
 hud.open_commands();await process_frame
 check(hud.modal.find_children("*","ItemList",true,false).size()==1,"rewind picker available")
 await key(KEY_ESCAPE);check(not hud.modal.visible,"Escape closes commands")
 hud.open_items();await process_frame
 check(hud.modal_kind=="items","inventory opens")
 hud.close_modal()
 for u in app.battle.units:
  if u.faction=="PLAYER":u.hp=0
 app.battle.settle();app.after_action();await process_frame;await process_frame
 check(hud.modal.visible and hud.modal_kind=="result","defeat opens report")
 check(hud.modal.find_children("*","ItemList",true,false).size()==1,"report retains rewind picker")
 await shot("openwork-result")
 hud.close_modal();app.rewind_battle(1);await process_frame
 check(app.mode=="BATTLE" and not hud.modal.visible,"rewind returns to battle")
 root.size=Vector2i(1100,720);await shot("openwork-battle-1100")
 await key(KEY_TAB);await shot("openwork-overview-1100")
 check(Rect2(Vector2.ZERO,app.size).encloses(hud.sheet.get_global_rect()),"overview fits smaller screen")
 hud.close_modal();await process_frame;await process_frame
 var nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
 for i in range(20):
  hud.toggle_overview();await process_frame;hud.close_modal();await process_frame
 check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)<=nodes+100,"overview nodes remain bounded")
 print("Openwork UI: %d checks, %d failures" % [checks,failures])
 app.queue_free();await process_frame;quit(1 if failures else 0)
