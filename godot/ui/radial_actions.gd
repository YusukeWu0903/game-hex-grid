extends Control
const IconButton = preload("res://ui/action_icon_button.gd")
const Catalog = preload("res://core/catalog.gd")
signal action_requested(action: String)
var buttons: Dictionary = {}
var board
var anchor_cell = Vector3i.ZERO
var ring_center = Vector2.ZERO
var unit_center = Vector2.ZERO
const ORDER = ["ATTACK","SKILL","ITEM","WAIT"]
const LABELS = {"ATTACK":"攻擊","SKILL":"技能","WAIT":"休息","ITEM":"道具"}
const KEYS = {"ATTACK":"A","SKILL":"S","WAIT":"W","ITEM":"I"}
const OFFSETS = [Vector2(-114,-77),Vector2(-38,-106),Vector2(38,-106),Vector2(114,-77)]
const EDGE = 153.0
var hover_id=""
var focus_id=""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	for id in ORDER:
		var item = IconButton.new()
		item.action_id = id
		item.name = "Action" + id
		item.accessibility_name = LABELS[id]
		item.mouse_entered.connect(func(): hover_id=id;refresh_focus())
		item.mouse_exited.connect(func():
			if hover_id==id:hover_id="";refresh_focus())
		item.focus_entered.connect(func(): focus_id=id;hover_id="";refresh_focus())
		item.focus_exited.connect(func():
			if focus_id==id:focus_id="";refresh_focus())
		item.pressed.connect(func(): action_requested.emit(id))
		item.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				action_requested.emit("CANCEL")
				item.accept_event())
		add_child(item)
		buttons[id] = item
	for i in range(ORDER.size()):
		var item = buttons[ORDER[i]]
		item.focus_next = item.get_path_to(buttons[ORDER[(i+1)%ORDER.size()]])
		item.focus_previous = item.get_path_to(buttons[ORDER[(i+ORDER.size()-1)%ORDER.size()]])
	hide()

func refresh_focus() -> void:
	var current=hover_id if not hover_id.is_empty() else focus_id
	if current.is_empty():
		for id in ORDER:
			if not buttons[id].disabled:current=id;break
	for id in buttons:buttons[id].highlighted=(id==current)

func configure(unit: Dictionary, chest: bool = false, portal: String = "") -> void:
	anchor_cell = unit.cell
	var skill = Catalog.action(unit,true)
	for id in ORDER:
		var item = buttons[id]
		item.disabled = false
		var tip = "%s  [%s]" % [LABELS[id],KEYS[id]]
		match id:
			"ATTACK":
				var attack = Catalog.action(unit)
				item.disabled = unit.mp<int(attack.mp_cost)
				tip += "\n%s · %d MP" % [attack.name,attack.mp_cost]
				tip += "\n%d 傷害 · 射程 %d–%d" % [attack.damage,attack.range_min,attack.range_max]
			"SKILL":
				item.disabled = unit.mp < skill.mp_cost
				tip = "%s  [S]\n%d MP · %d 傷害 · 射程 %d–%d" % [skill.name,skill.mp_cost,skill.damage,skill.range_min,skill.range_max]
				if item.disabled:
					tip += "\nMP 不足：目前 %d / 需要 %d" % [unit.mp,skill.mp_cost]
			"WAIT":
				tip += "\n結束這名角色的行動"
			"ITEM":
				tip += "\n選擇道具，再點自己或相鄰友軍"
		item.action_id = "CHEST" if id=="WAIT" and chest else id
		if id=="WAIT" and chest:tip="開箱 [W]\n開啟腳下寶箱，結束這名角色的行動"
		item.accessibility_name="開箱" if id=="WAIT" and chest else LABELS[id]
		if id=="WAIT" and not portal.is_empty():tip="%s · 休息 [W]\n下次我方回合開始時轉移" % portal
		item.tooltip_text = tip
		item.accessibility_description = tip
		item.queue_redraw()
	if not visible:hover_id="";focus_id=""
	refresh_focus()
	show()
	reposition()

func reposition() -> void:
	if board == null or not visible:
		return
	var new_unit_center: Vector2 = board.position_of(anchor_cell)
	# Keep the whole ring on the board; a leader connects an inset ring to its unit.
	var new_ring_center = Vector2(clampf(new_unit_center.x,EDGE,maxf(EDGE,size.x-EDGE)),
		clampf(new_unit_center.y,211,maxf(211,size.y-155)))
	var changed = new_unit_center != unit_center or new_ring_center != ring_center
	unit_center = new_unit_center
	ring_center = new_ring_center
	for i in range(ORDER.size()):
		buttons[ORDER[i]].position = ring_center+OFFSETS[i]-buttons[ORDER[i]].size*.5
	if changed: queue_redraw()

func _process(_delta: float) -> void:
	reposition()

func _draw() -> void:
	if unit_center.distance_to(ring_center) > 2:
		draw_line(unit_center,ring_center,Color(0.94,0.81,0.54,0.65),1.5,true)
		draw_arc(unit_center,9.0,0,TAU,24,Color("#e7c68b"),1.5,true)
