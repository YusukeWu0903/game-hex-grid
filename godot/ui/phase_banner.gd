extends Control
signal finished
var tween: Tween
var heading: Label
var caption: Label
var band: PanelContainer
var active_phase=""
func _ready():
 z_index=18;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_STOP
 band=PanelContainer.new();band.set_anchors_and_offsets_preset(Control.PRESET_CENTER);band.offset_left=-460;band.offset_right=460;band.offset_top=-80;band.offset_bottom=80;add_child(band)
 var style=preload("res://ui/game_chrome.gd").hud_surface();style.content_margin_top=20;style.content_margin_bottom=20;band.add_theme_stylebox_override("panel",style)
 var column=VBoxContainer.new();band.add_child(column)
 heading=Label.new();heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;heading.add_theme_font_size_override("font_size",44);column.add_child(heading)
 caption=Label.new();caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.add_theme_font_size_override("font_size",20);column.add_child(caption)
 hide()
func play(phase: String, turn: int, reduced: bool):
 abort();active_phase=phase
 heading.text={"PLAYER":"我方回合","ENEMY":"敵方回合","NEUTRAL":"第三方回合"}.get(phase,phase)
 var color={"PLAYER":Color("a3c6d4"),"ENEMY":Color("d5a196"),"NEUTRAL":Color("d9c38e")}.get(phase,Color.WHITE)
 heading.add_theme_color_override("font_color",color)
 caption.text="第 %d 回合  ·  %s" % [turn,{"PLAYER":"PLAYER PHASE","ENEMY":"ENEMY PHASE","NEUTRAL":"NEUTRAL PHASE"}.get(phase,phase)]
 caption.add_theme_color_override("font_color",Color("e4dece"))
 show();modulate.a=0;band.position.x=size.x*0.5-460+(-90 if not reduced else 0)
 tween=create_tween()
 tween.tween_property(self,"modulate:a",1.0,0.12 if reduced else 0.2)
 if not reduced:tween.parallel().tween_property(band,"position:x",size.x*0.5-460,0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 tween.tween_interval(0.12 if reduced else 0.5)
 tween.tween_property(self,"modulate:a",0.0,0.12 if reduced else 0.2)
 tween.tween_callback(func():hide();finished.emit())
 await finished
func abort():
 if tween!=null and tween.is_valid():tween.kill()
 if visible:hide();finished.emit()
func _exit_tree():
 if tween!=null and tween.is_valid():tween.kill()
