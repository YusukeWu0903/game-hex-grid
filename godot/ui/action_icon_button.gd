extends Button
var action_id = ""
var accent = Color("#79c8dd")

func _ready() -> void:
	text = ""
	custom_minimum_size = Vector2(54,54)
	size = Vector2(54,54)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for state in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size/2.0) <= size.x/2.0

func _draw() -> void:
	var art=preload("res://ui/openwork_art.gd")
	var tint=Color(0.62,0.62,0.62,0.85) if disabled else (Color(0.8,0.8,0.8) if is_pressed() else (Color(1.14,1.14,1.14) if is_hovered() else Color.WHITE))
	draw_texture_rect(art.texture("leather_base"),Rect2(Vector2(3,3),size-Vector2(6,6)),false,tint)
	var tex=preload("res://assets/ui/commands/reset.svg") if action_id=="CANCEL" else art.texture(action_id)
	var fitted=tex.get_size()*minf(44.0/tex.get_width(),44.0/tex.get_height())
	draw_texture_rect(tex,Rect2((size-fitted)*0.5-Vector2(0,2),fitted),false,Color(0.6,0.6,0.6,0.65) if disabled else Color.WHITE)
	if has_focus():draw_arc(size*0.5,25,0,TAU,40,Color("d6c9ad"),1.5,true)
	if disabled:
		draw_line(Vector2(38,42),Vector2(47,42),Color("4b4942"),2)
