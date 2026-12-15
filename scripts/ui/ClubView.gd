extends Control

const MATCH_SCENE_PATH := "res://scenes/MatchView.tscn"
const MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

var _status_label: Label
var _fixture_label: Label
var _squad_list: RichTextLabel
var _feedback_label: Label

var _league_bar: HFlowContainer
var _club_bar: HFlowContainer

var _plus7_btn: Button
var _match_btn: Button
var _save_btn: Button
var _menu_btn: Button
var _academy_btn: Button
var _train_btn: Button
var _transfer_btn: Button

func _ready() -> void:
	_bind_nodes()
	_ensure_selector_bars()
	_rebuild_league_buttons()
	_rebuild_club_buttons()
	_connect_signals()
	_apply_chunky_buttons()
	_refresh_view()

func _bind_nodes() -> void:
	_status_label = _find_label(["StatusLabel", "HeaderLabel", "TopLabel", "InfoLabel"])
	_fixture_label = _find_label(["FixtureLabel", "NextMatchLabel", "ScheduleLabel", "MatchInfoLabel"])
	_feedback_label = _find_label(["FeedbackLabel", "LogLabel", "MessageLabel", "ActionLabel"])

	_squad_list = _find_richtext(["SquadList", "PlayersList", "RosterText", "ClubList"])
	if _squad_list == null:
		var lbl := _find_label(["SquadLabel", "PlayersLabel", "ListLabel"])
		if lbl != null:
			_squad_list = RichTextLabel.new()
			_squad_list.bbcode_enabled = false
			_squad_list.scroll_following = false
			_squad_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_squad_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var parent := lbl.get_parent()
			if parent != null:
				parent.add_child(_squad_list)
				lbl.visible = false

	_plus7_btn = _find_button(["+7 дней", "plus7", "add_7", "next_week", "week"])
	_match_btn = _find_button(["матч", "play", "match"])
	_save_btn = _find_button(["сохранить", "save"])
	_menu_btn = _find_button(["в меню", "меню", "menu", "back"])
	_academy_btn = _find_button(["академ", "academy", "youth"])
	_train_btn = _find_button(["тренир", "train"])
	_transfer_btn = _find_button(["трансфер", "transfer", "sign", "рынок"])

	_ensure_action_buttons()

func _ensure_selector_bars() -> void:
	var host := _find_main_vbox()
	if host == null:
		host = self

	if _league_bar == null:
		var l_lbl := Label.new()
		l_lbl.text = "ВЫБЕРИ ЛИГУ:"
		l_lbl.add_theme_font_size_override("font_size", 28)
		host.add_child(l_lbl)
		host.move_child(l_lbl, 0)

		_league_bar = HFlowContainer.new()
		_league_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_league_bar.add_theme_constant_override("h_separation", 12)
		_league_bar.add_theme_constant_override("v_separation", 12)
		host.add_child(_league_bar)
		host.move_child(_league_bar, 1)

	if _club_bar == null:
		var c_lbl := Label.new()
		c_lbl.text = "КЛУБЫ ВЫБРАННОЙ ЛИГИ:"
		c_lbl.add_theme_font_size_override("font_size", 28)
		host.add_child(c_lbl)
		host.move_child(c_lbl, 2)

		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 260)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host.add_child(scroll)
		host.move_child(scroll, 3)

		_club_bar = HFlowContainer.new()
		_club_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_club_bar.add_theme_constant_override("h_separation", 12)
		_club_bar.add_theme_constant_override("v_separation", 12)
		scroll.add_child(_club_bar)

func _rebuild_league_buttons() -> void:
	if _league_bar == null:
		return
	for ch in _league_bar.get_children():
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
		var btn := Button.new()
		btn.text = ("[✓] " if lid == cur_lid else "") + lname
		btn.custom_minimum_size = Vector2(280, 96)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(func():
			gs.select_league(lid)
			_rebuild_league_buttons()
			_rebuild_club_buttons()
			_set_feedback("Лига: %s" % lname)
			_refresh_view()
		)
		_league_bar.add_child(btn)

func _rebuild_club_buttons() -> void:
	if _club_bar == null:
		return
	for ch in _club_bar.get_children():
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
		var rep := int(cl.get("reputation", 60))
		var btn := Button.new()
		btn.text = ("%s%s (Р%d)" % ["★ " if cid == cur_cid else "", cname, rep])
		btn.custom_minimum_size = Vector2(260, 96)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(func():
			gs.select_club(cid)
			_rebuild_club_buttons()
			_set_feedback("Выбран клуб: %s" % cname)
			_refresh_view()
		)
		_club_bar.add_child(btn)

func _ensure_action_buttons() -> void:
	var host := _find_button_container()
	if host == null:
		return

	if _academy_btn == null:
		_academy_btn = Button.new()
		_academy_btn.text = "Академия"
		host.add_child(_academy_btn)

	if _train_btn == null:
		_train_btn = Button.new()
		_train_btn.text = "Тренировка"
		host.add_child(_train_btn)

	if _transfer_btn == null:
		_transfer_btn = Button.new()
		_transfer_btn.text = "Трансфер"
		host.add_child(_transfer_btn)

func _apply_chunky_buttons() -> void:
	for child in find_children("*", "Button", true, false):
		if child is Button:
			var btn := child as Button
			btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 200.0), maxf(btn.custom_minimum_size.y, 110.0))
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var cur_sz := btn.get_theme_font_size("font_size")
			if cur_sz < 28:
				btn.add_theme_font_size_override("font_size", 30)

	if _status_label != null:
		_status_label.add_theme_font_size_override("font_size", 30)
	if _fixture_label != null:
		_fixture_label.add_theme_font_size_override("font_size", 28)
	if _feedback_label != null:
		_feedback_label.add_theme_font_size_override("font_size", 28)
	if _squad_list != null:
		_squad_list.add_theme_font_size_override("normal_font_size", 26)

func _connect_signals() -> void:
	var gs := _gs()
	if gs != null and gs.has_signal("state_changed") and not gs.state_changed.is_connected(_refresh_view):
		gs.state_changed.connect(_refresh_view)

	if _plus7_btn and not _plus7_btn.pressed.is_connected(_on_plus7_pressed):
		_plus7_btn.pressed.connect(_on_plus7_pressed)
	if _match_btn and not _match_btn.pressed.is_connected(_on_match_pressed):
		_match_btn.pressed.connect(_on_match_pressed)
	if _save_btn and not _save_btn.pressed.is_connected(_on_save_pressed):
		_save_btn.pressed.connect(_on_save_pressed)
	if _menu_btn and not _menu_btn.pressed.is_connected(_on_menu_pressed):
		_menu_btn.pressed.connect(_on_menu_pressed)
	if _academy_btn and not _academy_btn.pressed.is_connected(_on_academy_pressed):
		_academy_btn.pressed.connect(_on_academy_pressed)
	if _train_btn and not _train_btn.pressed.is_connected(_on_train_pressed):
		_train_btn.pressed.connect(_on_train_pressed)
	if _transfer_btn and not _transfer_btn.pressed.is_connected(_on_transfer_pressed):
		_transfer_btn.pressed.connect(_on_transfer_pressed)

func _on_plus7_pressed() -> void:
	var gs := _gs()
	if gs == null:
		return
	gs.advance_days(7)
	_set_feedback("Промотано +7 дней (неделя %d)." % int(gs.season_week))
	_refresh_view()

func _on_match_pressed() -> void:
	if ResourceLoader.exists(MATCH_SCENE_PATH):
		get_tree().change_scene_to_file(MATCH_SCENE_PATH)
		return
	var gs := _gs()
	if gs != null and gs.has_method("play_next_match"):
		var rep: Dictionary = gs.play_next_match(false)
		_set_feedback("Сыгран матч: %d:%d" % [int(rep.get("home_goals", 0)), int(rep.get("away_goals", 0))])
		_refresh_view()

func _on_save_pressed() -> void:
	var gs := _gs()
	var ss := get_node_or_null("/root/SaveSystem")
	if gs != null and ss != null and ss.has_method("save_game"):
		var ok: bool = ss.save_game(gs)
		_set_feedback("Карьера сохранена." if ok else "Ошибка сохранения.")
	else:
		_set_feedback("Система сохранений недоступна.")

func _on_menu_pressed() -> void:
	if ResourceLoader.exists(MENU_SCENE_PATH):
		get_tree().change_scene_to_file(MENU_SCENE_PATH)

func _on_academy_pressed() -> void:
	var gs := _gs()
	var club = _active_club(gs)
	if gs == null or club == null:
		return
	var lvl := maxi(1, _get_int(club, "academy_level", 1))
	var cost := 150000 * lvl
	var budget := _get_int(club, "budget", 0)
	if budget < cost:
		_set_feedback("Не хватает бюджета на академию ($%d)." % cost)
		return
	_set_int(club, "budget", budget - cost)
	var cid := _get_str(club, "id", "club_0")
	var pid := "acad_%s_%d_%d" % [cid, Time.get_ticks_msec(), randi() % 999]
	var ovr := clampi(54 + lvl * 4 + randi_range(-2, 5), 52, 80)
	var pot := clampi(ovr + lvl * 5 + randi_range(6, 16), ovr, 95)
	var p_name := "Юниор #%d" % (randi() % 900 + 100)
	var pos_list := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"]
	var pos := str(pos_list[randi() % pos_list.size()])
	if "players" in gs and gs.players is Dictionary:
		gs.players[pid] = {
			"id": pid,
			"full_name": p_name,
			"age": randi_range(16, 19),
			"position": pos,
			"overall": ovr,
			"potential": pot,
			"wage": 1500 * lvl,
			"club_id": cid,
			"is_academy": true,
			"retired": false
		}
	_set_feedback("Академия: новый игрок %s (%s, OVR %d, Пот %d)!" % [p_name, pos, ovr, pot])
	_refresh_view()

func _on_train_pressed() -> void:
	var gs := _gs()
	var club = _active_club(gs)
	if gs == null or club == null:
		return
	var lvl := maxi(1, _get_int(club, "training_level", 1))
	var cost := 120000 * lvl
	var budget := _get_int(club, "budget", 0)
	if budget < cost:
		_set_feedback("Не хватает бюджета на тренировку ($%d)." % cost)
		return
	_set_int(club, "budget", budget - cost)
	var cid := _get_str(club, "id", "")
	var up_cnt := 0
	if "players" in gs and gs.players is Dictionary:
		for k in gs.players.keys():
			var p = gs.players[k]
			if p != null and _get_str(p, "club_id", "") == cid and not _get_bool(p, "retired", false):
				var ovr := _get_int(p, "overall", 60)
				var pot := _get_int(p, "potential", 80)
				if ovr < pot and randf() < 0.45:
					_set_int(p, "overall", ovr + 1)
					up_cnt += 1
	_set_feedback("Тренировка прошла! Рост рейтинга у %d игроков." % up_cnt)
	_refresh_view()

func _on_transfer_pressed() -> void:
	var gs := _gs()
	var club = _active_club(gs)
	if gs == null or club == null:
		return
	var rep := clampi(_get_int(club, "reputation", 65), 45, 95)
	var ovr := clampi(rep + randi_range(-5, 5), 60, 88)
	var fee := ovr * ovr * 850
	var budget := _get_int(club, "budget", 0)
	if budget < fee:
		_set_feedback("Нужно $%d для подписания игрока OVR %d." % [fee, ovr])
		return
	_set_int(club, "budget", budget - fee)
	var cid := _get_str(club, "id", "club_0")
	var pid := "tr_%s_%d_%d" % [cid, Time.get_ticks_msec(), randi() % 999]
	var p_name := "Новичок #%d" % (randi() % 900 + 100)
	var pos_list := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"]
	var pos := str(pos_list[randi() % pos_list.size()])
	if "players" in gs and gs.players is Dictionary:
		gs.players[pid] = {
			"id": pid,
			"full_name": p_name,
			"age": randi_range(21, 29),
			"position": pos,
			"overall": ovr,
			"potential": clampi(ovr + randi_range(0, 6), ovr, 94),
			"wage": ovr * 1300,
			"club_id": cid,
			"is_academy": false,
			"retired": false
		}
	_set_feedback("Трансфер: подписан %s (%s, OVR %d) за $%d." % [p_name, pos, ovr, fee])
	_refresh_view()

func _refresh_view() -> void:
	var gs := _gs()
	if gs == null:
		return
	var club = _active_club(gs)
	var c_name := _get_str(club, "name", "Клуб")
	var c_id := _get_str(club, "id", "")
	var l_name := _get_str(club, "league_name", _get_str(club, "league_id", ""))
	var budget := _get_int(club, "budget", 0)
	var pts := _get_int(club, "points", 0)
	var w := _get_int(club, "won", 0)
	var d := _get_int(club, "drawn", 0)
	var l := _get_int(club, "lost", 0)
	var yr := int(gs.current_year) if "current_year" in gs else 2026
	var day := int(gs.current_day) if "current_day" in gs else 1
	var wk := int(gs.season_week) if "season_week" in gs else 1

	if _status_label != null:
		_status_label.text = "%s [%s] | Год: %d, День: %d (Нед. %d)\nБюджет: $%d | Очки: %d (%dВ-%dН-%dП)" % [
			c_name, l_name, yr, day, wk, budget, pts, w, d, l
		]

	if _fixture_label != null:
		_fixture_label.text = _build_fixture_summary(gs, c_id)

	if _squad_list != null:
		var roster: Array = gs.get_club_players(c_id, true) if gs.has_method("get_club_players") else []
		var lines: PackedStringArray = []
		for p in roster:
			var pname := _get_str(p, "full_name", "Игрок")
			var age := _get_int(p, "age", 20)
			var pos := _get_str(p, "position", "CM")
			var ovr := _get_int(p, "overall", 60)
			var wage := _get_int(p, "wage", 0)
			var acad_tag := " [Акад.]" if _get_bool(p, "is_academy", false) else ""
			lines.append("%s (%d л.) | %s | OVR %d | $%d/нед%s" % [pname, age, pos, ovr, wage, acad_tag])
		_squad_list.text = "\n".join(lines)

func _build_fixture_summary(gs: Node, club_id: String) -> String:
	var parts: PackedStringArray = []
	var sched := get_node_or_null("/root/ScheduleSystem")
	if sched != null and sched.has_method("get_next_fixture_for_club"):
		var fx: Dictionary = sched.get_next_fixture_for_club(club_id)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var h_name := _club_name_by_id(gs, hid)
			var a_name := _club_name_by_id(gs, aid)
			var wk := int(fx.get("week", 1))
			parts.append("След. матч (Нед. %d): %s — %s" % [wk, h_name, a_name])
		else:
			parts.append("Сезонное расписание завершено.")

	if "last_match_report" in gs and gs.last_match_report is Dictionary and not gs.last_match_report.is_empty():
		var rep: Dictionary = gs.last_match_report
		if rep.has("home_goals") and rep.has("away_goals"):
			var lh := _club_name_by_id(gs, str(rep.get("home_id", "")))
			var la := _club_name_by_id(gs, str(rep.get("away_id", "")))
			parts.append("Последний матч: %s %d:%d %s" % [
				lh if not lh.is_empty() else "Хозяева",
				int(rep.get("home_goals", 0)),
				int(rep.get("away_goals", 0)),
				la if not la.is_empty() else str(rep.get("opponent", "Соперник"))
			])
	return " | ".join(parts)

func _club_name_by_id(gs: Node, cid: String) -> String:
	if gs != null and "clubs" in gs and gs.clubs is Dictionary and gs.clubs.has(cid):
		return _get_str(gs.clubs[cid], "name", cid)
	return cid

func _set_feedback(msg: String) -> void:
	if _feedback_label != null:
		_feedback_label.text = msg

func _gs() -> Node:
	return get_node_or_null("/root/GameState")

func _active_club(gs: Node):
	if gs != null and gs.has_method("get_active_club"):
		return gs.get_active_club()
	return null

func _find_main_vbox() -> Node:
	for child in find_children("*", "VBoxContainer", true, false):
		if child is VBoxContainer:
			return child
	return null

func _find_label(names: Array) -> Label:
	for n_name in names:
		var found := find_child(str(n_name), true, false)
		if found is Label:
			return found
	return null

func _find_richtext(names: Array) -> RichTextLabel:
	for n_name in names:
		var found := find_child(str(n_name), true, false)
		if found is RichTextLabel:
			return found
	return null

func _find_button(tokens: Array) -> Button:
	for child in find_children("*", "Button", true, false):
		if child is Button:
			var t := child.text.strip_edges().to_lower()
			var n := String(child.name).to_lower()
			for tok in tokens:
				var tl := str(tok).to_lower()
				if tl in t or tl in n:
					return child
	return null

func _find_button_container() -> Node:
	for child in find_children("*", "BoxContainer", true, false):
		if (child is VBoxContainer or child is HBoxContainer) and child != _league_bar and child != _club_bar:
			for sub in child.get_children():
				if sub is Button:
					return child
	return null

func _get_str(item, key: String, fallback: String) -> String:
	if item is Dictionary:
		return str(item.get(key, fallback))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return str(v) if v != null else fallback
	return fallback

func _get_int(item, key: String, fallback: int) -> int:
	if item is Dictionary:
		return int(item.get(key, fallback))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return int(v) if v != null else fallback
	return fallback

func _get_bool(item, key: String, fallback: bool) -> bool:
	if item is Dictionary:
		return bool(item.get(key, fallback))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return bool(v) if v != null else fallback
	return fallback

func _set_int(item, key: String, value: int) -> void:
	if item is Dictionary:
		item[key] = value
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, value)
				return
