extends SceneTree
const Panels=preload("res://ui/preparation_panels.gd")
func _initialize():call_deferred("run")
func run():
 var app=load("res://scenes/main.tscn").instantiate();root.add_child(app);await process_frame
 var hub=app.campaign_hub;hub.open_town()
 Panels.party(hub);await process_frame;Panels.bag(hub);await process_frame;Panels.presets(hub);await process_frame;await process_frame
 var nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
 var memory=Performance.get_monitor(Performance.MEMORY_STATIC)
 var maximum=0.0
 for i in range(20):
  var start=Time.get_ticks_usec()
  Panels.party(hub);await process_frame;Panels.bag(hub);await process_frame;Panels.presets(hub);await process_frame;await process_frame
  maximum=maxf(maximum,float(Time.get_ticks_usec()-start)/1000.0)
 var times=[];var previous=Time.get_ticks_usec()
 for i in range(180):
  await process_frame
  var now=Time.get_ticks_usec();times.append(float(now-previous)/1000.0);previous=now
 times.sort()
 var report={"idle_p95_ms":times[171],"node_delta_after_20_cycles":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-nodes,"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,"static_delta_mib":(Performance.get_monitor(Performance.MEMORY_STATIC)-memory)/1048576.0,"max_three_screen_cycle_ms_including_four_frames":maximum}
 var file=FileAccess.open(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("preparation-performance.json"),FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close();print(JSON.stringify(report))
 app.queue_free();await process_frame;quit()
