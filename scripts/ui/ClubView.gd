extends Control

const MATCH_SCENE_PATHS := [
	"res://scenes/MatchView.tscn",
	"res://Scenes/MatchView.tscn",
	"res://MatchView.tscn"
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
const AVATAR_IMAGE_PATHS := [
	"res://assets/app_icon.png",
	"res://assets/avatar.png",
	"res://icon.png"
]

var _root_vbox: VBoxContainer
var _avatar_rect: TextureRect
var _status_label: Label
var _fixture_label: Label
var _feedback_label: Label
var _squad_text: RichTextLabel
var _standings_text: RichTextLabel

var _league_flow: HFlowContainer
var _club_flow: HFlowContainer
var _market_panel: VBoxContainer
var _market_list_flow: HFlowContainer
var _custom_club_seq: int = 1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var gs := _gs()
	if gs != null and gs.has_method("ensure_world_ready"):
		gs.ensure_world_ready(false)
	_build_club_ui()
	if gs != null and gs.has_signal("state_changed") and not gs.state_changed.is_connected(_refresh_club_view):
		gs.state_changed.connect(_refresh_club_view)
	_rebuild_league_buttons()
	_rebuild_club_buttons()
	_rebuild_market_buttons()
	_refresh_club_view()

func _load_texture_from_paths(paths: Array) -> Texture2D:
	for p in paths:
		if ResourceLoader.exists(str(p)):
			var loaded = ResourceLoader.load(str(p))
			if loaded is Texture2D:
				return loaded
	return null

func _build_club_ui() -> void:
	for child in get_children():
		child.visible = false

	var base_bg := ColorRect.new()
	base_bg.color = Color(0.05, 0.08, 0.12, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(base_bg)

	var bg_tex := _load_texture_from_paths(BG_IMAGE_PATHS)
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

	var top_card := PanelContainer.new()
	top_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.10, 0.15, 0.23, 0.88), Color(0.95, 0.82, 0.36, 0.55)))
	_root_vbox.add_child(top_card)

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 18)
	top_card.add_child(top_row)

	var av_tex := _load_texture_from_paths(AVATAR_IMAGE_PATHS)
	_avatar_rect = TextureRect.new()
	_avatar_rect.texture = av_tex
	_avatar_rect.custom_minimum_size = Vector2(140, 140)
	_avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_row.add_child(_avatar_rect)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 8)
	top_row.add_child(info_col)

	_status_label = Label.new()
	_status_label.text = "Football Empire v0.2.0"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 38)
	info_col.add_child(_status_label)

	_fixture_label = Label.new()
	_fixture_label.text = "Следующий матч: —"
	_fixture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fixture_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fixture_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.45, 1.0))
	_fixture_label.add_theme_font_size_override("font_size", 32)
	info_col.add_child(_fixture_label)

	_feedback_label = Label.new()
	_feedback_label.text = "Версия 0.2.0 готова к работе"
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_label.add_theme_color_override("font_color", Color(0.42, 0.98, 0.58, 1.0))
	_feedback_label.add_theme_font_size_override("font_size", 32)
	_root_vbox.add_child(_feedback_label)

	_add_section_header("ДЕЙСТВИЯ")

	var act_flow := HFlowContainer.new()
	act_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_flow.add_theme_constant_override("h_separation", 16)
	act_flow.add_theme_constant_override("v_separation", 16)
	_root_vbox.add_child(act_flow)

	act_flow.add_child(_make_styled_btn("ТРАНСФЕРНЫЙ РЫНОК", Callable(self, "_on_toggle_market"), Color(0.14, 0.34, 0.54, 0.92)))
	act_flow.add_child(_make_styled_btn("АКАДЕМИЯ", Callable(self, "_on_academy"), Color(0.14, 0.42, 0.26, 0.92)))
	act_flow.add_child(_make_styled_btn("ТРЕНИРОВКА", Callable(self, "_on_train"), Color(0.22, 0.28, 0.44, 0.92)))
	act_flow.add_child(_make_styled_btn("СОЗДАТЬ КЛУБ", Callable(self, "_on_create_club"), Color(0.45, 0.32, 0.10, 0.92)))
	act_flow.add_child(_make_styled_btn("+7 ДНЕЙ", Callable(self, "_on_plus7"), Color(0.18, 0.24, 0.34, 0.92)))
	act_flow.add_child(_make_styled_btn("МАТЧ", Callable(self, "_on_match"), Color(0.12, 0.48, 0.24, 0.95)))
	act_flow.add_child(_make_styled_btn("СОХРАНИТЬ", Callable(self, "_on_save"), Color(0.16, 0.28, 0.46, 0.92)))
	act_flow.add_child(_make_styled_btn("В МЕНЮ", Callable(self, "_on_menu"), Color(0.28, 0.16, 0.18, 0.92)))

	_market_panel = VBoxContainer.new()
	_market_panel.visible = false
	_market_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_panel.add_theme_constant_override("separation", 14)
	_root_vbox.add_child(_market_panel)

	var m_card := PanelContainer.new()
	m_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.14, 0.22, 0.90), Color(0.45, 0.88, 1.0, 0.65)))
	_market_panel.add_child(m_card)

	var m_inner := VBoxContainer.new()
	m_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_inner.add_theme_constant_override("separation", 14)
	m_card.add_child(m_inner)

	var m_title := Label.new()
	m_title.text = "ТРАНСФЕРНЫЙ РЫНОК — НАЖМИТЕ НА ИГРОКА ДЛЯ ПОКУПКИ:"
	m_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0, 1.0))
	m_title.add_theme_font_size_override("font_size", 34)
	m_inner.add_child(m_title)

	m_inner.add_child(_make_styled_btn("ОБНОВИТЬ РЫНОК", Callable(self, "_on_refresh_market"), Color(0.16, 0.36, 0.56, 0.92)))

	_market_list_flow = HFlowContainer.new()
	_market_list_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_list_flow.add_theme_constant_override("h_separation", 14)
	_market_list_flow.add_theme_constant_override("v_separation", 14)
	m_inner.add_child(_market_list_flow)

	_add_section_header("ЛИГИ")

	_league_flow = HFlowContainer.new()
	_league_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_league_flow.add_theme_constant_override("h_separation", 16)
	_league_flow.add_theme_constant_override("v_separation", 16)
	_root_vbox.add_child(_league_flow)

	_add_section_header("КЛУБЫ ВЫБРАННОЙ ЛИГИ")

	_club_flow = HFlowContainer.new()
	_club_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_club_flow.add_theme_constant_override("h_separation", 16)
	_club_flow.add_theme_constant_override("v_separation", 16)
	_root_vbox.add_child(_club_flow)

	_add_section_header("СОСТАВ КОМАНДЫ")

	var sq_card := PanelContainer.new()
	sq_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sq_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.86), Color(0.35, 0.55, 0.75, 0.45)))
	_root_vbox.add_child(sq_card)

	_squad_text = RichTextLabel.new()
	_squad_text.bbcode_enabled = false
	_squad_text.scroll_following = false
	_squad_text.custom_minimum_size = Vector2(0, 440)
	_squad_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_text.add_theme_font_size_override("normal_font_size", 32)
	sq_card.add_child(_squad_text)

	_add_section_header("ТАБЛИЦА ЛИГИ")

	var st_card := PanelContainer.new()
	st_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.86), Color(0.95, 0.82, 0.36, 0.40)))
	_root_vbox.add_child(st_card)

	_standings_text = RichTextLabel.new()
	_standings_text.bbcode_enabled = false
	_standings_text.scroll_following = false
	_standings_text.custom_minimum_size = Vector2(0, 400)
	_standings_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_standings_text.add_theme_font_size_override("normal_font_size", 30)
	st_card.add_child(_standings_text)

func _make_card_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(16)
	return sb

func _add_section_header(title_text: String) -> void:
	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34, 1.0))
	lbl.add_theme_font_size_override("font_size", 36)
	_root_vbox.add_child(lbl)

func _make_styled_btn(caption: String, cb: Callable, tint: Color = Color(0.16, 0.22, 0.32, 0.90)) -> Button:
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

func _gs() -> Node:
	return get_node_or_null("/root/GameState")

func _rebuild_league_buttons() -> void:
	for ch in _league_flow.get_children():
		ch.queue_free()
	var gs := _gs()
	if gs == null or not gs.has_method("get_leagues"):
		return
	var cur_lid := str(gs.active_league_id) if "active_league_id" in gs else ""
	for lg in gs.get_leagues():
		if not (lg is Dictionary):
			continue
		var lid := str(lg.get("id", ""))
		var lname := str(lg.get("name", lid))
		var is_sel := lid == cur_lid
		var prefix := "[✓] " if is_sel else ""
		var tint := Color(0.15, 0.40, 0.25, 0.95) if is_sel else Color(0.14, 0.20, 0.30, 0.88)
		var btn := _make_styled_btn(prefix + lname, func():
			gs.select_league(lid)
			_feedback_label.text = "Лига: %s" % lname
			_rebuild_league_buttons()
			_rebuild_club_buttons()
			_rebuild_market_buttons()
			_refresh_club_view()
		, tint)
		_league_flow.add_child(btn)

func _rebuild_club_buttons() -> void:
	for ch in _club_flow.get_children():
		ch.queue_free()
	var gs := _gs()
	if gs == null or not gs.has_method("get_clubs_for_league"):
		return
	var cur_lid := str(gs.active_league_id) if "active_league_id" in gs else ""
	var cur_cid := str(gs.active_club_id) if "active_club_id" in gs else ""
	for cl in gs.get_clubs_for_league(cur_lid):
		if not (cl is Dictionary):
			continue
		var cid := str(cl.get("id", ""))
		var cname := str(cl.get("name", cid))
		var rep := int(cl.get("reputation", 70))
		var is_sel := cid == cur_cid
		var mark := "★ " if is_sel else ""
		var tint := Color(0.42, 0.30, 0.08, 0.95) if is_sel else Color(0.13, 0.19, 0.28, 0.88)
		var btn := _make_styled_btn("%s%s (Р%d)" % [mark, cname, rep], func():
			gs.select_club(cid)
			_feedback_label.text = "Клуб: %s" % cname
			_rebuild_club_buttons()
			_rebuild_market_buttons()
			_refresh_club_view()
		, tint)
		_club_flow.add_child(btn)

func _rebuild_market_buttons() -> void:
	if _market_list_flow == null:
		return
	for ch in _market_list_flow.get_children():
		ch.queue_free()
	var gs := _gs()
	if gs == null:
		return
	if ("transfer_market" in gs and gs.transfer_market is Array and gs.transfer_market.is_empty()) and gs.has_method("refresh_transfer_market"):
		gs.refresh_transfer_market()
	if not ("transfer_market" in gs) or not (gs.transfer_market is Array):
		return
	for item in gs.transfer_market:
		if not (item is Dictionary):
			continue
		var mid := str(item.get("id", ""))
		var pname := str(item.get("full_name", "Игрок"))
		var pos := str(item.get("position", "CM"))
		var age := int(item.get("age", 22))
		var ovr := int(item.get("overall", 70))
		var pot := int(item.get("potential", 80))
		var val := int(item.get("value", 1000000))
		var btn := _make_styled_btn(
			"%s (%s, %d л.)\nOVR %d / Пот %d | $%d" % [pname, pos, age, ovr, pot, val],
			func():
				var res: Dictionary = gs.buy_market_player(mid)
				_feedback_label.text = str(res.get("message", ""))
				_rebuild_market_buttons()
				_refresh_club_view()
		, Color(0.12, 0.28, 0.44, 0.92))
		_market_list_flow.add_child(btn)

func _on_toggle_market() -> void:
	_market_panel.visible = not _market_panel.visible
	if _market_panel.visible:
		_rebuild_market_buttons()
		_feedback_label.text = "Трансферный рынок открыт."
	else:
		_feedback_label.text = "Трансферный рынок скрыт."

func _on_refresh_market() -> void:
	var gs := _gs()
	if gs != null and gs.has_method("refresh_transfer_market"):
		gs.refresh_transfer_market()
	_rebuild_market_buttons()
	_feedback_label.text = "Трансферный рынок обновлён."

func _on_academy() -> void:
	var gs := _gs()
	if gs != null and gs.has_method("recruit_academy_player"):
		var res: Dictionary = gs.recruit_academy_player()
		_feedback_label.text = str(res.get("message", ""))
		_refresh_club_view()

func _on_train() -> void:
	var gs := _gs()
	if gs != null and gs.has_method("run_club_training"):
		var res: Dictionary = gs.run_club_training()
		_feedback_label.text = str(res.get("message", ""))
		_refresh_club_view()

func _on_create_club() -> void:
	var gs := _gs()
	if gs == null or not gs.has_method("create_and_select_custom_club"):
		return
	var lid := str(gs.active_league_id) if "active_league_id" in gs else "eng_1"
	var cname := "Empire Club #%d" % _custom_club_seq
	_custom_club_seq += 1
	gs.create_and_select_custom_club(
		cname,
		"world",
		lid,
		"Столица",
		"%s Арена" % cname,
		25000000,
		76,
		100.0
	)
	_feedback_label.text = "Создан и выбран клуб: %s" % cname
	_rebuild_club_buttons()
	_rebuild_market_buttons()
	_refresh_club_view()

func _on_plus7() -> void:
	var gs := _gs()
	if gs != null and gs.has_method("advance_days"):
		gs.advance_days(7)
		_feedback_label.text = "+7 дней: Неделя %d, Год %d" % [int(gs.season_week), int(gs.current_year)]
		_refresh_club_view()

func _on_match() -> void:
	for p in MATCH_SCENE_PATHS:
		if ResourceLoader.exists(p):
			var err := get_tree().change_scene_to_file(p)
			if err == OK:
				return
	var gs := _gs()
	if gs != null and gs.has_method("play_next_match"):
		var rep: Dictionary = gs.play_next_match(false, "balanced")
		_feedback_label.text = "Матч: %d:%d против %s" % [
			int(rep.get("home_goals", 0)),
			int(rep.get("away_goals", 0)),
			str(rep.get("opponent", "Соперник"))
		]
		_rebuild_club_buttons()
		_refresh_club_view()

func _on_save() -> void:
	var gs := _gs()
	var ss := get_node_or_null("/root/SaveSystem")
	if gs != null and ss != null and ss.has_method("save_game"):
		var ok: bool = ss.save_game(gs)
		_feedback_label.text = "Сохранено (v%s)." % gs.GAME_VERSION if ok else "Ошибка сохранения."

func _on_menu() -> void:
	for m in MENU_SCENE_PATHS:
		if ResourceLoader.exists(m):
			get_tree().change_scene_to_file(m)
			return

func _refresh_club_view() -> void:
	var gs := _gs()
	if gs == null:
		return
	if gs.has_method("ensure_world_ready"):
		gs.ensure_world_ready(false)
	var club = gs.get_active_club() if gs.has_method("get_active_club") else {}
	if not (club is Dictionary) or club.is_empty():
		return

	var cid := str(club.get("id", ""))
	var cname := str(club.get("name", "Клуб"))
	var lname := str(club.get("league_name", str(club.get("league_id", ""))))
	var lid := str(club.get("league_id", str(gs.active_league_id)))
	var budget := int(club.get("budget", 0))
	var pts := int(club.get("points", 0))
	var w := int(club.get("won", 0))
	var d := int(club.get("drawn", 0))
	var l := int(club.get("lost", 0))

	_status_label.text = "v%s | %s (%s)\nГод %d, Нед. %d | Бюджет: $%d | Очки: %d (%dВ-%dН-%dП)" % [
		str(gs.GAME_VERSION), cname, lname, int(gs.current_year), int(gs.season_week), budget, pts, w, d, l
	]

	var sched := get_node_or_null("/root/ScheduleSystem")
	var opp_name := "Соперник"
	if sched != null and sched.has_method("get_next_fixture_for_club"):
		var fx: Dictionary = sched.get_next_fixture_for_club(cid)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var opp_id := aid if hid == cid else hid
			if opp_id in gs.clubs and gs.clubs[opp_id] is Dictionary:
				opp_name = str(gs.clubs[opp_id].get("name", opp_id))

	var last_txt := ""
	if "last_match_report" in gs and gs.last_match_report is Dictionary and not gs.last_match_report.is_empty():
		last_txt = " | Посл.: %d:%d (%s)" % [
			int(gs.last_match_report.get("home_goals", 0)),
			int(gs.last_match_report.get("away_goals", 0)),
			str(gs.last_match_report.get("opponent", ""))
		]
	_fixture_label.text = "Следующий соперник: %s%s" % [opp_name, last_txt]

	var roster: Array = gs.get_club_players(cid, true) if gs.has_method("get_club_players") else []
	var r_lines: PackedStringArray = []
	for p in roster:
		if p is Dictionary:
			var tag := " [Акад.]" if bool(p.get("is_academy", false)) else ""
			r_lines.append("%s | %s | %d л. | OVR %d (Пот %d) | $%d/нед%s" % [
				str(p.get("full_name", "Игрок")),
				str(p.get("position", "CM")),
				int(p.get("age", 20)),
				int(p.get("overall", 60)),
				int(p.get("potential", 75)),
				int(p.get("wage", 0)),
				tag
			])
	_squad_text.text = "\n".join(r_lines)

	var l_clubs: Array = gs.get_clubs_for_league(lid) if gs.has_method("get_clubs_for_league") else []
	var t_lines: PackedStringArray = []
	for i in range(l_clubs.size()):
		var tc = l_clubs[i]
		if tc is Dictionary:
			t_lines.append("%d. %s — %d очк. (%dВ-%dН-%dП, %d:%d)" % [
				i + 1,
				str(tc.get("name", "Клуб")),
				int(tc.get("points", 0)),
				int(tc.get("won", 0)),
				int(tc.get("drawn", 0)),
				int(tc.get("lost", 0)),
				int(tc.get("goals_for", 0)),
				int(tc.get("goals_against", 0))
			])
	_standings_text.text = "\n".join(t_lines)
