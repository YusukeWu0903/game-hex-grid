extends SceneTree
const Panels=preload("res://ui/preparation_panels.gd")
var app
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(ok,message):
 checks+=1
 if not ok:failures+=1;push_error(message)
func audit(title):
 for i in range(4):await process_frame
 var clean=true
 for node in app.find_children("*","Control",true,false):
  if not node.is_visible_in_tree():continue
  if node is BaseButton:
   for state in ["normal","hover","pressed","disabled","focus"]:
    if node.has_theme_stylebox(state) and node.get_theme_stylebox(state) is StyleBoxTexture:clean=false;push_error(title+": textured control "+str(node.name))
  if node is LineEdit or node is ItemList:
   for state in ["normal","panel","focus","selected"]:
    if node.has_theme_stylebox(state) and node.get_theme_stylebox(state) is StyleBoxTexture:clean=false
 check(clean,title+" controls have no paper textures")
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("audit-"+title+".png"))==OK,title+" capture")
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 await audit("world")
 app.campaign_hub.open_town();await audit("town")
 Panels.party(app.campaign_hub);await audit("equipment")
 Panels.bag(app.campaign_hub);await audit("bag")
 Panels.presets(app.campaign_hub);await audit("presets")
 preload("res://ui/hub_panels.gd").settings(app.campaign_hub);await audit("settings")
 app.campaign_hub.close_sheet();app.show_menu(true);await audit("level-list")
 app.open_level_editor(app.level);await audit("level-editor")
 app.open_map_editor(app.store.map_by_id("map_tutorial"));await audit("map-editor")
 app.show_menu();app.level.mapId="map_tutorial";app.begin_deployment(app.level);await audit("deploy")
 app.battle.auto_deploy();app.phase_banners_enabled=false;app.start_battle();app.select_unit(app.battle.allowed_ids[0]);await audit("battle")
 app.battle_hud.toggle_overview();await audit("overview");app.battle_hud.close_modal()
 app.battle_hud.open_commands();await audit("commands");app.battle_hud.close_modal()
 app.battle_hud.open_items();await audit("items");app.battle_hud.close_modal()
 app.confirm("這名角色還沒移動，確定休息並結束行動？",func():pass);await audit("confirmation");app.confirm_dialog.hide()
 app.show_help();await audit("help");app.help_dialog.hide()
 for u in app.battle.units:
  if u.faction=="PLAYER":u.hp=0
 app.battle.settle();app.after_action();await audit("defeat")
 app.queue_free();await process_frame
 print("UI_STYLE_AUDIT: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
