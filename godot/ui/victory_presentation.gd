extends VBoxContainer
const Art=preload("res://ui/openwork_art.gd")
const UI=preload("res://ui/equipment_page.gd")
const Catalog=preload("res://core/catalog.gd")
const Growth=preload("res://core/progression.gd")
var hud
var app
var stage=0
var tweens:Array[Tween]=[]
var completions:Array[Callable]=[]
var shine=0.0
func _ready():
 name="VictoryPresentation";size_flags_vertical=Control.SIZE_EXPAND_FILL
 app=hud.app;stage=mini(hud.victory_stage,1)
 show_stage()
func finish_animation():
 for tween in tweens:
  if tween.is_valid():tween.kill()
 tweens.clear()
 for callback in completions:callback.call()
 completions.clear()
func _exit_tree():
 for tween in tweens:
  if tween.is_valid():tween.kill()
func label(parent,value,points=22):
 var node=UI.text(parent,value,points);node.add_theme_color_override("font_color",Color("393631"));return node
func center(parent,value,points,color):
 var node=label(parent,value,points);node.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;node.add_theme_color_override("font_color",color);return node
func button(parent,title,callback,primary=false):
 return UI.button(parent,title,callback,false,primary)
func focus_button(node):
 if is_instance_valid(node) and node.is_inside_tree() and node.is_visible_in_tree():node.grab_focus()
func next_stage():
 finish_animation();stage=mini(stage+1,1);hud.victory_stage=stage;show_stage()
func show_stage():
 finish_animation()
 for child in get_children():remove_child(child);child.queue_free()
 add_theme_constant_override("separation",18)
 hud.sheet.add_theme_stylebox_override("panel",UI.flat(Color(0.08,0.10,0.09,0.94)) if stage==0 else Art.style("sheet"))
 var header=HBoxContainer.new();add_child(header)
 var title=label(header,["戰鬥勝利","戰鬥成果"][stage],28);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if stage==0:title.add_theme_color_override("font_color",Color("ddcfaa"))
 var steps=label(header,"%d / 2" % (stage+1),18)
 if stage==0:steps.add_theme_color_override("font_color",Color("ddcfaa"))
 if stage==0:
  var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(scroll)
  var body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",22);scroll.add_child(body);intro(body)
 else:
  var columns=HBoxContainer.new();columns.name="ResultColumns";columns.size_flags_vertical=Control.SIZE_EXPAND_FILL;columns.add_theme_constant_override("separation",32);add_child(columns)
  for side in ["GrowthColumn","LootColumn"]:
   var column=VBoxContainer.new();column.name=side;column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.size_flags_stretch_ratio=1.4 if side=="GrowthColumn" else 1.0;columns.add_child(column)
   label(column,"角色成長" if side=="GrowthColumn" else "戰利品",24);UI.line(column)
   var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;column.add_child(scroll)
   var body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",18);scroll.add_child(body)
   if side=="GrowthColumn":growth(body)
   else:rewards(body)
 var footer=HBoxContainer.new();footer.alignment=BoxContainer.ALIGNMENT_END;footer.add_theme_constant_override("separation",24);add_child(footer)
 var hint=label(footer,"滑鼠右鍵 · 查看戰鬥成果" if stage==0 else "滑鼠右鍵 · 完成數值動畫",16);hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if stage==0:hint.add_theme_color_override("font_color",Color("ddcfaa"))
 if stage==1:
  for source in app.sidebar.get_children():
   if source is Button and not source is OptionButton and source.text!="回溯到選定回合":
    var b=button(footer,source.text,func():
     if source.text=="重試保存結算":
      var failure=app.party.claim(app.battle)
      app.battle_ui()
      if not failure.is_empty():app.notice(failure)
      hud.open_result()
     else:
      hud.close_modal()
      if is_instance_valid(source):source.pressed.emit(),true)
    b.disabled=source.disabled or (not app.battle.settled and source.text!="重試保存結算");b.name="ResultContinue" if source.text!="重試保存結算" else "RetrySettlement"
    if not b.disabled:call_deferred("focus_button",b)
 if app.reduced_motion:finish_animation()
 queue_redraw()
func intro(body):
 var space=Control.new();space.custom_minimum_size.y=72;body.add_child(space)
 center(body,"—  戰 場 凱 旋  —",24,Color("b6ad91"))
 var hero=center(body,"VICTORY",100,Color("dfc98e"));hero.name="VictoryTitle"
 hero.add_theme_font_override("font",preload("res://addons/theme_assist/fonts/Barlow-Bold.ttf"))
 hero.add_theme_color_override("font_shadow_color",Color("57452b"));hero.add_theme_constant_override("shadow_offset_y",4)
 center(body,"戰 鬥 勝 利",42,Color("efe6d1"))
 center(body,app.level.name+"  ·  第 %d 回合完成" % app.battle.turn,22,Color("b6ad91"))
 hero.modulate.a=0;shine=0
 var done=func():hero.modulate.a=1;shine=0;queue_redraw()
 completions.append(done)
 var t=create_tween();tweens.append(t);t.tween_property(hero,"modulate:a",1.0,0.6)
 t.parallel().tween_method(func(v):shine=sin(v*PI);queue_redraw(),0.0,1.0,1.2)
func growth(body):
 var grid=GridContainer.new();grid.columns=1;grid.add_theme_constant_override("h_separation",30);grid.add_theme_constant_override("v_separation",14);body.add_child(grid)
 if app.battle.pending_exp.is_empty():label(body,"本場沒有角色經驗紀錄。")
 for id in app.battle.pending_exp:
  var unit=Catalog.player(id,Vector3i.ZERO)
  var outcome=app.battle.experience_results.get(id,{})
  var before=int(outcome.get("before",app.battle.progression.get(id,0)))
  var after=int(outcome.get("after",before))
  var row=HBoxContainer.new();row.custom_minimum_size=Vector2(400,135);row.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_theme_constant_override("separation",16);grid.add_child(row)
  var portrait=TextureRect.new();portrait.texture=Art.portrait(unit);portrait.custom_minimum_size=Vector2(80,110);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(portrait)
  var info=VBoxContainer.new();info.add_theme_constant_override("separation",3);info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(info)
  label(info,unit.name,22)
  var old_level=Growth.level_for(before);var new_level=Growth.level_for(after)
  var headline=label(info,"LEVEL UP  ·  Lv.%d → %d" % [old_level,new_level] if new_level>old_level else "Lv.%d · 未升級" % new_level,18)
  headline.name="Growth_"+id
  if new_level>old_level:headline.add_theme_color_override("font_color",Color("6a713f"))
  label(info,"+%d EXP" % int(outcome.get("gained",0)) if not outcome.is_empty() else "經驗尚未保存",16)
  var bar=ProgressBar.new();bar.custom_minimum_size.y=12;bar.show_percentage=false;bar.add_theme_stylebox_override("background",UI.flat(Color("c4bdac")));bar.add_theme_stylebox_override("fill",UI.flat(Color("77836a")));info.add_child(bar)
  var xp=label(info,"",14)
  var update=func(value):
   var total=int(value);var lv=Growth.level_for(total)
   bar.max_value=1 if lv==20 else Growth.threshold(lv+1)-Growth.threshold(lv)
   bar.value=bar.max_value if lv==20 else total-Growth.threshold(lv)
   xp.text=Growth.describe(total)
  update.call(before);completions.append(func():update.call(after))
  var t=create_tween();tweens.append(t);t.tween_method(update,float(before),float(after),1.8)
  if new_level>old_level:
   var old=unit.duplicate(true);Growth.apply(old,old_level);Growth.apply(unit,new_level)
   var values=[]
   for pair in [["max_hp","HP"],["max_mp","MP"],["attack_bonus","物攻"],["magic_bonus","魔攻"],["defense","物防"],["resistance","魔防"]]:
    values.append("%s +%d" % [pair[1],int(unit[pair[0]])-int(old[pair[0]])])
   var delta=label(info,"  ·  ".join(values.slice(0,3))+"\n"+"  ·  ".join(values.slice(3)),14);delta.name="StatGain_"+id
  UI.line(info)
func rewards(body):
 var saved=app.battle.settled
 label(body,"已存入行囊" if saved else "尚未保存，請先重試",18)
 if not saved:
  var error=label(body,app.current_notice,17);error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var count=0
 for group in [["戰場取得",app.battle.pending_loot],["首通獎勵",app.battle.campaign_reward]]:
  var positive=group[1].keys().filter(func(id):return int(group[1][id])>0)
  if positive.is_empty():continue
  label(body,group[0],24);UI.line(body)
  var grid=GridContainer.new();grid.columns=1;grid.add_theme_constant_override("h_separation",25);grid.add_theme_constant_override("v_separation",18);body.add_child(grid)
  for id in positive:
   count+=1
   var row=HBoxContainer.new();row.custom_minimum_size=Vector2(300,100);grid.add_child(row)
   var icon=TextureRect.new();icon.custom_minimum_size=Vector2(90,90);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   var gear=Catalog.data().equipment.get(id,{})
   icon.texture=preload("res://ui/equipment_art.gd").texture(id);icon.tooltip_text=Catalog.item_name(id);row.add_child(icon)
   var text=VBoxContainer.new();row.add_child(text)
   label(text,Catalog.item_name(id),22)
   label(text,"× %d" % int(group[1][id]),28)
   label(text,"已入庫" if saved else "待保存",15)
 if count==0:center(body,"本場沒有獲得戰利品",26,Color("736c5f"))
func _draw():
 if stage!=0:return
 var gold=Color(0.73,0.64,0.43,0.70)
 var middle=Vector2(size.x*0.5,size.y*0.40)
 for side in [-1,1]:
  for i in range(7):
   var base=middle+Vector2(side*(260+i*16),-20+pow(float(i-3),2)*3)
   draw_line(base,base+Vector2(side*18,-24),gold,2,true)
   draw_line(base,base+Vector2(side*25,-5),gold,2,true)
  draw_line(middle+Vector2(side*260,25),middle+Vector2(side*390,25),gold,1.5,true)
 if shine<=0:return
 var y=size.y*0.40
 for i in range(12):
  var alpha=shine*0.06*(1.0-float(i)/12)
  draw_line(Vector2(size.x*0.1,y-i*3),Vector2(size.x*0.9,y-i*3),Color(0.91,0.80,0.52,alpha),3)
