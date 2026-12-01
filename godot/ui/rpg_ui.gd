extends RefCounted
const Catalog = preload("res://core/catalog.gd")
const Hex = preload("res://core/hex_rules.gd")
const Progression = preload("res://core/progression.gd")
static func battle_controls(app) -> void:
	var unit = app.selected_unit()
	if not unit.is_empty():
		app.label("Lv.%d%s" % [int(unit.get("level",1))," · 本場暫存 EXP +%d" % int(app.battle.pending_exp.get(unit.id,0)) if unit.faction=="PLAYER" else ""],14)
	if not unit.is_empty(): app.label("物防 %d · 魔防 %d · 盾牆 +%d" % [unit.defense,unit.resistance,unit.guard],14)
	if app.action_mode=="ITEM" and not app.selection.is_empty():
		app.label("選道具，再點自己或相鄰友軍",14)
		for id in Catalog.data().items:
			if int(app.battle.inventory.get(id,0))>0:
				app.button("%s ×%d" % [Catalog.item_name(id),app.battle.inventory[id]],func():
					app.selected_item = id
					app.notice("%s：點選自己或相鄰友軍。" % Catalog.item_name(id)))

static func add_rewind(app) -> void:
	if app.battle.history.is_empty() or app.battle.settled: return
	var picker = OptionButton.new()
	for state in app.battle.history: picker.add_item("第 %d 回合開始" % int(state.turn),int(state.turn))
	picker.select(app.battle.history.size()-1)
	picker.disabled = app.busy or app.battle.phase=="ENEMY"
	app.sidebar.add_child(picker)
	app.button("回溯到選定回合",func():
		var target = picker.get_selected_id()
		app.confirm("回到第 %d 回合開始？其後行動與掉落將還原。" % target,func(): app.rewind_battle(target)),app.busy or app.battle.phase=="ENEMY")

static func sync_targets(app) -> void:
	if app.mode!="BATTLE" or not app.battle.can_control(app.selection): return
	var actor = app.selected_unit()
	if app.action_mode=="ITEM":
		for unit in app.battle.units:
			if unit.faction=="PLAYER" and Hex.distance(actor.cell,unit.cell)<=1: app.board.target_cells[Hex.key(unit.cell)]=true

static func result_controls(app) -> void:
	app.label("角色經驗（勝利後保存）",18)
	for id in app.battle.pending_exp:
		var outcome = app.battle.experience_results.get(id,{})
		var detail = "暫存 +%d" % int(app.battle.pending_exp[id])
		if not outcome.is_empty():
			detail = "+%d EXP · Lv.%d → %d" % [outcome.gained,Progression.level_for(int(outcome.before)),Progression.level_for(int(outcome.after))]
		elif app.battle.result!="VICTORY": detail += "（未獲取）"
		app.label(Catalog.player(id,Vector3i.ZERO).name+" · "+detail,14)
	app.label("戰利品已正式入庫。" if app.battle.settled else "戰利品尚未入庫；敗北可回溯。",14)
	for id in app.battle.campaign_reward:
		app.label("首通獎勵：%s ×%d" % [Catalog.item_name(id),app.battle.campaign_reward[id]],16)
	for id in app.battle.pending_loot:
		if int(app.battle.pending_loot[id])>0: app.label("%s ×%d" % [Catalog.item_name(id),app.battle.pending_loot[id]],14)
	if app.battle.result=="VICTORY" and not app.battle.settled:
		app.button("重試保存結算",func():
			var failure = app.party.claim(app.battle)
			app.battle_ui()
			if not failure.is_empty(): app.notice(failure))
	if not app.battle.settled: add_rewind(app)

static func show_party(app) -> void:
	app.invalidate_animation()
	app.mode="PARTY"
	app.campaign_hub.open(app)
	app.campaign_hub.open_town()
	load("res://ui/equipment_page.gd").show(app.campaign_hub)