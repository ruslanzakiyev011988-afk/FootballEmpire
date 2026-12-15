extends Control

const CLUB_SCENE_PATHS := [
	"res://scenes/ClubView.tscn",
	"res://Scenes/ClubView.tscn",
	"res://ClubView.tscn"
]
const MENU_SCENE_PATHS := [
	"res://scenes/MainMenu.tscn",
	"res://Scenes/MainMenu.tscn",
	"res://MainMenu.tscn"
]
const BG_IMAGE_PATHS := [
	"res://assets/bg_stadium.png",
	"res://assets/bg_stadium.jpg",
	"res://assets/bg_stadium.webp"
]

var _root_vbox: VBoxContainer
var _title_label: Label
var _tactic_label: Label
var _events_text: RichTextLabel

var _tactic: String = "balanced"
var _last_score_text: String = "Выберите тактику и нажмите «СЫГРАТЬ МАТЧ»."

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("ensure_world_ready"):
		gs.ensure_world_ready(false)
	_build_match_ui()
	_refresh_match_header()

func _load_bg_texture() -> Texture2D:
	for p in BG_IMAGE_PATHS:
		var path_str := str(p)
		if ResourceLoader.exists(path_str):
			var res = ResourceLoader.load(path_str)
			if res is Texture2D:
				return res
	return null

func _make_card_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(16)
	return sb

func _build_match_ui() -> void:
	for child in get_children():
		child.visible = false

	var base_bg := ColorRect.new()
	base_bg.color = Color(0.05, 0.08, 0.12, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(base_bg)

	var bg_tex := _load_bg_texture()
	if bg_tex != null:
		var bg_view := TextureRect.new()
		bg_view.texture = bg_tex
		bg_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_view.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_view)

	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.07, 0.11, 0.72)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)

	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	_root_vbox.add_theme_constant_override("separation", 18)
	scroll.add_child(_root_vbox)

	var header_card := PanelContainer.new()
	header_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.09, 0.14, 0.22, 0.88), Color(0.95, 0.82, 0.36, 0.55)))
	_root_vbox.add_child(header_card)

	var header_box := VBoxContainer.new()
	header_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_box.add_theme_constant_override("separation", 8)
	header_card.add_child(header_box)

	_title_label = Label.new()
	_title_label.text = "МАТЧ"
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34, 1.0))
	_title_label.add_theme_font_size_override("font_size", 42)
	header_box.add_child(_title_label)

	_tactic_label = Label.new()
	_tactic_label.text = "Тактика: Баланс"
	_tactic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tactic_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tactic_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62, 1.0))
	_tactic_label.add_theme_font_size_override("font_size", 34)
	header_box.add_child(_tactic_label)

	var btn_flow := HFlowContainer.new()
	btn_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_flow.add_theme_constant_override("h_separation", 16)
	btn_flow.add_theme_constant_override("v_separation", 16)
	_root_vbox.add_child(btn_flow)

	btn_flow.add_child(_make_match_btn("СЫГРАТЬ МАТЧ", Callable(self, "_on_play_match"), Color(0.12, 0.48, 0.24, 0.94)))
	btn_flow.add_child(_make_match_btn("ТАКТИКА: АТАКА", Callable(self, "_on_tactic_attack"), Color(0.44, 0.20, 0.14, 0.92)))
	btn_flow.add_child(_make_match_btn("ТАКТИКА: БАЛАНС", Callable(self, "_on_tactic_balanced"), Color(0.16, 0.26, 0.42, 0.92)))
	btn_flow.add_child(_make_match_btn("ТАКТИКА: ОБОРОНА", Callable(self, "_on_tactic_defense"), Color(0.14, 0.32, 0.48, 0.92)))
	btn_flow.add_child(_make_match_btn("НАЗАД В КЛУБ", Callable(self, "_on_back_to_club"), Color(0.24, 0.22, 0.30, 0.92)))

	var ev_lbl := Label.new()
	ev_lbl.text = "ПРОТОКОЛ МАТЧА:"
	ev_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34, 1.0))
	ev_lbl.add_theme_font_size_override("font_size", 36)
	_root_vbox.add_child(ev_lbl)

	var ev_card := PanelContainer.new()
	ev_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.88), Color(0.35, 0.55, 0.75, 0.45)))
	_root_vbox.add_child(ev_card)

	_events_text = RichTextLabel.new()
	_events_text.bbcode_enabled = false
	_events_text.scroll_following = false
	_events_text.custom_minimum_size = Vector2(0, 480)
	_events_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_events_text.add_theme_font_size_override("normal_font_size", 32)
	_events_text.text = _last_score_text
	ev_card.add_child(_events_text)

func _make_match_btn(caption: String, cb: Callable, tint: Color) -> Button:
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = tint
	normal_sb.border_color = Color(0.96, 0.84, 0.38, 0.55)
	normal_sb.set_border_width_all(2)
	normal_sb.set_corner_radius_all(14)
	normal_sb.set_content_margin_all(14)

	var active_sb := normal_sb.duplicate()
	active_sb.bg_color = tint.lightened(0.14)
	active_sb.border_color = Color(1.0, 0.90, 0.45, 0.95)

	var btn := Button.new()
	btn.text = caption
	btn.disabled = false
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(320, 145)
	btn.add_theme_font_size_override("font_size", 36)
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", active_sb)
	btn.add_theme_stylebox_override("pressed", active_sb)
	btn.pressed.connect(cb)
	return btn

func _refresh_match_header() -> void:
	var gs := get_node_or_null("/root/GameState")
	var club_name := "Клуб"
	if gs != null and gs.has_method("get_active_club"):
		var c = gs.get_active_club()
		if c is Dictionary and not c.is_empty():
			club_name = str(c.get("name", club_name))
	_title_label.text = "МАТЧ — %s" % club_name
	var tac_ru := "Баланс"
	if _tactic == "attack":
		tac_ru = "Атака"
	elif _tactic == "defense":
		tac_ru = "Оборона"
	_tactic_label.text = "Тактика: %s" % tac_ru

func _on_tactic_attack() -> void:
	_tactic = "attack"
	_refresh_match_header()

func _on_tactic_balanced() -> void:
	_tactic = "balanced"
	_refresh_match_header()

func _on_tactic_defense() -> void:
	_tactic = "defense"
	_refresh_match_header()

func _on_play_match() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null or not gs.has_method("play_next_match"):
		_events_text.text = "Ошибка: GameState недоступен."
		return

	var rep: Dictionary = gs.play_next_match(true, _tactic)
	var h_name := str(rep.get("home_name", "Ваш клуб"))
	var a_name := str(rep.get("away_name", "Соперник"))
	var hg := int(rep.get("home_goals", 0))
	var ag := int(rep.get("away_goals", 0))

	var verdict := "НИЧЬЯ"
	if hg > ag:
		verdict = "ПОБЕДА!"
	elif hg < ag:
		verdict = "ПОРАЖЕНИЕ"

	var lines: PackedStringArray = []
	lines.append("ИТОГ: %s %d:%d %s (%s)" % [h_name, hg, ag, a_name, verdict])
	var evs: Array = rep.get("events", [])
	if evs.is_empty():
		lines.append("Голов не забито — равная борьба на поле.")
	else:
		for ev in evs:
			lines.append(str(ev))

	_last_score_text = "\n".join(lines)
	_events_text.text = _last_score_text
	_refresh_match_header()

func _on_back_to_club() -> void:
	for p in CLUB_SCENE_PATHS:
		var path_str := str(p)
		if ResourceLoader.exists(path_str):
			var err := get_tree().change_scene_to_file(path_str)
			if err == OK:
				return
	for m in MENU_SCENE_PATHS:
		var menu_str := str(m)
		if ResourceLoader.exists(menu_str):
			get_tree().change_scene_to_file(menu_str)
			return
