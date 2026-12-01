extends Node

const Catalog = preload("res://core/catalog.gd")
var player: AudioStreamPlayer
var effects: Array[AudioStreamPlayer] = []
var tracks: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var wanted := ""
var current := ""
var active_track := 0
var fade: Tween
var volume := 100.0
var levels := {"Music":100,"SFX":100}
var scene_track := ""
var gain := -18.0
var unlocked := not OS.has_feature("web")
var last_step := -1000
var enabled := true:
	set(value):
		enabled=value
		if not value:
			for voice in effects: voice.stop()
			for track in tracks: track.stop()
			if fade: fade.kill()
			current=""
		else: refresh_music()

func _ready() -> void:
	for i in 4:
		var voice=AudioStreamPlayer.new()
		voice.bus="SFX"
		add_child(voice)
		effects.append(voice)
	player=effects[0]
	for i in 2:
		var track=AudioStreamPlayer.new()
		track.bus="Music"
		add_child(track)
		tracks.append(track)

func _input(event: InputEvent) -> void:
	if not unlocked and event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch):
		unlocked=true
		refresh_music()

func asset(id: String) -> AudioStream:
	if not streams.has(id):
		var config=Catalog.data().audio.get(id,{})
		if config.is_empty():return null
		streams[id]=load(config.path)
	return streams[id]

func scene_changed(scene: String) -> void:
	match scene:
		"MENU","PARTY","ENDING","TOWN_DIALOGUE","MAP_EDITOR","LEVEL_EDITOR":wanted="journey"
		"INTRO","SQUAD","DEPLOYMENT":wanted="muster"
		"BATTLE":wanted="battle"
		"RESULT":wanted=""
	scene_track=wanted
	refresh_music()

func section_music(cue:String) -> void:
	wanted=scene_track if cue.is_empty() else ("" if cue=="silent" else cue)
	refresh_music()

func refresh_music() -> void:
	if tracks.is_empty() or not enabled or not unlocked or current==wanted:return
	if fade:fade.kill()
	var outgoing=tracks[active_track]
	active_track=1-active_track
	var incoming=tracks[active_track]
	incoming.stop()
	current=wanted
	fade=create_tween().set_parallel(true)
	if outgoing.playing:fade.tween_property(outgoing,"volume_db",-60.0,0.55)
	if current!="":
		incoming.stream=asset(current)
		incoming.volume_db=-60
		incoming.play()
		fade.tween_property(incoming,"volume_db",float(Catalog.data().audio[current].gain_db),0.55)
	fade.chain().tween_callback(outgoing.stop)

func play(id: String) -> void:
	if not enabled or not unlocked or effects.is_empty():return
	if id=="move":
		var now=Time.get_ticks_msec()
		if now-last_step<75:return
		last_step=now
	var stream=asset(id)
	if not stream:return
	var voice=effects[0]
	for available in effects:
		if not available.playing:
			voice=available
			break
	voice.stream=stream
	voice.volume_db=gain+Catalog.data().audio[id].gain_db
	voice.play()

func set_volume(percent: float) -> void:
	volume=clampf(percent,0,100)
	gain=-80.0 if volume<=0 else -18.0+linear_to_db(volume/100.0)
	for voice in effects:voice.volume_db=gain
	for bus in levels:set_channel(bus,levels[bus])

func set_channel(bus:String,percent:int) -> void:
	levels[bus]=clampi(percent,0,100)
	var index=AudioServer.get_bus_index(bus)
	var adjustment=linear_to_db(maxf(0.001,levels[bus]/100.0))
	AudioServer.set_bus_volume_db(index,adjustment+(gain+7 if bus=="Music" else 0.0))
	AudioServer.set_bus_mute(index,volume<=0 or levels[bus]==0)

func _exit_tree() -> void:
	if fade:fade.kill()
	for voice in effects:voice.stop()
	for track in tracks:track.stop()
