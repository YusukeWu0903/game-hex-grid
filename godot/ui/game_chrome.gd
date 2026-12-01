extends RefCounted
const Juice = preload("res://addons/theme_assist/src/core/ta_juice.gd")
const Art=preload("res://ui/openwork_art.gd")
static func surface(color: Color, border: Color = Color.TRANSPARENT, line: bool = false) -> StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=color;s.border_color=border
 if line:s.border_width_bottom=2
 elif border.a>0:s.set_border_width_all(1)
 s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=8;s.content_margin_bottom=8
 return s
static func hud_surface() -> StyleBoxFlat:
 return surface(Color("302d27e8"),Color("82755e80"))
static func apply(root: Control, light: bool = true) -> void:
 var t=root.get_theme().duplicate() if root.get_theme()!=null else Theme.new()
 var font=FontVariation.new();font.base_font=load("res://assets/fonts/NotoSansTC.ttf")
 font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):500.0}
 var emphasis=FontVariation.new()
 emphasis.base_font=font.base_font
 emphasis.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700.0}
 t.set_font("font","Button",emphasis)
 t.set_type_variation("SectionHeading","Label")
 t.set_font("font","SectionHeading",emphasis)
 t.default_font=font;t.default_font_size=18
 var ink=Color("393631") if light else Color("e4dece")
 var muted=Color("827b6c") if light else Color("969184")
 var selection=Color("77836a38") if light else Color("78826666")
 var line=Color("7c816c")
 for kind in ["Label","Button","OptionButton","CheckBox","CheckButton","LineEdit","TextEdit","ItemList","PopupMenu","Tree","TabBar","TabContainer"]:
  for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_selected_color"]:t.set_color(state,kind,ink)
  t.set_color("font_disabled_color",kind,muted)
 for kind in ["Button","OptionButton","CheckBox","CheckButton"]:
  for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
   var s=surface(Color.TRANSPARENT)
   if state in ["hover","pressed","hover_pressed"]:s=surface(selection,line,state!="hover")
   if state=="focus":s=surface(Color.TRANSPARENT,line)
   t.set_stylebox(state,kind,s)
 t.set_stylebox("panel","PanelContainer",surface(Color(0.31,0.29,0.24,0.06)) if light else hud_surface())
 for kind in ["LineEdit","TextEdit","ItemList","Tree"]:
  for state in ["normal","panel","read_only"]:t.set_stylebox(state,kind,surface(Color("39363112") if light else Color("161914b0"),Color("827b6c60")))
  t.set_stylebox("focus",kind,surface(Color.TRANSPARENT,line))
  t.set_stylebox("selected",kind,surface(selection,line,true));t.set_stylebox("selected_focus",kind,surface(selection,line,true))
  t.set_color("caret_color",kind,ink);t.set_color("font_placeholder_color",kind,muted)
 for kind in ["TabBar","TabContainer"]:
  for state in ["tab_selected","tab_unselected","tab_hovered","tab_disabled"]:t.set_stylebox(state,kind,surface(selection if state=="tab_selected" else Color.TRANSPARENT,line if state=="tab_selected" else Color.TRANSPARENT,true))
 for kind in ["HSeparator","VSeparator"]:
  var rule=StyleBoxLine.new();rule.color=Color("827b6c55");rule.thickness=1;rule.vertical=kind=="VSeparator";t.set_stylebox("separator",kind,rule)
 t.set_stylebox("panel","PopupMenu",surface(Color("e0d7c2") if light else Color("302d27"),Color("82755e")))
 t.set_stylebox("hover","PopupMenu",surface(selection))
 t.set_color("default_color","RichTextLabel",ink)
 t.set_font("normal_font","RichTextLabel",font);t.set_font("bold_font","RichTextLabel",emphasis)
 t.set_stylebox("panel","AcceptDialog",hud_surface())
 var window_border=hud_surface();window_border.expand_margin_top=28
 t.set_stylebox("embedded_border","Window",window_border);t.set_color("title_color","Window",Color("e4dece"))
 root.theme=t
 Juice.use_kit_sfx=false;Juice.hover_scale=1.015;Juice.press_scale=0.98
static func primary(button: Button):
 for state in ["normal","hover","pressed","disabled","focus"]:
  button.add_theme_stylebox_override(state,surface(Color("665849") if state!="disabled" else Color("8d8576"),Color("b4a481") if state=="focus" else Color.TRANSPARENT))
 for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:button.add_theme_color_override(state,Color("f1ede2"))
static func bind(button: BaseButton, app) -> void:
 if button is Button and button.text in ["保存編隊","確認出戰並部署","開始戰鬥","接受任務","出發","回溯到選定回合","確認結算，觀看結尾","重試保存結算"]:primary(button)
 Juice.reduced_motion=app.reduced_motion if app!=null else false
 Juice.bind_hover(button)
 if app!=null:button.pressed.connect(func():app.audio.play("click"))
static func icon_button(icon: String, title: String, callback: Callable, app, size_value: int = 68) -> Button:
 var button=Button.new();button.custom_minimum_size=Vector2(size_value,size_value)
 button.icon=load("res://assets/ui/commands/"+icon+".svg");button.expand_icon=true;button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
 button.add_theme_constant_override("icon_max_width",int(size_value*0.48));button.tooltip_text=title;button.accessibility_name=title
 primary(button);button.pressed.connect(callback);bind(button,app);return button
static func illustration_button(id: String, title: String, callback: Callable, app) -> Button:
 var b=Button.new();b.custom_minimum_size=Vector2(160,122);b.tooltip_text=title;b.accessibility_name=title
 for state in ["normal","hover","pressed","disabled"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 var backing=Panel.new();backing.name="IllustrationBacking";backing.add_theme_stylebox_override("panel",hud_surface())
 backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);backing.offset_left=8;backing.offset_right=-8;backing.offset_top=32;backing.offset_bottom=0;backing.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(backing)
 b.mouse_entered.connect(func():backing.modulate=Color(1.12,1.12,1.08));b.mouse_exited.connect(func():backing.modulate=Color.WHITE)
 var picture=TextureRect.new();picture.texture=Art.texture(id);picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);picture.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(picture)
 b.pressed.connect(callback);bind(b,app);return b
