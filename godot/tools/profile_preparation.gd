extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 app.campaign_hub.open_town();app.party.inventory.leather_armor=100000
 var page=load("res://ui/equipment_page.gd")
 page.show(app.campaign_hub,null,"","armor")
 await create_timer(.5).timeout
 var times=[];var last=Time.get_ticks_usec()
 for i in range(180):
  await process_frame;var now=Time.get_ticks_usec();times.append(float(now-last)/1000.);last=now
 times.sort()
 var result={"median_ms":times[90],"p95_ms":times[171],"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,"video_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,"candidate_nodes":app.campaign_hub.modal.find_children("Candidate_*","Button",true,false).size()}
 var initial=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
 for i in range(20):
  app.party_selected=load("res://core/catalog.gd").roster_ids()[i%8];page.show(app.campaign_hub,null,"","armor");await process_frame;await process_frame
 result.node_delta_after_20_switches=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-initial
 var file=FileAccess.open(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("performance-preparation.json"),FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close();print(JSON.stringify(result))
 app.queue_free();await process_frame;quit()
