extends RefCounted
const Catalog=preload("res://core/catalog.gd")
const Progression=preload("res://core/progression.gd")
const Chrome=preload("res://ui/game_chrome.gd")
static func button(hub, parent, caption: String, callback: Callable, disabled: bool = false) -> Button:
 var b=Button.new();b.text=caption;b.custom_minimum_size.y=44;b.disabled=disabled;b.pressed.connect(callback);parent.add_child(b);Chrome.bind(b,hub.app);return b
static func party(hub) -> void:
 preload("res://ui/preparation_panels.gd").party(hub)
static func bag(hub) -> void:
 preload("res://ui/preparation_panels.gd").bag(hub)
static func journal(hub) -> void:
 var body=hub.show_sheet("情報手札")
 var columns=HBoxContainer.new()
 columns.add_theme_constant_override("separation",30)
 body.add_child(columns)
 var index=VBoxContainer.new()
 index.custom_minimum_size.x=225
 columns.add_child(index)
 var picture=TextureRect.new()
 picture.texture=Chrome.Art.texture("intel")
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.custom_minimum_size.y=115
 index.add_child(picture)
 hub.text(index,"已取得的情報",22)
 columns.add_child(VSeparator.new())
 var page=VBoxContainer.new()
 page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 page.add_theme_constant_override("separation",12)
 columns.add_child(page)
 var group=ButtonGroup.new()
 for id in hub.app.party.intel:
  var report=Catalog.data().town_intel.get(id,{})
  if report.is_empty():continue
  var entry=button(hub,index,report.name,func():read_report(hub,page,report))
  entry.toggle_mode=true
  entry.button_group=group
  entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
  if page.get_child_count()==0:
   entry.button_pressed=true
   read_report(hub,page,report)
 if page.get_child_count()==0:
  hub.text(page,"尚未取得情報",26)
  hub.text(page,"前往城鎮酒館，向旅人打探消息。",20)
 index.add_child(HSeparator.new())
 var tavern=button(hub,index,"前往酒館",func():hub.close_sheet();hub.open_town();hub.open_tavern())
 hub.MapChrome.button(tavern)

static func read_report(hub,page,report):
 for child in page.get_children():
  page.remove_child(child)
  child.queue_free()
 hub.text(page,report.name,28)
 page.add_child(HSeparator.new())
 for line in Catalog.data().dialogues[report.section]:
  if line.get("speaker","")!="":hub.text(page,line.speaker,20)
  hub.text(page,line.text,19)

static func settings(hub) -> void:
 var app=hub.app
 var body=hub.show_sheet("系統選單")
 var columns=HBoxContainer.new()
 columns.add_theme_constant_override("separation",32)
 body.add_child(columns)
 var audio=VBoxContainer.new()
 audio.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 audio.add_theme_constant_override("separation",12)
 columns.add_child(audio)
 hub.text(audio,"聲音",24)
 audio.add_child(HSeparator.new())
 columns.add_child(VSeparator.new())
 var play=VBoxContainer.new()
 play.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 play.add_theme_constant_override("separation",12)
 columns.add_child(play)
 hub.text(play,"戰鬥與演出",24)
 play.add_child(HSeparator.new())
 for spec in [["sound","遊戲聲音"],["reduced_motion","減少動態"],["cinematics","戰鬥演出"]]:
  var toggle=CheckButton.new()
  toggle.text=spec[1]
  toggle.button_pressed=app.preferences.values[spec[0]]
  (audio if spec[0]=="sound" else play).add_child(toggle)
  toggle.toggled.connect(func(value):
   app.settings_controls[spec[0]].button_pressed=value
   Chrome.Juice.reduced_motion=app.reduced_motion
   if app.reduced_motion: Chrome.Juice.snap_tree(hub))
 for spec in [["","volume","總音量"],["Music","music_volume","音樂"],["SFX","sfx_volume","音效"]]:
  var row=HBoxContainer.new()
  audio.add_child(row)
  var title=hub.text(row,spec[2],19)
  title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var value_label=Label.new()
  row.add_child(value_label)
  var slider=HSlider.new()
  slider.min_value=0
  slider.max_value=100
  slider.step=5
  slider.value=app.preferences.values[spec[1]]
  slider.custom_minimum_size.y=28
  slider.accessibility_name=spec[2]
  value_label.text="%d%%" % int(slider.value)
  audio.add_child(slider)
  slider.value_changed.connect(func(value):
   value_label.text="%d%%" % int(value)
   if spec[1]=="volume":
    app.settings_controls.volume.value=value
   else:
    app.audio.set_channel(spec[0],int(value))
    app.preferences.values[spec[1]]=int(value)
    app.settings_timer.start())
 play.add_child(HSeparator.new())
 for spec in [["操作說明",func():app.show_help()],["自由演練 / 關卡編輯",func():hub.close_sheet();app.show_menu(true)]]:
  hub.MapChrome.button(button(hub,play,spec[0],spec[1]))
 if not app.party.campaign_attempt.is_empty() and app.party.pending_ending.is_empty():
  button(hub,play,"放棄本次未結算任務",func():app.confirm("放棄尚未結算的任務？本場道具消耗、經驗與戰利品將一併取消。",app.abandon_campaign))
 hub.MapChrome.button(button(hub,play,"返回標題畫面",func():
  app.persist_preferences()
  app.get_tree().change_scene_to_file("res://scenes/title.tscn")))
 if not app.party.error.is_empty():hub.text(body,app.party.error,17)
 body.add_child(HSeparator.new())
 var resume=button(hub,body,"繼續遊戲",hub.close_sheet)
 resume.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 resume.custom_minimum_size.x=180
 hub.MapChrome.button(resume)
