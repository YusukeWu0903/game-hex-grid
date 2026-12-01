extends RefCounted
const Backplate = preload("res://ui/portrait_backplate.gd")
const Art=preload("res://ui/openwork_art.gd")
const Catalog=preload("res://core/catalog.gd")
const Prep=preload("res://core/preparation.gd")
const Progression=preload("res://core/progression.gd")
const Slots={"weapon":"武器","armor":"防具","accessory":"飾品"}
static func flat(color: Color, line: bool = false) -> StyleBoxFlat:
 var style=StyleBoxFlat.new();style.bg_color=color
 style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=3;style.content_margin_bottom=3
 if line:style.border_width_bottom=2;style.border_color=Color("777d6c")
 return style
static func style_button(b: Button, selected: bool = false, primary: bool = false):
 for state in ["normal","hover","pressed","disabled","focus"]:
  var color=Color.TRANSPARENT
  if primary:color=Color("655647") if state!="disabled" else Color("a39b8e")
  elif state=="hover" or state=="pressed" or selected:color=Color(0.40,0.45,0.37,0.15)
  var style=flat(color,selected)
  if state=="focus":
   style.bg_color=Color.TRANSPARENT;style.set_border_width_all(1);style.border_color=Color("777d6c")
  b.add_theme_stylebox_override(state,style)
 for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(state,Color("f1ede2") if primary else Color("393631"))
 b.add_theme_color_override("font_disabled_color",Color("6e685f"))
static func button(parent, title: String, callback: Callable, selected: bool = false, primary: bool = false) -> Button:
 var b=Button.new();b.text=title;b.custom_minimum_size.y=36;b.pressed.connect(callback);style_button(b,selected,primary);parent.add_child(b);return b
static func text(parent, value: String, size_value: int = 18) -> Label:
 var label=Label.new();label.text=value;label.theme_type_variation="SectionHeading" if size_value>=22 else "Label";label.add_theme_font_size_override("font_size",size_value);parent.add_child(label);return label
static func line(parent):
 var separator=HSeparator.new();var s=StyleBoxLine.new();s.color=Color(0.35,0.34,0.29,0.25);s.thickness=1;separator.add_theme_stylebox_override("separator",s);parent.add_child(separator)
static func page(hub, active: String) -> VBoxContainer:
 var body=hub.show_sheet("隊伍整備")
 hub.use_equipment_viewport()
 hub.modal_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var parchment=StyleBoxTexture.new()
 parchment.texture=Backplate.PREPARATION
 parchment.region_rect=Rect2(0,181,1672,760)
 hub.modal_sheet.add_theme_stylebox_override("panel",parchment)
 var old_header=hub.modal_body.get_child(0)
 hub.modal_body.remove_child(old_header)
 old_header.queue_free()
 var band=Control.new()
 hub.modal_body.add_child(band)
 hub.modal_body.move_child(band,0)
 var plate=backdrop_strip(band,Rect2(0,0,1672,62))
 plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 preparation_header(hub,band,hub.modal_body,active,true)
 var scroll=body.get_parent()
 var margin=MarginContainer.new();margin.size_flags_vertical=Control.SIZE_EXPAND_FILL
 # The painted tent and flag scale with the sheet; keep both pages on the clear paper.
 var fit_paper=func():
  var paper_scale=margin.size.x/parchment.region_rect.size.x
  margin.add_theme_constant_override("margin_left",ceili(170*paper_scale)+20)
  margin.add_theme_constant_override("margin_right",ceili(116*paper_scale)+16)
 margin.resized.connect(fit_paper)
 fit_paper.call_deferred()
 margin.add_theme_constant_override("margin_bottom",20)
 hub.modal_body.add_child(margin);scroll.reparent(margin)
 return body
static func placed_text(parent, value: String, rect: Rect2, font_size: int=20) -> Label:
 var l=text(parent,value,font_size);l.position=rect.position;l.size=rect.size;l.add_theme_color_override("font_outline_color",Color("ded5c2"));l.add_theme_constant_override("outline_size",2);return l
static func light_text(label: Label):
 label.add_theme_color_override("font_color",Color("eee4cb"))
 label.add_theme_color_override("font_outline_color",Color("30291f"))
static func light_button(b: Button):
 for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(state,Color("eee4cb"))
static func preparation_header(hub, parent: Control, viewport_area: Control, active: String, reserve_height: bool):
 var header=Control.new()
 header.name="PreparationHeader"
 header.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(header)
 var title=placed_text(header,"隊伍整備",Rect2(60,2,210,44),32)
 light_text(title)
 var tabs=HBoxContainer.new()
 tabs.position=Vector2(292,3)
 tabs.add_theme_constant_override("separation",30)
 header.add_child(tabs)
 var status=button(tabs,"角色",func():load("res://ui/character_status.gd").open_preparation(hub),active=="status")
 var equipment=button(tabs,"裝備",func():show(hub),active=="equipment")
 var bag=button(tabs,"行囊",func():load("res://ui/preparation_panels.gd").bag(hub),active=="bag")
 var squad=button(tabs,"編隊",func():load("res://ui/preparation_panels.gd").presets(hub),active=="squad")
 for tab in [status,equipment,bag,squad]:
  tab.custom_minimum_size=Vector2(72,36)
  tab.add_theme_font_size_override("font_size",20)
  light_button(tab)
 var close=button(header,"×",hub.close_sheet)
 close.name="ClosePreparation"
 light_button(close)
 close.grab_focus()
 var fit=func():
  var zoom=minf(viewport_area.size.x/1280.0,viewport_area.size.y/720.0)
  if zoom<=0:return
  header.scale=Vector2.ONE*zoom
  header.position=Vector2((viewport_area.size.x-1280*zoom)/2,0)
  close.position=Vector2((viewport_area.size.x-header.position.x)/zoom-60,4)
  if reserve_height: parent.custom_minimum_size.y=ceilf(48*zoom)
 viewport_area.resized.connect(fit)
 header.tree_exiting.connect(func():viewport_area.resized.disconnect(fit),CONNECT_ONE_SHOT)
 fit.call_deferred()

static func show(hub, candidate: Variant = null, message: String = "", slot: String = "all", page_index: int = 0):
 var app=hub.app;var id=app.party_selected
 var original=app.party.loadouts.get(id,{}).duplicate()
 var draft=original.duplicate() if candidate==null else candidate.duplicate()
 var data=Prep.preview(app.party,id,draft)
 var changed=draft!=original
 var layout=actor_canvas(hub,"equipment",func():show(hub))
 var frame=layout.frame
 var stage=layout.stage
 var canvas=layout.canvas
 for key in Slots:
  var item_id=str(draft.get(key,""))
  var pos={"weapon":Vector2(105,155),"armor":Vector2(538,78),"accessory":Vector2(538,309)}[key]
  placed_text(stage,Slots[key],Rect2(pos-Vector2(0,28),Vector2(142,28)),23)
  var b=preload("res://ui/equipment_art.gd").tile(stage,item_id,"未裝備" if item_id.is_empty() else Catalog.item_name(item_id),func():show(hub,draft,"",key),key==slot,Vector2(142,152))
  b.position=pos;b.name="Gear_"+key
  if not item_id.is_empty():b.tooltip_text=Prep.description(item_id)
 light_text(placed_text(stage,data.current.name,Rect2(30,450,220,40),30))
 light_text(placed_text(stage,Catalog.data().jobs[data.current.job].name+" · Lv.%d" % data.current.level,Rect2(30,493,240,28),20))
 light_text(placed_text(stage,"HP %d  MP %d\n物防 %d  魔防 %d" % [data.current.max_hp,data.current.max_mp,data.current.defense,data.current.resistance],Rect2(30,518,240,60),18))
 var divider=VSeparator.new();divider.position=Vector2(719,145);divider.size.y=580;canvas.add_child(divider)
 placed_text(canvas,"閒置裝備",Rect2(742,144,250,36),28)
 var filters=HBoxContainer.new();filters.position=Vector2(960,148);filters.add_theme_constant_override("separation",8);canvas.add_child(filters)
 for key in ["all","weapon","armor","accessory"]:
  var b=button(filters,"全部" if key=="all" else Slots[key],func():show(hub,draft,"",key),slot==key);b.name="EquipmentFilter_"+key
 var scroll=ScrollContainer.new();scroll.name="SpareEquipment";scroll.position=Vector2(752,194);scroll.size=Vector2(518,343);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;canvas.add_child(scroll)
 var grid=GridContainer.new();grid.columns=3;grid.add_theme_constant_override("h_separation",24);grid.add_theme_constant_override("v_separation",12);scroll.add_child(grid)
 var total=0
 var entries={}
 for item_id in Catalog.data().equipment:
  var item=Catalog.data().equipment[item_id]
  if not item.jobs.has(data.current.job):continue
  if slot!="all" and item.slot!=slot:continue
  var amount=Prep.available(app.party,item_id)
  # Preview reserves a candidate and returns the old item without changing inventory.
  if changed:
   amount+=original.values().count(item_id)-draft.values().count(item_id)
  entries[item_id]=maxi(0,amount);total+=maxi(0,amount)
 var current_page=clampi(page_index,0,maxi(0,ceili(float(total)/6.0)-1))
 var skipped=0
 for item_id in entries:
  var item=Catalog.data().equipment[item_id]
  var first=maxi(0,current_page*6-skipped)
  var last=mini(int(entries[item_id]),current_page*6+6-skipped)
  for copy in range(first,maxi(first,last)):
   var b=preload("res://ui/equipment_art.gd").tile(grid,item_id,Catalog.item_name(item_id),func():
    var next=draft.duplicate();next[item.slot]=item_id;show(hub,next,"",slot,current_page),false,Vector2(150,154))
   b.name="Candidate_"+item_id+("" if copy==0 else "_"+str(copy));b.set_meta("item_id",item_id)
   b.disabled=not app.party.error.is_empty()
   if b.disabled:b.modulate=Color(.48,.48,.48,1)
   b.tooltip_text=Prep.description(item_id)
  skipped+=int(entries[item_id])
 if total>6:
  var pages=HBoxContainer.new();pages.position=Vector2(1050,540);canvas.add_child(pages)
  var prev=button(pages,"‹",func():show(hub,draft,"",slot,current_page-1));prev.name="PreviousEquipmentPage";prev.disabled=current_page==0
  text(pages,"%d / %d" % [current_page+1,ceili(float(total)/6.0)],18)
  var next=button(pages,"›",func():show(hub,draft,"",slot,current_page+1));next.name="NextEquipmentPage";next.disabled=(current_page+1)*6>=total
 if total==0:placed_text(grid,"目前沒有可裝備的閒置裝備",Rect2(0,0,400,60),22)
 if slot!="all" and draft.has(slot):
  var remove=button(canvas,"卸下"+Slots[slot],func():var next=draft.duplicate();next.erase(slot);show(hub,next,"",slot))
  remove.name="Candidate_none";remove.position=Vector2(748,543)
 var comparison=ScrollContainer.new();comparison.position=Vector2(748,580);comparison.size=Vector2(495,72);comparison.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;canvas.add_child(comparison)
 var stats=VBoxContainer.new();stats.name="ComparisonTable";stats.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stats.add_theme_constant_override("separation",4);comparison.add_child(stats)
 if changed:
  var names=[]
  for key in Slots:
   if original.get(key,"")!=draft.get(key,""):
    names.append((Catalog.item_name(original[key]) if original.has(key) else "未裝備")+" → "+(Catalog.item_name(draft[key]) if draft.has(key) else "卸下"))
  text(stats," · ".join(names),20).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var diffs=[]
  for stat in Prep.STATS:
   var delta=int(data.candidate[stat])-int(data.current[stat])
   if delta!=0:diffs.append("%s  %d → %d (%+d)" % [Prep.STATS[stat],data.current[stat],data.candidate[stat],delta])
  text(stats,"   ·   ".join(diffs) if not diffs.is_empty() else "能力不變",18).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var note=text(stats,"\n".join(data.errors) if not data.errors.is_empty() else message,17);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var actions=HBoxContainer.new();actions.position=Vector2(915,653);actions.add_theme_constant_override("separation",20);canvas.add_child(actions)
 var apply=button(actions,"確認換裝",func():
  var failure=app.party.equip_loadout(id,draft)
  show(hub,draft if not failure.is_empty() else null,"換裝已保存。" if failure.is_empty() else failure,slot),false,true)
 skin_action(apply)
 apply.name="ApplyEquipment";apply.disabled=not changed or not data.errors.is_empty() or not app.party.error.is_empty()
 var cancel=button(actions,"取消換裝",func():show(hub,null,"",slot));cancel.name="CancelEquipment";cancel.visible=changed;skin_action(cancel)

 var fit_details=func():
  var zoom=minf(frame.size.x/1280.0,frame.size.y/720.0)
  if zoom<=0:return
  var space=frame.size/zoom-Vector2(1280,720)
  actions.position.y=653+space.y
  comparison.position.y=580+space.y
  divider.size.y=574+space.y
 frame.resized.connect(fit_details);fit_details.call_deferred()

static func actor_canvas(hub, active: String, on_select: Callable) -> Dictionary:
 var app=hub.app
 var id=app.party_selected
 hub.show_sheet("隊伍整備")
 hub.modal_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hub.modal_sheet.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
 hub.use_equipment_viewport()
 for child in hub.modal_body.get_children():
  hub.modal_body.remove_child(child);child.queue_free()
 var frame=Control.new();frame.size_flags_vertical=Control.SIZE_EXPAND_FILL;hub.modal_body.add_child(frame)
 var canvas=Control.new();canvas.name="EquipmentCanvas";canvas.size=Vector2(1280,720);frame.add_child(canvas)
 # Keep the landscape header and parchment edge-to-edge at any window aspect.
 var header_plate=backdrop_strip(frame,Rect2(0,0,1672,181))
 var paper_plate=backdrop_strip(frame,Rect2(0,181,1672,760))
 frame.move_child(canvas,-1)
 preparation_header(hub,frame,frame,active,false)
 var roster=HBoxContainer.new();roster.position=Vector2(146,52);roster.add_theme_constant_override("separation",5);canvas.add_child(roster)
 for actor in Catalog.roster():
  var b=button(roster,"",func():app.party_selected=actor.id;on_select.call(),actor.id==id)
  b.name="Actor_"+actor.id;b.custom_minimum_size=Vector2(129,80);b.tooltip_text=actor.name;b.accessibility_name=actor.name
  Backplate.place(b,Rect2(2,0,125,57),Backplate.roster_texture())
  preload("res://ui/equipment_art.gd").image(b,preload("res://ui/equipment_art.gd").face(Catalog.player(actor.id,Vector3i.ZERO)),Rect2(2,0,125,57))
  if actor.id==id:
   var selected_style=flat(Color("8c927c22"));selected_style.set_border_width_all(2);selected_style.border_color=Color("a2aa85");b.add_theme_stylebox_override("normal",selected_style)
  light_text(placed_text(b,actor.name,Rect2(0,54,129,25),18))
  b.get_child(-1).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 var stage=Control.new();stage.position=Vector2(0,138);stage.size=Vector2(718,582);stage.clip_contents=true;canvas.add_child(stage)
 var hero_rect=Rect2(85,0,570,582)
 var hero_texture=preload("res://ui/equipment_art.gd").character_art(id)
 if hero_texture==null:
  var source=load("res://assets/portraits/%s.png" % id)
  var texture=AtlasTexture.new();texture.atlas=source
  var bounds=source.get_image().get_used_rect();texture.region=Rect2(bounds.position,Vector2(bounds.size.x,bounds.size.y*.73))
  hero_texture=texture
 var picture=preload("res://ui/equipment_art.gd").image(stage,hero_texture,hero_rect);picture.name="EquipmentPortrait"
 var fit=func():
  var zoom=minf(frame.size.x/1280.0,frame.size.y/720.0)
  if zoom<=0:return
  var space=frame.size/zoom-Vector2(1280,720)
  canvas.scale=Vector2.ONE*zoom
  canvas.position=Vector2(space.x*zoom/2,0)
  header_plate.size=Vector2(frame.size.x,138*zoom)
  paper_plate.position.y=header_plate.size.y
  paper_plate.size=Vector2(frame.size.x,frame.size.y-header_plate.size.y)
  stage.position.y=138+space.y
 frame.resized.connect(fit);fit.call_deferred()
 return {"canvas":canvas,"stage":stage,"frame":frame}

static func backdrop_strip(frame: Control, region: Rect2) -> TextureRect:
 var source=AtlasTexture.new()
 source.atlas=Backplate.PREPARATION
 source.region=region
 source.filter_clip=true
 return Backplate.place(frame,Rect2(),source)

static func skin_action(control: Button):
 for state in ["normal","hover","pressed","disabled"]:
  var skin=StyleBoxTexture.new()
  skin.texture=preload("res://assets/ui/preparation/leather.png")
  for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:skin.set_texture_margin(side,8)
  if state=="disabled":skin.modulate_color=Color(.62,.62,.62)
  if state=="hover":skin.modulate_color=Color(1.14,1.14,1.14)
  control.add_theme_stylebox_override(state,skin)
 control.custom_minimum_size=Vector2(114,40)
 light_button(control)
