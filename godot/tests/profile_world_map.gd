extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var hub=app.campaign_hub
	hub.open_town()
	hub.open_tavern()
	await process_frame
	hub.close_town()
	await create_timer(1.0).timeout
	var profile_town = OS.get_environment("HEX_PROFILE_TOWN")=="1"
	if profile_town:
		hub.open_town()
		hub.info.hide()
		await create_timer(0.5).timeout
	var idle_mode=hub.viewport.render_target_update_mode
	var times=[]
	var previous=Time.get_ticks_usec()
	for i in range(180):
		await process_frame
		var now=Time.get_ticks_usec()
		times.append(float(now-previous)/1000.0)
		previous=now
	var nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var mem=Performance.get_monitor(Performance.MEMORY_STATIC)
	var moving=[]
	previous=Time.get_ticks_usec()
	for i in range(90):
		hub.pan_by(Vector2(2 if i<45 else -2,0))
		await process_frame
		var now=Time.get_ticks_usec()
		moving.append(float(now-previous)/1000.0)
		previous=now
	for i in range(20):
		hub.open_town()
		hub.open_tavern()
		await process_frame
		hub.close_town()
		if profile_town: hub.open_town()
		await process_frame
	hub.info.hide()
	await process_frame
	await process_frame
	times.sort();moving.sort()
	var report={"scene":"town" if profile_town else "world","idle_frame_p95_ms":times[171],"pan_frame_p95_ms":moving[85],"idle_3d_update_mode":idle_mode,"node_delta_after_20_town_roundtrips":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-nodes,"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,"static_mib_delta":(Performance.get_monitor(Performance.MEMORY_STATIC)-mem)/1048576.0}
	var file=FileAccess.open(OS.get_environment("HEX_TACTICS_TEST_DIR").path_join("world-map-performance.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "));file.close()
	print(JSON.stringify(report))
	app.queue_free();await process_frame;quit()
