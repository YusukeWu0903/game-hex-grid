extends SceneTree
const Panels=preload("res://ui/preparation_panels.gd")
const Party=preload("res://core/party_store.gd")
const MissionUI=preload("res://ui/mission_ui.gd")
var app
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(ok,title):
 checks+=1
 if not ok:failures+=1;push_error(title)
func named(name):return app.find_child(name,true,false)
func caption(parent,title):
 for b in parent.find_children("*","BaseButton",true,false):
  if b.text==title and b.is_visible_in_tree():return b
 return null
func click(node):
 check(node!=null,"click target exists")
 if node==null:return
 var parent=node.get_parent()
 while parent!=null and not parent is ScrollContainer:parent=parent.get_parent()
 if parent is ScrollContainer:parent.ensure_control_visible(node)
 for i in range(3):await process_frame
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 var at=node.get_global_rect().get_center()
 for down in [true,false]:
  var e=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true);await process_frame
func shot(name):
 for i in range(4):await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(name+".png"))==OK,name)
func choose(picker,part):
 if picker is OptionButton:
  for i in range(picker.item_count):
   if part in picker.get_item_text(i):picker.select(i);picker.item_selected.emit(i);return
 else:
  picker.pressed.emit()
  for node in app.campaign_hub.modal.find_children("Candidate_*","Button",true,false):
   if part in node.accessibility_name or (part=="不裝備" and node.name=="Candidate_none"):node.pressed.emit();return
 check(false,"candidate exists "+part)
func header_rects() -> Array:
 var header=named("PreparationHeader")
 var rects=[header.get_child(0).get_global_rect()]
 for tab in header.get_child(1).get_children():rects.append(tab.get_global_rect())
 rects.append(named("ClosePreparation").get_global_rect())
 return rects
func check_header(reference: Array):
 var actual=header_rects()
 for i in range(reference.size()):
  check(actual[i].position.distance_to(reference[i].position)<1.5 and actual[i].size.distance_to(reference[i].size)<1.5,"shared header geometry "+str(i))
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.party.inventory.steel_sword=1;app.party.inventory.vitality_ring=1;app.party.inventory.border_relic=1
 app.party.save_payload(app.party.inventory,app.party.loadouts,app.party.settled_ids)
 app.campaign_hub.open_town();Panels.party(app.campaign_hub)
 await click(caption(app.campaign_hub.modal,"角色"))
 await click(named("Actor_player_archer_01"))
 for i in 4:await process_frame
 var found_rates=false
 for label in app.campaign_hub.modal.find_children("*","Label",true,false):
  if label.text=="95%":found_rates=true
 check(found_rates,"archer rates shown in status")
 await shot("archer-character-status")
 await click(named("Actor_player_swordsman_01"))
 await click(caption(app.campaign_hub.modal,"裝備"))
 var before=FileAccess.get_file_as_string(app.party.path)
 choose(named("Gear_weapon"),"鋼劍");await process_frame
 check(app.party.loadouts.player_swordsman_01.weapon=="iron_sword","candidate does not equip")
 check(FileAccess.get_file_as_string(app.party.path)==before,"candidate does not save")
 check(not named("ApplyEquipment").disabled,"valid comparison enables apply")
 var plain=true
 for control in app.campaign_hub.modal.find_children("*","Button",true,false):
  for state in ["normal","pressed"]:
   var skin=control.get_theme_stylebox(state)
   if skin is StyleBoxTexture and skin.texture!=preload("res://assets/ui/preparation/leather.png"):plain=false
 check(plain,"equipment buttons have no paper textures")
 await shot("equipment-comparison")
 var large_header=header_rects()
 await click(named("ApplyEquipment"))
 check(Party.new(app.party.path).loadouts.player_swordsman_01.weapon=="steel_sword","actual apply persists")
 choose(named("Gear_weapon"),"不裝備");await process_frame
 await shot("equipment-reduction")
 await click(caption(app.campaign_hub.modal,"取消換裝"))
 check(app.party.loadouts.player_swordsman_01.weapon=="steel_sword","cancel preserves loadout")
 await click(named("Actor_player_swordsman_02"))
 check(app.party_selected=="player_swordsman_02","portrait switches actor")
 check(named("Candidate_steel_sword")==null,"allocated weapon not listed among spares")
 await shot("equipment-unavailable")
 Panels.bag(app.campaign_hub);await click(named("Category_weapon"))
 check(named("Bag_potion")==null and named("Bag_steel_sword")!=null,"weapon filter")
 named("BagSearch").text="鋼劍";named("BagSearch").text_changed.emit("鋼劍");await process_frame
 check(named("Bag_iron_sword")==null and named("Bag_steel_sword")!=null,"name search")
 await shot("bag-weapons")
 check_header(large_header)
 named("BagSearch").text="不存在";named("BagSearch").text_changed.emit("不存在");await process_frame
 check(named("Bag_steel_sword")==null,"empty search clears items")
 named("BagSearch").text="";named("BagSearch").text_changed.emit("")
 await click(named("Category_quest"));check(named("Bag_border_relic")!=null,"quest filter follows chapter table")
 await shot("bag-quest")
 Panels.presets(app.campaign_hub);named("PresetName").text="先鋒小隊"
 await click(caption(app.campaign_hub.modal,"艾爾"))
 await click(caption(app.campaign_hub.modal,"琳恩"))
 await click(caption(app.campaign_hub.modal,"↓"))
 await click(caption(app.campaign_hub.modal,"保存編隊"))
 check(app.party.squad_presets.get("先鋒小隊")==["player_archer_01","player_swordsman_01"],"GUI preset preserves ordered roster")
 await shot("squad-presets")
 check_header(large_header)
 var config=app.store.levels[1].duplicate(true)
 config.requiredIds=["player_mage_01"];config.protectedIds=[];config.deployLimit=3
 MissionUI.open(app,config);await process_frame
 await click(caption(app.sortie,"編隊預設"))
 var original=app.squad_ids.duplicate()
 choose(named("SquadPresetPicker"),"先鋒小隊");await process_frame
 check(named("ApplySquadPreset").disabled,"missing required actor blocks apply")
 check(app.squad_ids==original,"invalid preview leaves selected squad")
 await shot("squad-conflict")
 await click(caption(named("SquadPresets"),"米菈"))
 check(not named("ApplySquadPreset").disabled,"adding required actor permits apply")
 await click(named("ApplySquadPreset"))
 check(app.squad_ids==["player_archer_01","player_swordsman_01","player_mage_01"],"valid preset applies exact order")
 check(Party.new(app.party.path).squad_presets["先鋒小隊"].size()==2,"temporary squad correction does not overwrite preset")
 app.show_menu();app.party_selected="player_swordsman_01";root.size=Vector2i(1100,720)
 Panels.party(app.campaign_hub);await shot("equipment-small")
 var small_header=header_rects()
 check(named("ApplyEquipment").get_global_rect().end.x<=app.size.x,"comparison fits small viewport")
 check(named("ApplyEquipment").get_global_rect().end.y<app.campaign_hub.modal_sheet.get_global_rect().end.y-15,"confirm visible without scrolling")
 Panels.bag(app.campaign_hub);await shot("bag-small")
 check_header(small_header)
 Panels.presets(app.campaign_hub,"先鋒小隊",app.party.squad_presets["先鋒小隊"].duplicate(),"先鋒小隊");await shot("presets-small")
 check_header(small_header)
 app.queue_free();await process_frame
 print("Preparation UI: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
