extends RefCounted
const Backplate = preload("res://ui/portrait_backplate.gd")
const Catalog=preload("res://core/catalog.gd")
const Prep=preload("res://core/preparation.gd")
const Chrome=preload("res://ui/game_chrome.gd")
const Progression=preload("res://core/progression.gd")
const Slots={"weapon":"武器","armor":"防具","accessory":"飾品"}
static func text(parent, value: String, font_size: int = 18) -> Label:
 var label=Label.new();label.text=value;label.theme_type_variation="SectionHeading" if font_size>=22 else "Label";label.add_theme_font_size_override("font_size",font_size);parent.add_child(label);return label
static func button(parent, title: String, callback: Callable, app, disabled: bool = false) -> Button:
 var b=Button.new();b.text=title;b.custom_minimum_size.y=42;b.disabled=disabled;b.pressed.connect(callback);parent.add_child(b);Chrome.bind(b,app);return b
static func party(hub, candidate: Variant = null, message: String = ""):
 preload("res://ui/equipment_page.gd").show(hub,candidate,message)
static func is_quest(id: String) -> bool:
 for rule in Catalog.data().get("chapter_rules",{}).values():
  if rule.get("treasure","")==id:return true
 return false
static func bag(hub):
 var body=load("res://ui/equipment_page.gd").page(hub,"bag")
 var filters=HFlowContainer.new();body.add_child(filters)
 var state={"category":"all","query":"","sort":0,"selected":"","copy_key":"","page":0}
 var row=HBoxContainer.new();row.add_theme_constant_override("separation",24);body.add_child(row)
 var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(560,430);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;row.add_child(scroll)
 var list=GridContainer.new();list.columns=3;list.add_theme_constant_override("h_separation",12);list.add_theme_constant_override("v_separation",16);scroll.add_child(list)
 var detail=VBoxContainer.new();detail.custom_minimum_size.x=390;detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(detail)
 var paging=HBoxContainer.new();body.add_child(paging)
 var info=func(id,copy_key):
  state.copy_key=copy_key
  state.selected=id
  for entry in list.get_children():
   if entry is Button:entry.set_pressed_no_signal(str(entry.name)==copy_key)
  for child in detail.get_children():detail.remove_child(child);child.queue_free()
  if id.is_empty():text(detail,"此分類沒有符合的物品。",20);return
  text(detail,Catalog.item_name(id),28)
  load("res://ui/equipment_page.gd").line(detail)
  var art=TextureRect.new();art.texture=preload("res://ui/equipment_art.gd").texture(id);art.custom_minimum_size=Vector2(260,240);art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;detail.add_child(art)
  if Prep.category(id)=="item":text(detail,"持有 %d" % hub.app.party.inventory[id],17)
  var description=text(detail,Prep.description(id),17);description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var owners=[]
  for actor in Prep.holders(hub.app.party,id):owners.append(Catalog.player(actor,Vector3i.ZERO).name)
  if not owners.is_empty():text(detail,"裝備中："+"、".join(owners),16)
  if is_quest(id):text(detail,"任務物品 · 由關卡寶箱取得",16)
 var refresh=func():
  for child in list.get_children():list.remove_child(child);child.queue_free()
  var ids=[]
  for id in hub.app.party.inventory:
   if int(hub.app.party.inventory[id])<=0:continue
   if state.category!="all" and not (is_quest(id) if state.category=="quest" else Prep.category(id)==state.category):continue
   if not state.query.is_empty() and not Catalog.item_name(id).contains(state.query):continue
   ids.append(id)
  ids.sort_custom(func(a,b):
   if state.sort==1 and hub.app.party.inventory[a]!=hub.app.party.inventory[b]:return hub.app.party.inventory[a]>hub.app.party.inventory[b]
   return Catalog.item_name(a).naturalnocasecmp_to(Catalog.item_name(b))<0)
  var total=0
  for id in ids:total+=int(hub.app.party.inventory[id]) if Prep.category(id)!="item" else 1
  state.page=clampi(int(state.page),0,maxi(0,ceili(float(total)/12.0)-1))
  var skipped=0
  for id in ids:
   var copies=int(hub.app.party.inventory[id]) if Prep.category(id)!="item" else 1
   var first=maxi(0,int(state.page)*12-skipped)
   var last=mini(copies,int(state.page)*12+12-skipped)
   for copy in range(first,maxi(first,last)):
    var copy_key="Bag_"+id+("" if copy==0 else "_"+str(copy))
    var b=preload("res://ui/equipment_art.gd").tile(list,id,Catalog.item_name(id),func():info.call(id,copy_key),false,Vector2(168,150))
    b.name=copy_key;b.toggle_mode=true;b.set_meta("item_id",id)
   skipped+=copies
  for child in paging.get_children():paging.remove_child(child);child.queue_free()
  if total>12:
   var prev=button(paging,"‹",func():state.page-=1;body.get_meta("refresh").call(),hub.app,state.page==0)
   prev.name="PreviousBagPage"
   text(paging,"%d / %d" % [state.page+1,ceili(float(total)/12.0)],18)
   var next=button(paging,"›",func():state.page+=1;body.get_meta("refresh").call(),hub.app,(state.page+1)*12>=total)
   next.name="NextBagPage"
  var current=list.get_node_or_null(NodePath(state.copy_key)) if not state.copy_key.is_empty() else null
  if current==null and list.get_child_count()>0:current=list.get_child(0)
  if current==null:info.call("","")
  else:info.call(current.get_meta("item_id"),str(current.name))
 body.set_meta("refresh",refresh)
 for key in {"all":"全部","weapon":"武器","armor":"防具","accessory":"飾品","item":"消耗品","quest":"任務物品"}:
  var names={"all":"全部","weapon":"武器","armor":"防具","accessory":"飾品","item":"消耗品","quest":"任務物品"}
  var b=button(filters,names[key],func():
   state.category=key;state.page=0
   for child in filters.get_children():child.set_pressed_no_signal(child.name=="Category_"+key)
   refresh.call(),hub.app);b.name="Category_"+key;b.toggle_mode=true;b.button_pressed=key=="all"
 var tools=HBoxContainer.new();body.add_child(tools);body.move_child(tools,1)
 var search=LineEdit.new();search.name="BagSearch";search.placeholder_text="搜尋物品名稱";search.custom_minimum_size=Vector2(340,42);tools.add_child(search)
 search.text_changed.connect(func(value):state.query=value.strip_edges();state.page=0;refresh.call())
 var sort=OptionButton.new();sort.add_item("名稱排序");sort.add_item("持有數量：多到少");tools.add_child(sort)
 sort.item_selected.connect(func(index):state.sort=index;refresh.call())

 refresh.call()
static func members(parent, ids: Array, changed: Callable, app, width: float = 480):
 var pool=HFlowContainer.new();pool.add_theme_constant_override("h_separation",14);pool.add_theme_constant_override("v_separation",10);parent.add_child(pool)
 for actor in Catalog.roster():
  var check=CheckBox.new();check.text=actor.name;check.button_pressed=ids.has(actor.id);pool.add_child(check)
  if width>=300:
   check.custom_minimum_size=Vector2(132,115);check.alignment=HORIZONTAL_ALIGNMENT_CENTER
   check.add_theme_constant_override("h_separation",3)
   Backplate.place(check,Rect2(9,0,114,76),Backplate.roster_texture())
   var image=preload("res://ui/equipment_art.gd").image(check,preload("res://ui/equipment_art.gd").face(Catalog.player(actor.id,Vector3i.ZERO)),Rect2(9,0,114,76))
   image.modulate=Color.WHITE if ids.has(actor.id) else Color(.62,.62,.62,1)
   var style=Chrome.surface(Color("77836a38") if ids.has(actor.id) else Color.TRANSPARENT,Color("7c816c") if ids.has(actor.id) else Color("827b6c40"));style.content_margin_top=78;check.add_theme_stylebox_override("normal",style);check.add_theme_stylebox_override("pressed",style)
  check.toggled.connect(func(on):
   var next=ids.duplicate()
   if on:next.append(actor.id)
   else:next.erase(actor.id)
   changed.call(next))
 var order_parent=parent
 if width>=300:
  load("res://ui/equipment_page.gd").line(parent)
  text(parent,"出戰順序",22)
  if ids.is_empty():text(parent,"選取上方角色加入編隊。",17)
  var order_grid=GridContainer.new();order_grid.columns=2;order_grid.add_theme_constant_override("h_separation",24);order_grid.add_theme_constant_override("v_separation",12);parent.add_child(order_grid);order_parent=order_grid
 for i in range(ids.size()):
  var row=HBoxContainer.new();row.custom_minimum_size.x=width;row.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;order_parent.add_child(row)
  if width>=300:
   var face=TextureRect.new();face.texture=preload("res://ui/equipment_art.gd").face(Catalog.player(ids[i],Vector3i.ZERO));face.custom_minimum_size=Vector2(76,58);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(face)
  text(row,"%d · %s" % [i+1,Catalog.player(ids[i],Vector3i.ZERO).name],18).size_flags_horizontal=Control.SIZE_EXPAND_FILL
  for step in [-1,1]:
   button(row,"↑" if step<0 else "↓",func():
    var next=ids.duplicate();var other=i+step;var id=next[i];next[i]=next[other];next[other]=id;changed.call(next),app,i+step<0 or i+step>=ids.size())
static func presets(hub, original: String = "", ids: Array = [], draft_name: String = "", message: String = ""):
 var body=load("res://ui/equipment_page.gd").page(hub,"squad")
 var tabs=HFlowContainer.new();body.add_child(tabs)
 button(tabs,"＋ 新編隊",func():presets(hub),hub.app)
 for title in hub.app.party.squad_presets:
  button(tabs,title,func():presets(hub,title,hub.app.party.squad_presets[title].duplicate(),title),hub.app,title==original)
 var name_input=LineEdit.new();name_input.name="PresetName";name_input.text=draft_name;name_input.placeholder_text="編隊名稱（最多 24 字）";name_input.max_length=24;name_input.custom_minimum_size=Vector2(480,42);name_input.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;body.add_child(name_input)
 text(body,"隊伍成員",22)
 members(body,ids,func(next):presets(hub,original,next,name_input.text),hub.app)
 var actions=HBoxContainer.new();body.add_child(actions)
 button(actions,"保存編隊",func():
  var title=name_input.text.strip_edges()
  var save=func():
   var failure=hub.app.party.save_preset(title,ids,original)
   presets(hub,title if failure.is_empty() else original,ids,title,"已保存。" if failure.is_empty() else failure)
  if title!=original and hub.app.party.squad_presets.has(title):
   if not original.is_empty():presets(hub,original,ids,title,"已有同名編隊，請使用其他名稱。")
   else:hub.app.confirm("覆寫「%s」的出戰名單？" % title,save)
  else:save.call(),hub.app,ids.is_empty() or not hub.app.party.error.is_empty())
 button(actions,"刪除編隊",func():hub.app.confirm("刪除「%s」？角色與裝備不受影響。" % original,func():
  var failure=hub.app.party.delete_preset(original)
  presets(hub,"",[],"","已刪除。" if failure.is_empty() else failure)),hub.app,original.is_empty() or not hub.app.party.error.is_empty())
 button(actions,"返回隊伍",func():party(hub),hub.app)
 text(body,message if hub.app.party.error.is_empty() else hub.app.party.error,16)
static func squad_presets(app,parent):
 var paper=PanelContainer.new();paper.add_theme_stylebox_override("panel",Chrome.surface(Color("ddd4c1"),Color("82755e80")));parent.add_child(paper)
 var section=VBoxContainer.new();section.name="SquadPresets";paper.add_child(section);Chrome.apply(section)
 text(section,"套用編隊預設",18)
 if app.party.squad_presets.is_empty():
  text(section,"可在城鎮「隊伍 → 編隊預設」保存名單。",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  return
 var titles=app.party.squad_presets.keys();var selected=str(app.get_meta("preset_title",""))
 var picker=OptionButton.new();picker.name="SquadPresetPicker";picker.add_item("選擇預設…");section.add_child(picker)
 for title in titles:picker.add_item(title)
 picker.select(titles.find(selected)+1)
 picker.item_selected.connect(func(index):
  if index==0:app.remove_meta("preset_title");app.remove_meta("preset_draft")
  else:
   app.set_meta("preset_title",titles[index-1]);app.set_meta("preset_draft",app.party.squad_presets[titles[index-1]].duplicate())
  load("res://ui/mission_ui.gd").render(app))
 if selected.is_empty():return
 var draft=app.get_meta("preset_draft",[])
 var errors=Prep.preset_errors(app.squad_config,draft)
 text(section,"預覽名單 · 尚未套用",16)
 members(section,draft,func(next):app.set_meta("preset_draft",next);load("res://ui/mission_ui.gd").render(app),app,210)
 var note=text(section,"符合本關限制。" if errors.is_empty() else "\n".join(errors),14);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var apply=button(section,"套用至本關",func():
  if not Prep.preset_errors(app.squad_config,draft).is_empty():return
  app.sortie.presets_open=false
  app.squad_ids=draft.duplicate();app.remove_meta("preset_title");app.remove_meta("preset_draft")
  load("res://ui/mission_ui.gd").render(app),app,not errors.is_empty())
 apply.name="ApplySquadPreset"
 text(section,"調整只影響本次出戰，不覆寫已保存預設。",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
