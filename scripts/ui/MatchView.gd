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

var _root_vbox: VBoxContainer
var _title_label: Label
var _tactic_label: Label
var _events_text: RichTextLabel

var _tactic: String = "balanced"
var _last_score_text: String = "Выберите тактику и нажмите «СЫГРАТЬ МАТЧ»."

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_match_ui()
	_refresh_match_header()

func _build_match_ui() -> void:
	for child in get_children():
		child.visible = false

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.09, 0.12, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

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

	_title_label = Label.new()
	_title_label.text = "МАТЧ"
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34, 1.0))
	_title_label.add_theme_font_size_override("font_size", 44)
	_root_vbox.add_child(_title_label)

	_tactic_label = Label.new()
	_tactic_label.text = "Тактика: Баланс"
	_tactic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tactic_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tactic_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62, 1.0))
	_tactic_label.add_theme_font_size_override("font_size", 36)
	_root_vbox.add_child(_tactic_label)

	var btn_flow := HFlowContainer.new()
	btn_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_flow.add_theme_constant_override("h_separation", 16)
	btn_flow.add_theme_constant_override("v_separation", 16)
	_root_vbox.add_child(btn_flow)

	btn_flow.add_child(_make_match_btn("СЫГРАТЬ МАТЧ", Callable(self, "_on_play_match")))
	btn_flow.add_child(_make_match_btn("ТАКТИКА: АТАКА", Callable(self, "_on_tactic_attack")))
	btn_flow.add_child(_make_match_btn("ТАКТИКА: БАЛАНС", Callable(self, "_on_tactic_balanced")))
	btn_flow.add_child(_make_match_btn("ТАКТИКА: ОБОРОНА", Callable(self, "_on_tactic_defense")))
	btn_flow.add_child(_make_match_btn("НАЗАД В КЛУБ", Callable(self, "_on_back_to_club")))

	var ev_lbl := Label.new()
	ev_lbl.text = "ПРОТОКОЛ МАТЧА:"
	ev_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_lbl.add_theme_font_size_override("font_size", 36)
	_root_vbox.add_child(ev_lbl)

	_events_text = RichTextLabel.new()
	_events_text.bbcode_enabled = false
	_events_text.scroll_following = false
	_events_text.custom_minimum_size = Vector2(0, 480)
	_events_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_events_text.add_theme_font_size_override("normal_font_size", 34)
	_events_text.text = _last_score_text
	_root_vbox.add_child(_events_text)

func _make_match_btn(caption: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.disabled = false
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(320, 145)
	btn.add_theme_font_size_override("font_size", 40)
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
		if ResourceLoader.exists(p):
			var err := get_tree().change_scene_to_file(p)
			if err == OK:
				return
	for m in MENU_SCENE_PATHS:
		if ResourceLoader.exists(m):
			get_tree().change_scene_to_file(m)
			return
