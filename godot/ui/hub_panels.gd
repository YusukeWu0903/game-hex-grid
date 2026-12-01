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
 if hub.app.party.intel.is_empty(): hub.text(body,"尚未取得情報。前往城鎮酒館，向旅人打探消息。",20)
 for id in hub.app.party.intel:
  var report=Catalog.data().town_intel[id]
  var panel=PanelContainer.new();body.add_child(panel)
  var words=VBoxContainer.new();panel.add_child(words)
  hub.text(words,report.name,22)
  for line in Catalog.data().dialogues[report.section]:
   hub.text(words,str(line.get("text","")),18)
 button(hub,body,"前往酒館",func(): hub.close_sheet();hub.open_town();hub.open_tavern())
static func settings(hub) -> void:
 var app=hub.app
 var body=hub.show_sheet("系統選單",true)
 var rows=VBoxContainer.new();rows.custom_minimum_size.x=400;body.add_child(rows)
 for spec in [["sound","遊戲聲音"],["reduced_motion","減少動態"],["cinematics","戰鬥演出"]]:
  var toggle=CheckButton.new();toggle.text=spec[1];toggle.button_pressed=app.preferences.values[spec[0]];rows.add_child(toggle)
  toggle.toggled.connect(func(value):
   app.settings_controls[spec[0]].button_pressed=value
   Chrome.Juice.reduced_motion=app.reduced_motion
   if app.reduced_motion: Chrome.Juice.snap_tree(hub))
 hub.text(rows,"總音量",18)
 var volume=HSlider.new();volume.min_value=0;volume.max_value=100;volume.step=5;volume.value=app.preferences.values.volume;volume.custom_minimum_size=Vector2(360,36);rows.add_child(volume)
 volume.value_changed.connect(func(value): app.settings_controls.volume.value=value)
 for spec in [["Music","music_volume","音樂"],["SFX","sfx_volume","音效"]]:
  var channel=HSlider.new()
  channel.min_value=0;channel.max_value=100;channel.step=5
  channel.value=app.preferences.values[spec[1]]
  var caption=hub.text(rows,"%s　%d%%" % [spec[2],int(channel.value)],18)
  rows.add_child(channel)
  channel.value_changed.connect(func(value):
   app.audio.set_channel(spec[0],int(value))
   app.preferences.values[spec[1]]=int(value)
   caption.text="%s　%d%%" % [spec[2],int(value)]
   app.settings_timer.start())
 button(hub,rows,"繼續遊戲",hub.close_sheet)
 button(hub,rows,"操作說明",func(): app.show_help())
 button(hub,rows,"自由演練 / 關卡編輯",func(): hub.close_sheet();app.show_menu(true))
 if not app.party.campaign_attempt.is_empty() and app.party.pending_ending.is_empty():
  button(hub,rows,"放棄本次未結算任務",func(): app.confirm("放棄尚未結算的任務？本場道具消耗、經驗與戰利品將一併取消。",app.abandon_campaign))
 if not app.party.error.is_empty(): hub.text(body,app.party.error,17)

