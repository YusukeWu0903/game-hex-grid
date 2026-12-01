extends RefCounted

const PLATE=preload("res://assets/ui/battle/plate.png")
const FOCUS=preload("res://assets/ui/battle/focus.png")
static var plates: Dictionary={}

static func plate(state: String="normal") -> StyleBoxTexture:
	if plates.has(state):return plates[state]
	var result=StyleBoxTexture.new()
	result.texture=FOCUS if state in ["hover","pressed","focus"] else PLATE
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		result.set_texture_margin(side,14)
		result.set_content_margin(side,14 if side in [SIDE_LEFT,SIDE_RIGHT] else 6)
	if state=="disabled":result.modulate_color=Color("928c83")
	if state=="pressed":result.modulate_color=Color("cab28c")
	plates[state]=result
	return result

static func button(control: Button) -> void:
	for state in ["normal","hover","pressed","disabled","focus"]:
		control.add_theme_stylebox_override(state,plate(state))
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		control.add_theme_color_override(key,Color("fff0d4"))
	control.add_theme_color_override("font_disabled_color",Color("bcb4a4"))
