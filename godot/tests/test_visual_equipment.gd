extends SceneTree
const Page=preload("res://ui/equipment_page.gd")
const Panels=preload("res://ui/preparation_panels.gd")
const Catalog=preload("res://core/catalog.gd")
var app
var checks=0
var failures=0
func _initialize():root.size=Vector2i(1440,900);call_deferred("run")
func check(ok,title):
 checks+=1
 if not ok:failures+=1;push_error(title)
func tiles():return app.campaign_hub.modal.find_children("Candidate_*","Button",true,false).filter(func(b):return b.has_meta("item_id"))
func node(id):return app.campaign_hub.modal.find_child(id,true,false)
func capture(name):
 for i in range(4):await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join(name+".png"))==OK,name)
func run():
 app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.campaign_hub.open_town()
 app.party.loadouts.player_swordsman_01.armor="leather_armor";app.party.loadouts.player_swordsman_01.accessory="vitality_ring"
 for id in Catalog.data().equipment:app.party.inventory[id]=preload("res://core/preparation.gd").holders(app.party,id).size()+3
 Page.show(app.campaign_hub)
 await capture("equipment-live-all")
 check(tiles().size()==6,"equipment creates six individual items per page")
 var ids=tiles().map(func(b):return b.get_meta("item_id"))
 check(ids.count("iron_sword")==3,"equipped copies excluded from idle inventory")
 check(ids.count("steel_sword")==3,"swords show together after filtering other jobs")
 node("Actor_player_archer_01").pressed.emit();await process_frame
 node("EquipmentFilter_weapon").pressed.emit();await process_frame
 ids=tiles().map(func(b):return b.get_meta("item_id"))
 check(ids.count("longbow")==3 and ids.count("hunters_bow")==3,"archer sees only spare bows in weapons")
 check(node("NextEquipmentPage")==null,"incompatible weapons do not create extra pages")
 node("Actor_player_swordsman_01").pressed.emit();await process_frame
 var original=app.party.loadouts.duplicate(true)
 var tile=node("Candidate_steel_sword")
 tile.pressed.emit();await process_frame
 check(app.party.loadouts==original,"preview does not mutate equipment")
 check(node("CancelEquipment").visible,"cancel shown only during preview")
 node("CancelEquipment").pressed.emit();await process_frame
 check(app.campaign_hub.modal.visible and app.party.loadouts==original,"cancel remains in preparation")
 check(not node("CancelEquipment").visible,"cancel hidden at rest")
 Page.show(app.campaign_hub,null,"","armor")
 await capture("equipment-live-armor")
 var armor_first=tiles().map(func(b):return b.get_meta("item_id"))
 check(armor_first.count("leather_armor")==3,"three spare armors yield three cards")
 check(node("NextEquipmentPage")==null,"swordsman armor fits one filtered page")
 app.party.inventory.leather_armor+=6
 Page.show(app.campaign_hub,null,"","armor")
 node("NextEquipmentPage").pressed.emit();await process_frame
 check(tiles().size()==3,"last equipment page shows exact remaining copies")
 check(node("NextEquipmentPage").disabled,"last page stops paging")
 app.party.inventory.leather_armor=100000
 Page.show(app.campaign_hub,null,"","armor")
 check(tiles().size()==6,"large quantity stays bounded")
 Panels.bag(app.campaign_hub)
 check(app.campaign_hub.modal.find_children("Bag_*","Button",true,false).size()==12,"bag limits rendered copies")
 var first_names=app.campaign_hub.modal.find_children("Bag_*","Button",true,false).map(func(b):return b.name)
 node("NextBagPage").pressed.emit();await process_frame
 var second_names=app.campaign_hub.modal.find_children("Bag_*","Button",true,false).map(func(b):return b.name)
 check(first_names!=second_names,"bag paging changes individual copies")
 app.party.inventory.leather_armor=3
 for actor in Catalog.roster():
  app.party_selected=actor.id;Page.show(app.campaign_hub)
  check(node("EquipmentPortrait").texture!=null,"portrait "+actor.id)
 app.party_selected="player_swordsman_01";Page.show(app.campaign_hub)
 node("ClosePreparation").pressed.emit();check(not app.campaign_hub.modal.visible,"X closes preparation")
 root.size=Vector2i(1100,720);Page.show(app.campaign_hub)
 await capture("equipment-live-small")
 check(node("ApplyEquipment").get_global_rect().end.y<app.size.y,"small viewport actions fit")
 app.queue_free();await process_frame
 print("VISUAL_EQUIPMENT: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
