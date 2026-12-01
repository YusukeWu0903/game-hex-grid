extends SceneTree
func _initialize(): call_deferred("run")
func run():
	root.size=Vector2i(1440,900)
	var app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var hub=app.campaign_hub
	var output=OS.get_environment("HEX_TACTICS_TEST_DIR")
	await create_timer(0.5).timeout
	for shot in ["overview","close"]:
		hub.focus=Vector3.ZERO if shot=="overview" else Vector3(-0.5,0,3.4)
		hub.camera.size=23 if shot=="overview" else 16
		hub.redraw_map()
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join(shot+".png"))
		hub.viewport.get_texture().get_image().save_png(output.path_join(shot+"-terrain.png"))
	var elapsed=[]
	for i in 145:
		var start=Time.get_ticks_usec()
		hub.pan_by(Vector2(3*sin(i*0.1),cos(i*0.1)))
		hub.zoom_by(0.07 if i%60<30 else -0.07)
		await process_frame
		await RenderingServer.frame_post_draw
		if i>=25:elapsed.append((Time.get_ticks_usec()-start)/1000.0)
	elapsed.sort()
	print("Moving camera frame median %.2f ms, P95 %.2f ms" % [elapsed[60],elapsed[113]])
	app.queue_free()
	await process_frame
	quit()
