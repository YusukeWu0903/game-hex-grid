extends Button
const Chrome=preload("res://ui/battle_chrome.gd")
const ICONS={
	"ATTACK":preload("res://assets/ui/battle/attack.png"),
	"SKILL":preload("res://assets/ui/battle/skill.png"),
	"ITEM":preload("res://assets/ui/battle/item.png"),
	"WAIT":preload("res://assets/ui/battle/wait.png")
}
var action_id = ""
var highlighted=false:
	set(value):
		if highlighted!=value:
			highlighted=value
			queue_redraw()

func _ready() -> void:
	custom_minimum_size=Vector2(68,68)
	size=custom_minimum_size
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	for state in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO,size).has_point(point):return false
	var edge=Vector2(minf(point.x,size.x-point.x),minf(point.y,size.y-point.y))
	return edge.x+edge.y>=10

func _draw() -> void:
	var active=highlighted and not disabled
	var state="disabled" if disabled else ("pressed" if is_pressed() else ("focus" if active else "normal"))
	draw_style_box(Chrome.plate(state),Rect2(Vector2.ZERO,size))
	var tex=ICONS.get(action_id)
	if tex==null:tex=preload("res://ui/openwork_art.gd").texture(action_id)
	var fitted=tex.get_size()*minf(48.0/tex.get_width(),48.0/tex.get_height())
	draw_texture_rect(tex,Rect2((size-fitted)*0.5,fitted),false,Color("9b938a") if disabled else Color.WHITE)
	if active:
		var middle=Vector2(size.x*.5,size.y+2)
		draw_colored_polygon(PackedVector2Array([middle+Vector2(-6,0),middle+Vector2(6,0),middle+Vector2(0,7)]),Color("ffedb9"))
		var rect=Rect2(-2,size.y+10,size.x+4,25)
		draw_style_box(Chrome.plate(),rect)
		draw_string(get_theme_default_font(),rect.position+Vector2(0,19),accessibility_name,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,16,Color("fff2d9"))
