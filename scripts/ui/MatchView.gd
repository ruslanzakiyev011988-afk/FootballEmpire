extends Control

const CLUB_SCENE_PATH := "res://scenes/ClubView.tscn"
const MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

var _root_vbox: VBoxContainer
var _title_label: Label
var _tactic_label: Label
var _events_text: RichTextLabel

var _tactic: String = "balanced"
var _last_score_text: String = "Матч ещё не сыгран"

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
	ev_lbl.text = "ХОД И РЕЗУЛЬТАТ МАТЧА:"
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
	var club_name := "Ваш клуб"
	if gs != null and gs.has_method("get_active_club"):
		var c = gs.get_active_club()
		if c is Dictionary:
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
	var my_name := "Ваш клуб"
	var opp_name := "Соперник"
	var hg := 0
	var ag := 0

	if gs != null and gs.has_method("get_active_club"):
		var c = gs.get_active_club()
		if c is Dictionary:
			my_name = str(c.get("name", my_name))

	var bonus_atk := 0.004 if _tactic == "attack" else (-0.003 if _tactic == "defense" else 0.0)
	var bonus_def := -0.004 if _tactic == "attack" else (0.004 if _tactic == "defense" else 0.0)

	var log_lines: PackedStringArray = []
	for minute in range(1, 91):
		var p_home := clampf(0.015 + bonus_atk, 0.004, 0.055)
		var p_away := clampf(0.013 + bonus_def, 0.004, 0.055)
		var r := randf()
		if r < p_home:
			hg += 1
			log_lines.append("%d' — ГОЛ! %s забивает!" % [minute, my_name])
		elif r < p_home + p_away:
			ag += 1
			log_lines.append("%d' — ГОЛ! %s забивает." % [minute, opp_name])

	if gs != null and gs.has_method("get_active_club"):
		var club = gs.get_active_club()
		if club is Dictionary:
			opp_name = str(club.get("_last_opp_name", opp_name))
			club["played"] = int(club.get("played", 0)) + 1
			club["goals_for"] = int(club.get("goals_for", 0)) + hg
			club["goals_against"] = int(club.get("goals_against", 0)) + ag
			if hg > ag:
				club["won"] = int(club.get("won", 0)) + 1
				club["points"] = int(club.get("points", 0)) + 3
				club["budget"] = int(club.get("budget", 0)) + 300000
			elif hg < ag:
				club["lost"] = int(club.get("lost", 0)) + 1
				club["budget"] = int(club.get("budget", 0)) + 75000
			else:
				club["drawn"] = int(club.get("drawn", 0)) + 1
				club["points"] = int(club.get("points", 0)) + 1
				club["budget"] = int(club.get("budget", 0)) + 140000
		if "last_match_report" in gs and gs.last_match_report is Dictionary:
			gs.last_match_report = {
				"opponent": opp_name,
				"home_goals": hg,
				"away_goals": ag
			}
		if gs.has_method("advance_days"):
			gs.advance_days(7)
		if gs.has_signal("state_changed"):
			gs.emit_signal("state_changed")

	var verdict := "НИЧЬЯ"
	if hg > ag:
		verdict = "ПОБЕДА!"
	elif hg < ag:
		verdict = "ПОРАЖЕНИЕ"

	var header := "ИТОГ: %s %d:%d %s (%s)" % [my_name, hg, ag, opp_name, verdict]
	if log_lines.is_empty():
		log_lines.append("Моментов с голами не было — жёсткая борьба в центре поля.")
	log_lines.push_front(header)
	_last_score_text = "\n".join(log_lines)
	_events_text.text = _last_score_text

func _on_back_to_club() -> void:
	if ResourceLoader.exists(CLUB_SCENE_PATH):
		get_tree().change_scene_to_file(CLUB_SCENE_PATH)
	elif ResourceLoader.exists(MENU_SCENE_PATH):
		get_tree().change_scene_to_file(MENU_SCENE_PATH)
