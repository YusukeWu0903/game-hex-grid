extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scenes/main.tscn").instantiate();root.add_child(app)
 await process_frame
 app.begin_deployment(app.level,preload("res://core/map_generator.gd").generate(24,20261127))
 app.battle.auto_deploy();app.phase_banners_enabled=false;app.start_battle()
 await create_timer(1.0).timeout
 var times=[]
 var previous=Time.get_ticks_usec()
 for i in range(180):
  await process_frame
  var now=Time.get_ticks_usec();times.append(float(now-previous)/1000.0);previous=now
 app.battle_hud.toggle_overview();await process_frame;app.battle_hud.close_modal();await process_frame
 var nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
 var memory=Performance.get_monitor(Performance.MEMORY_STATIC)
 for i in range(20):
  app.battle_hud.toggle_overview();await process_frame;app.battle_hud.close_modal();await process_frame
 await process_frame
 times.sort()
 var report={"radius":24,"cells":1801,"idle_frame_p95_ms":times[171],"node_delta_after_20_overviews":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-nodes,"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,"static_mib_delta":(Performance.get_monitor(Performance.MEMORY_STATIC)-memory)/1048576.0}
 var file=FileAccess.open(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("battle-performance.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(report,"  "));file.close();print(JSON.stringify(report))
 app.queue_free();await process_frame;quit()
