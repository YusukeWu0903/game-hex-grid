extends TextureRect

const PREPARATION = preload("res://assets/ui/preparation/backdrop.png")

# The landscape band belongs to the same sheet as the preparation screen.
static var landscape: AtlasTexture

static func roster_texture() -> Texture2D:
	if landscape == null:
		landscape = AtlasTexture.new()
		landscape.atlas = PREPARATION
		landscape.region = Rect2(960, 0, 650, 59)
		landscape.filter_clip = true
	return landscape

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip_contents = true

static func place(parent: Control, rect: Rect2, source: Texture2D) -> TextureRect:
	var plate = load("res://ui/portrait_backplate.gd").new()
	plate.texture = source
	parent.add_child(plate)
	plate.position = rect.position
	plate.size = rect.size
	return plate
