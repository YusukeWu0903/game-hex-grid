extends SceneTree
const Panels=preload("res://ui/hub_panels.gd")
const Party=preload("res://core/party_store.gd")
var app
var checks=0
var failures=0
func check(ok: bool,title: String):
 checks+=1
 if not ok: failures+=1;push_error(title)
func _initialize(): call_deferred("run")
func click(node):
 var point=node.get_global_rect().get_center()
 var move=InputEventMouseMotion.new();move.position=point;root.push_input(move,true)
 for pressed in [true,false]:
  var event=InputEventMouseButton.new();event.position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,true)
  await process_frame
func key(code):
 for pressed in [true,false]:
  var event=InputEventKey.new();event.keycode=code;event.pressed=pressed;root.push_input(event,true)
  await process_frame
func shot(name):
 for i in range(5):await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(name+".png"))==OK,"capture "+name)
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app)
 await process_frame
 var hub=app.campaign_hub
 check(not app.shell_root.visible,"legacy sidebar shell hidden in campaign")
 check(hub.get_global_rect().size==app.size,"map fills full game canvas")
 hub.open_town();await shot("town-game-ui")
 var dock=hub.command_bar.get_parent()
 check(Rect2(Vector2.ZERO,app.size).encloses(dock.get_global_rect()),"command dock inside screen")
 await click(hub.command_bar.get_child(0).get_child(0))
 check(hub.modal.visible,"party command opens overlay")
 for i in range(18):
  await key(KEY_TAB)
  var focus=root.gui_get_focus_owner()
  check(focus!=null and hub.modal.is_ancestor_of(focus),"modal contains keyboard focus")
 check(hub.modal.find_child("Gear_weapon",true,false)!=null,"equipment slot rows")
 await click(hub.modal.find_child("Candidate_none",true,false))
 await process_frame
 await click(hub.modal.find_child("ApplyEquipment",true,false))
 check(app.party.loadouts.get(app.party_selected,{}).get("weapon","")=="","unequip through game UI")
 var saved=Party.new(app.party.path)
 check(saved.loadouts.get(app.party_selected,{}).get("weapon","")=="","equipment change persisted")
 await shot("party-game-ui")
 await key(KEY_ESCAPE);check(not hub.modal.visible and hub.visible,"Escape returns to map")
 await click(hub.command_bar.get_child(1).get_child(0))
 check(hub.modal.visible,"bag opens")
 var zoom=hub.camera.size
 var e=InputEventMouseButton.new();e.position=app.size*0.5;e.button_index=MOUSE_BUTTON_WHEEL_UP;e.pressed=true;root.push_input(e,true)
 await process_frame
 check(hub.camera.size==zoom,"modal wheel cannot zoom background")
 await shot("bag-game-ui")
 await key(KEY_ESCAPE)
 app.party.learn_intel("intel_ruins")
 await click(hub.command_bar.get_child(2).get_child(0))
 check(hub.modal.visible,"journal opens")
 var found=false
 for label in hub.modal.find_children("*","Label",true,false):
  if "石造遺跡" in label.text:found=true
 check(found,"journal displays acquired dialogue text")
 await shot("journal-game-ui")
 await key(KEY_ESCAPE);await key(KEY_ESCAPE)
 check(hub.modal.visible,"Escape opens system menu")
 var toggles=hub.modal.find_children("*","CheckButton",true,false)
 check(toggles.size()==3,"settings provide sound motion cinematic")
 var sound=app.preferences.values.sound
 toggles[0].button_pressed=not sound
 check(app.audio.enabled==not sound and app.settings_controls.sound.button_pressed==not sound,"settings sync existing audio")
 toggles[1].button_pressed=true
 check(app.reduced_motion and preload("res://ui/game_chrome.gd").Juice.is_reduced(),"reduced motion applies to open source effects")
 await shot("settings-game-ui")
 await key(KEY_ESCAPE)
 hub.open_barracks();await shot("barracks-game-ui")
 await key(KEY_ESCAPE);check(not hub.info.visible,"Escape dismisses building popup")
 hub.open_tavern();await shot("tavern-game-ui")
 hub.info.hide();root.size=Vector2i(1100,720);await shot("town-game-ui-1100")
 hub.close_town();check(not app.shell_root.visible,"return to world keeps full-screen UI")
 app.show_menu(true);check(app.shell_root.visible and not hub.visible,"free practice retains editor controls")
 app.show_menu();check(not app.shell_root.visible and hub.visible,"return from practice restores game map")
 print("Game hub UI: %d checks, %d failures" % [checks,failures])
 app.queue_free();await process_frame;quit(1 if failures else 0)
