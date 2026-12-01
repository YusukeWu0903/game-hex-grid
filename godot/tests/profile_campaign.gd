extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await create_timer(1.0).timeout
	var samples = []
	var previous = Time.get_ticks_usec()
	for i in range(180):
		await process_frame
		var now = Time.get_ticks_usec()
		samples.append(float(now-previous)/1000.0)
		previous = now
	var original_selection = app.campaign_selected
	var before_nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var before_mem = Performance.get_monitor(Performance.MEMORY_STATIC)
	var rebuild = []
	for i in range(60):
		var start = Time.get_ticks_usec()
		app.campaign_selected = ["campaign_rally","campaign_treasure","campaign_retreat"][i%3]
		app.campaign_hub.open(app)
		rebuild.append(float(Time.get_ticks_usec()-start)/1000.0)
		await process_frame
	app.campaign_selected = original_selection
	app.campaign_hub.open(app)
	await process_frame
	await process_frame
	samples.sort()
	rebuild.sort()
	var report = {"frame_median_ms":samples[90],"frame_p95_ms":samples[171],"menu_rebuild_p95_ms":rebuild[57],"node_delta_after_60_changes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-before_nodes,"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,"static_mib_delta":(Performance.get_monitor(Performance.MEMORY_STATIC)-before_mem)/1048576.0}
	var file = FileAccess.open(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("campaign-performance.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "));file.close()
	print(JSON.stringify(report))
	app.queue_free()
	await process_frame
	quit()
