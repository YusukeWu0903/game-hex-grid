extends Control
const Art=preload("res://ui/openwork_art.gd")
const Chrome=preload("res://ui/game_chrome.gd")
const Mission=preload("res://core/mission_rules.gd")
const Catalog=preload("res://core/catalog.gd")
const Chapter=preload("res://ui/chapter_flow.gd")
const BattleChrome=preload("res://ui/battle_chrome.gd")
var hp_bar: ProgressBar
var mp_bar: ProgressBar
var app
var turn_label: Label
var actor: Control
var portrait: TextureRect
var actor_text: Label
var orders: HBoxContainer
var context_actions: HBoxContainer
var tip: Label
var hover_tip: Label
var modal: Control
var sheet: PanelContainer
var modal_body: VBoxContainer
var modal_kind=""
var focus_before: Control
var result_key=""
var portraits: Dictionary={}
var last_actor=""
var victory_battle_id=""
var victory_stage=0
func paper_label(parent, value: String, size_value: int = 18, leather: bool = false) -> Label:
 var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",BattleChrome.plate());parent.add_child(panel)
 var label=Label.new();label.text=value;label.add_theme_font_size_override("font_size",size_value);label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;panel.add_child(label);label.add_theme_color_override("font_color",Color("e4dece"));return label
func action(parent, value: String, callback: Callable, disabled: bool = false) -> Button:
 var b=Button.new();b.text=value;b.disabled=disabled;b.custom_minimum_size.y=42;b.pressed.connect(callback);parent.add_child(b);Chrome.bind(b,app)
 BattleChrome.button(b)
 return b
func clear(parent):
 for child in parent.get_children():parent.remove_child(child);child.queue_free()
func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
 Chrome.apply(self)
 z_index=6
 var turn=Control.new();turn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP);turn.offset_left=-205;turn.offset_right=205;turn.offset_top=14;turn.offset_bottom=60;turn.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(turn)
 turn_label=paper_label(turn,"第 1 回合",22,true);turn_label.get_parent().set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 orders=HBoxContainer.new();orders.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);orders.alignment=BoxContainer.ALIGNMENT_END;orders.offset_left=-300;orders.offset_right=-20;orders.offset_top=16;orders.offset_bottom=60;add_child(orders)
 actor=Control.new();actor.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT);actor.offset_left=15;actor.offset_top=-200;actor.offset_right=345;actor.offset_bottom=-20;actor.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(actor)
 var plate=Panel.new();plate.position=Vector2(108,65);plate.size=Vector2(240,119);plate.mouse_filter=Control.MOUSE_FILTER_IGNORE;plate.add_theme_stylebox_override("panel",BattleChrome.plate());actor.add_child(plate)
 actor_text=Label.new();actor_text.position=Vector2(28,10);actor_text.add_theme_font_size_override("font_size",17);actor_text.add_theme_color_override("font_color",Color("fff1d4"));plate.add_child(actor_text)
 hp_bar=resource_row(plate,"HP",49,Color("65b98a"))
 mp_bar=resource_row(plate,"MP",80,Color("62add2"))
 portrait=TextureRect.new();portrait.position=Vector2(-12,-5);portrait.size=Vector2(153,194);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE;actor.add_child(portrait)
 context_actions=HBoxContainer.new();context_actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);context_actions.offset_left=-290;context_actions.offset_right=290;context_actions.offset_top=-72;context_actions.offset_bottom=-24;context_actions.alignment=BoxContainer.ALIGNMENT_CENTER;add_child(context_actions)
 var overview=action(self,"Tab  戰況",toggle_overview);overview.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);overview.offset_left=-182;overview.offset_right=-14;overview.offset_top=-202;overview.offset_bottom=-160
 tip=Label.new();tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP);tip.offset_left=-340;tip.offset_right=340;tip.offset_top=77;tip.offset_bottom=106;tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;tip.mouse_filter=Control.MOUSE_FILTER_IGNORE;tip.add_theme_color_override("font_color",Color("f1eee4"));tip.add_theme_color_override("font_shadow_color",Color("252923"));tip.add_theme_constant_override("shadow_offset_x",1);tip.add_theme_constant_override("shadow_offset_y",1);add_child(tip)
 hover_tip=paper_label(self,"",16);hover_tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;var hp=hover_tip.get_parent();hp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hp.offset_left=-300;hp.offset_right=300;hp.offset_top=-246;hp.offset_bottom=-110;hp.mouse_filter=Control.MOUSE_FILTER_IGNORE
 modal=Control.new();modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(modal)
 var dim=ColorRect.new();dim.color=Color(0.08,0.09,0.08,0.62);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);modal.add_child(dim)
 sheet=PanelContainer.new();sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.offset_left=70;sheet.offset_right=-70;sheet.offset_top=90;sheet.offset_bottom=-90;modal.add_child(sheet)
 modal_body=VBoxContainer.new();modal_body.add_theme_constant_override("separation",14);sheet.add_child(modal_body)
 hover_tip.get_parent().hide()
 modal.mouse_force_pass_scroll_events=false
 dim.mouse_force_pass_scroll_events=false
 modal.hide();hide()
func hud_portrait(unit: Dictionary) -> Texture2D:
 var path=Catalog.data().character_art[unit.id].portrait if unit.faction=="PLAYER" else "res://assets/portraits/%s.png" % Catalog.data().jobs[unit.job].enemy_portrait
 if not portraits.has(path):
  var source: Texture2D=load(path)
  var bounds=Rect2(source.get_image().get_used_rect())
  var height=bounds.size.y*.54
  var width=minf(bounds.size.x,height*.88)
  var crop=AtlasTexture.new()
  crop.atlas=source
  crop.region=Rect2(bounds.position+Vector2((bounds.size.x-width)*.5,0),Vector2(width,height))
  portraits[path]=crop
 return portraits[path]

func resource_row(parent: Control, title: String, y: float, tint: Color) -> ProgressBar:
 var label=Label.new();label.position=Vector2(28,y-3);label.name=title;label.add_theme_font_size_override("font_size",16);label.add_theme_color_override("font_color",Color("efe4cf"));parent.add_child(label)
 var bar=ProgressBar.new();bar.position=Vector2(143,y+6);bar.size=Vector2(80,9);bar.show_percentage=false;bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var track=StyleBoxFlat.new();track.bg_color=Color("191818");track.set_corner_radius_all(4)
 var fill=track.duplicate();fill.bg_color=tint
 bar.add_theme_stylebox_override("background",track);bar.add_theme_stylebox_override("fill",fill);parent.add_child(bar)
 bar.size=Vector2(80,9)
 return bar

func sync():
 var active=app.mode in ["BATTLE","DEPLOYMENT","RESULT"]
 visible=active;app.set_combat_layout(active)
 if not active:
  close_modal();result_key="";return
 turn_label.text="戰前佈陣" if app.mode=="DEPLOYMENT" else ("戰鬥結束" if app.mode=="RESULT" else "第 %d 回合 · %s" % [app.battle.turn,"我方行動" if app.battle.phase=="PLAYER" else "敵方行動"])
 var unit=app.battle.get_unit(app.inspected_id) if not app.inspected_id.is_empty() else app.selected_unit()
 actor.visible=not unit.is_empty()
 if not unit.is_empty():
  var portrait_key=str(unit.id)+"/"+str(unit.job)
  if last_actor!=portrait_key:portrait.texture=hud_portrait(unit);last_actor=portrait_key
  actor_text.text="%s · %s · %s" % [unit.name,"我方" if unit.faction=="PLAYER" else "敵方","已行動" if unit.acted else "可行動"]
  hp_bar.max_value=unit.max_hp;hp_bar.value=unit.hp
  mp_bar.max_value=maxi(1,unit.max_mp);mp_bar.value=unit.mp
  actor_text.get_parent().get_node("HP").text="HP  %d/%d" % [unit.hp,unit.max_hp]
  actor_text.get_parent().get_node("MP").text="MP  %d/%d" % [unit.mp,unit.max_mp]
 if app.mode=="BATTLE" and app.battle.layers.size()>1:turn_label.text+=" · "+app.board.map.name
 clear(orders);action(orders,"戰術指令",open_commands,app.busy)
 action(orders,"威脅 [T]"+(" ●" if app.show_all_threats else ""),func(): app.show_all_threats=not app.show_all_threats;app.battle_ui(),app.mode!="BATTLE" or app.busy)
 clear(context_actions)
 if app.mode=="DEPLOYMENT":
  if not app.battle.map.get("briefingRoutes",[]).is_empty():action(context_actions,"路線簡報",open_briefing)
  action(context_actions,"部署名單",open_deploy)
  action(context_actions,"自動部署",func(): app.battle.auto_deploy();app.refresh_deployment())
  action(context_actions,"開始戰鬥",app.start_battle,app.battle.units.filter(func(u): return u.faction=="PLAYER").is_empty())
 elif app.mode=="BATTLE":
  if not unit.is_empty():action(context_actions,"角色狀態",func():
   var body=open_sheet("角色狀態","status")
   if body!=null:preload("res://ui/character_status.gd").render(body,unit,app.battle.progression,true),app.busy)
  if app.action_mode=="ITEM" and not unit.is_empty():action(context_actions,"更換道具",open_items)
  action(context_actions,"結束我方回合",func(): app.confirm("讓尚未行動的角色全部待機？",app.end_turn),app.busy or app.battle.phase!="PLAYER")
 else:
  action(context_actions,"戰報與結算",open_result)
  var key=str(app.battle.turn)+app.battle.result
  if key!=result_key:result_key=key;call_deferred("open_result")
 if modal.visible:
  app.board.camera_locked=true
  app.radial_actions.hide()
func hover(value: String):
 hover_tip.text=value
 hover_tip.get_parent().visible=visible and not value.is_empty() and not modal.visible
func open_sheet(title: String, kind: String):
 if app.busy:return null
 focus_before=get_viewport().gui_get_focus_owner();modal_kind=kind;clear(modal_body)
 sheet.add_theme_stylebox_override("panel",Art.style("sheet"))
 sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.offset_left=70;sheet.offset_right=-70;sheet.offset_top=90;sheet.offset_bottom=-90
 if kind=="status":sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 if kind=="result":
  sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER);sheet.offset_left=-380;sheet.offset_right=380;sheet.offset_top=-360;sheet.offset_bottom=360
 if kind in ["commands","deploy","items"]:
  sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER);sheet.offset_left=-285;sheet.offset_right=285;sheet.offset_top=-330;sheet.offset_bottom=330
 var heading=HBoxContainer.new();modal_body.add_child(heading)
 var title_label=Label.new();title_label.text=title;title_label.add_theme_font_size_override("font_size",26);title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.add_child(title_label)
 var close=Chrome.icon_button("close","返回戰場 [Esc]",close_modal,app,40);heading.add_child(close)
 app.board.landing_tag="";app.board.queue_redraw()
 modal.show();app.radial_actions.hide();app.board.camera_locked=true;hover_tip.get_parent().hide();close.grab_focus()
 for node in find_children("*","BaseButton",true,false):
  if not modal.is_ancestor_of(node):node.focus_mode=Control.FOCUS_NONE
 for node in app.radial_actions.find_children("*","BaseButton",true,false):node.focus_mode=Control.FOCUS_NONE
 return modal_body
func close_modal():
 var was_open=modal.visible
 var canceled_items=modal_kind=="items" and app.selected_item.is_empty()
 if canceled_items:app.action_mode="COMMAND"
 modal.hide();modal_kind=""
 if was_open and app!=null:
  if canceled_items:app.sync_board()
  else:app.sync_radial_actions()
 if app!=null:app.board.camera_locked=app.busy
 for node in find_children("*","BaseButton",true,false):
  if not modal.is_ancestor_of(node):node.focus_mode=Control.FOCUS_ALL
 if app!=null:
  for node in app.radial_actions.find_children("*","BaseButton",true,false):node.focus_mode=Control.FOCUS_ALL
 if is_instance_valid(focus_before) and focus_before.is_visible_in_tree():focus_before.grab_focus()
func toggle_overview():
 if app.busy:return
 if modal.visible and modal_kind=="overview":close_modal();return
 var body=open_sheet("戰況總覽", "overview")
 if app.mode=="BATTLE" and app.battle.layers.size()>1:
  var tabs=HBoxContainer.new();body.add_child(tabs)
  for layer in app.battle.layers:
   action(tabs,app.battle.layer_map(layer).name,func():
    close_modal()
    app.view_battle_layer(layer)
    toggle_overview(),layer==app.battle.view_layer)
 var row=HBoxContainer.new();row.size_flags_vertical=Control.SIZE_EXPAND_FILL;row.add_theme_constant_override("separation",25);body.add_child(row)
 var map=preload("res://ui/tactical_overview.gd").new();map.app=app;row.add_child(map)
 map.cell_chosen.connect(func(cell):close_modal();app.board.focus_cell(cell))
 var scroll=ScrollContainer.new();scroll.custom_minimum_size.x=380;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;row.add_child(scroll)
 var info=VBoxContainer.new();info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(info)
 var goals=Label.new();goals.text=Mission.description(app.battle.mission,app.battle.turn);goals.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info.add_child(goals)
 if app.level.get("winCondition")=="CHEST_AND_ALL":
  var progress=Label.new();progress.text=Chapter.progress_text(app.battle);progress.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info.add_child(progress)
 for faction in ["PLAYER","ENEMY"]:
  var units=app.board.units.filter(func(u):return u.faction==faction and u.hp>0)
  var label=Label.new();label.text=("藍色 · 我方" if faction=="PLAYER" else "紅色 · 敵方")+"  %d 人" % units.size();info.add_child(label)
  for unit in units:
   action(info,"%s  HP %d/%d" % [unit.name,unit.hp,unit.max_hp],func():close_modal();app.board.focus_cell(unit.cell))
 var hint=Label.new();hint.text="點地圖或名單定位 · 淡金圈為目標區域 · 金色方塊為未開寶箱";hint.add_theme_font_size_override("font_size",15);body.add_child(hint)
func round_list(parent) -> ItemList:
 var title=Label.new();title.text="選擇回溯回合（共 %d 回合）" % app.battle.history.size();parent.add_child(title)
 var picker=ItemList.new();picker.name="RewindRounds";picker.custom_minimum_size=Vector2(0,150);parent.add_child(picker)
 for state in app.battle.history:
  var index=picker.add_item("第 %d 回合開始%s" % [int(state.turn)," · 目前回合" if int(state.turn)==app.battle.turn else ""])
  picker.set_item_metadata(index,int(state.turn))
 if picker.item_count>0:picker.select(picker.item_count-1)
 return picker
func open_commands():
 var body=open_sheet("戰術指令","commands")
 if body==null:return
 if app.mode=="BATTLE":
  action(body,"儲存戰鬥 [Ctrl+S]",func():close_modal();app.request_save_battle(),app.battle.phase!="PLAYER")
  var picker=round_list(body)
  action(body,"回溯到選定回合",func():
   var turn=int(picker.get_item_metadata(picker.get_selected_items()[0]));close_modal();app.confirm("回到第 %d 回合開始？其後行動與掉落將還原。" % turn,func():app.rewind_battle(turn)),picker.item_count==0 or app.battle.phase!="PLAYER")
 action(body,"重置視角",func():close_modal();app.board.reset_camera())
 action(body,"操作說明 [F1]",app.show_help)
 action(body,"返回世界地圖",func():app.confirm("離開這場戰鬥？尚未保存的進度不會保留。",app.show_menu))
func open_briefing():
 if app.mode!="DEPLOYMENT":return
 var body=open_sheet(app.battle.map.name+"　｜　部署簡報","briefing")
 if body==null:return
 var map=preload("res://ui/tactical_overview.gd").new()
 map.app=app
 map.briefing=true
 body.add_child(map)
 map.custom_minimum_size=Vector2(200,160)
 for i in app.battle.map.briefingRoutes.size():
  var route=app.battle.map.briefingRoutes[i]
  var legend=Label.new()
  var cost=0
  for key in route.cells.slice(1):cost+=app.Hex.terrain_cost(app.battle.map,app.Hex.cell(key))
  legend.text="%s　%s　｜　%d 格 · 移動成本 %d　｜　%s" % [String.chr(65+i),route.name,route.cells.size()-1,cost,route.note]
  legend.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  legend.add_theme_color_override("font_color",Color("513513") if i%2==0 else Color("17483e"))
  body.add_child(legend)
 if not app.board.portal_cells.is_empty():
  var entrances=Label.new()
  var locations: Array[String]=[]
  for key in app.board.portal_cells:
   locations.append(app.board.portal_cells[key].name+" "+app.Hex.coordinate_label(app.Hex.cell(key)))
  entrances.text="山洞　"+"　／　".join(locations)+"　·　在洞口休息，下次我方回合轉移"
  body.add_child(entrances)
 var goal=Label.new()
 goal.text=Mission.description(app.battle.mission,app.battle.turn)
 goal.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 body.add_child(goal)
 action(body,"開始佈陣",close_modal)
func open_deploy():
 var body=open_sheet("出戰部署","deploy")
 if body==null:return
 var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(scroll)
 var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
 for id in app.battle.allowed_ids:
  var unit=Catalog.player(id,Vector3i.ZERO)
  action(list,unit.name+" · "+Catalog.data().jobs[unit.job].name+(" · 已部署" if not app.battle.get_unit(id).is_empty() else ""),func():close_modal();app.selection=id;app.refresh_deployment();app.notice("選擇我方出生格放置 "+unit.name))
func open_items():
 var body=open_sheet("使用道具","items")
 if body==null:return
 if app.battle.inventory.keys().filter(func(id):return Catalog.data().items.has(id) and int(app.battle.inventory[id])>0).is_empty():
  var empty=Label.new();empty.text="目前沒有可用道具。";body.add_child(empty)
 var cards=HFlowContainer.new();cards.add_theme_constant_override("h_separation",14);body.add_child(cards)
 for id in app.battle.inventory:
  if Catalog.data().items.has(id) and int(app.battle.inventory[id])>0:
   var item: Dictionary=Catalog.data().items[id]
   var effects: PackedStringArray=[]
   if item.hp>0: effects.append("HP +%d" % item.hp)
   if item.mp>0: effects.append("MP +%d" % item.mp)
   var effect_text="  ·  ".join(effects)
   var b=preload("res://ui/equipment_art.gd").tile(cards,id,"%s ×%d" % [item.name,app.battle.inventory[id]],func():app.selected_item=id;close_modal();app.notice("%s：點自己或相鄰友軍。" % item.name),false,Vector2(192,202))
   b.name="BattleItem_"+id
   if effect_text.is_empty(): continue
   b.tooltip_text="%s　%s" % [item.name,effect_text]
   b.accessibility_description=effect_text
   var tag=Label.new()
   tag.name="RecoveryTag"
   tag.text=effect_text
   tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
   tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
   tag.add_theme_font_size_override("font_size",20)
   tag.add_theme_color_override("font_color",Color.WHITE)
   var backing=StyleBoxFlat.new()
   backing.bg_color=Color("#39352f")
   backing.set_corner_radius_all(4)
   backing.content_margin_left=9
   backing.content_margin_right=9
   tag.add_theme_stylebox_override("normal",backing)
   b.add_child(tag)
   tag.size=tag.get_combined_minimum_size()
   tag.position=Vector2(roundf((b.custom_minimum_size.x-tag.size.x)/2.0),0)
func open_result():
 if not is_instance_valid(app) or app.mode!="RESULT":return
 var body=open_sheet("戰鬥勝利" if app.battle.result=="VICTORY" else "戰鬥失敗","result")
 if body==null:return
 if app.battle.result=="VICTORY":
  if victory_battle_id!=app.battle.battle_id:victory_battle_id=app.battle.battle_id;victory_stage=0
  clear(body)
  sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.offset_left=100;sheet.offset_right=-100;sheet.offset_top=80;sheet.offset_bottom=-80
  var presentation=preload("res://ui/victory_presentation.gd").new();presentation.hud=self;body.add_child(presentation)
  return
 sheet.add_theme_stylebox_override("panel",Art.style("sheet"))
 sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.offset_left=110;sheet.offset_right=-110;sheet.offset_top=90;sheet.offset_bottom=-90
 var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(scroll)
 var content=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",18);scroll.add_child(content)
 var title=Label.new();title.text="DEFEAT";title.add_theme_font_size_override("font_size",58);title.add_theme_color_override("font_color",Color("80594c"));content.add_child(title)
 var reason=Label.new();reason.text=app.battle.result_reason if not app.battle.result_reason.is_empty() else "我方全軍覆沒。";reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;content.add_child(reason)
 var recap=Label.new();recap.text="第 %d 回合 · 本場經驗與戰利品尚未入庫\n回溯可重做行動；重新再戰則恢復全員 HP／MP。" % app.battle.turn;content.add_child(recap)
 var portraits=HFlowContainer.new();portraits.add_theme_constant_override("h_separation",18);content.add_child(portraits)
 for id in app.battle.pending_exp:
  var unit=Catalog.player(id,Vector3i.ZERO)
  var actor_column=VBoxContainer.new();portraits.add_child(actor_column)
  var art=TextureRect.new();art.texture=Art.portrait(unit);art.custom_minimum_size=Vector2(95,90);art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;actor_column.add_child(art)
  var name_label=Label.new();name_label.text=unit.name;name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;actor_column.add_child(name_label)
 var picker=round_list(content)
 var footer=HFlowContainer.new();footer.add_theme_constant_override("h_separation",20);body.add_child(footer)
 var rewind=action(footer,"回溯到選定回合",func():
  var target=int(picker.get_item_metadata(picker.get_selected_items()[0]));close_modal()
  app.confirm("回到第 %d 回合開始？其後行動與掉落將還原。" % target,func():app.rewind_battle(target)),picker.item_count==0 or app.battle.settled)
 Chrome.primary(rewind)
 for source in app.sidebar.get_children():
  if source is Button and not source is OptionButton and source.text!="回溯到選定回合":
   action(footer,source.text,func():
    close_modal()
    if is_instance_valid(source):source.pressed.emit(),source.disabled)
func _gui_input(event):
 if modal.visible and event is InputEventMouse:accept_event()
