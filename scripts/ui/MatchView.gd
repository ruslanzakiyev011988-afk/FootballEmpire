extends Control

const CLUB_SCENE_PATH := "res://scenes/ClubView.tscn"

var tactic: String = "balanced"
var minute: int = 0
var home_goals: int = 0
var away_goals: int = 0
var match_finished: bool = false
var opponent_club = null
var events_log: Array[String] = []

var _title_label: Label
var _log_label: RichTextLabel
var _tactic_btn: Button
var _fast_btn: Button
var _step_btn: Button
var _advice_btn: Button
var _back_btn: Button

func _ready() -> void:
	_bind_ui()
	_init_match()
	_refresh_ui()

func _bind_ui() -> void:
	_title_label = _find_label(["TopBar/Title", "TitleLabel", "Header/Title", "MatchTitle"])
	_log_label = _find_richtext(["Log", "EventsLog", "MatchLog", "CenterPanel/Log", "VBoxContainer/Log"])
	if _log_label == null:
		var lbl := _find_label(["Log", "EventsLog", "MatchLog", "CenterPanel/Label", "VBoxContainer/Label"])
		if lbl != null:
			_log_label = RichTextLabel.new()
			_log_label.bbcode_enabled = false
			_log_label.scroll_following = true
			_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var parent := lbl.get_parent()
			if parent != null:
				parent.add_child(_log_label)
				lbl.visible = false

	_fast_btn = _find_button(["Быстрый матч", "FastMatch", "BtnFast", "SimFast"])
	_step_btn = _find_button(["+15 мин", "Step15", "BtnStep", "Plus15"])
	_tactic_btn = _find_button(["Тактика", "Tactic", "BtnTactic"])
	_advice_btn = _find_button(["Совет капитана", "CaptainAdvice", "BtnCaptain", "Advice"])
	_back_btn = _find_button(["К клубу", "BackToClub", "BtnBack", "Club", "Назад"])

	if _fast_btn and not _fast_btn.pressed.is_connected(_on_fast_match_pressed):
		_fast_btn.pressed.connect(_on_fast_match_pressed)
	if _step_btn and not _step_btn.pressed.is_connected(_on_step_15_pressed):
		_step_btn.pressed.connect(_on_step_15_pressed)
	if _tactic_btn and not _tactic_btn.pressed.is_connected(_on_tactic_pressed):
		_tactic_btn.pressed.connect(_on_tactic_pressed)
	if _advice_btn and not _advice_btn.pressed.is_connected(_on_advice_pressed):
		_advice_btn.pressed.connect(_on_advice_pressed)
	if _back_btn and not _back_btn.pressed.is_connected(_on_back_to_club_pressed):
		_back_btn.pressed.connect(_on_back_to_club_pressed)

func _init_match() -> void:
	minute = 0
	home_goals = 0
	away_goals = 0
	match_finished = false
	events_log.clear()
	var gs := get_node_or_null("/root/GameState")
	var my_club = gs.get_active_club() if (gs and gs.has_method("get_active_club")) else {"name": "Мой клуб"}
	opponent_club = _pick_opponent(gs, my_club)
	var my_name := _get_name(my_club, "Мой клуб")
	var opp_name := _get_name(opponent_club, "Соперник")
	events_log.append("Стартовый свисток! %s — %s" % [my_name, opp_name])

func _on_step_15_pressed() -> void:
	if match_finished:
		_finish_and_apply_result()
		return
	var target := mini(90, minute + 15)
	while minute < target and not match_finished:
		minute += 1
		_simulate_minute()
	if minute >= 90 and not match_finished:
		match_finished = true
		events_log.append("Финальный свисток! Итоговый счёт: %d:%d" % [home_goals, away_goals])
	_refresh_ui()

func _on_fast_match_pressed() -> void:
	if match_finished:
		_finish_and_apply_result()
		if ResourceLoader.exists(CLUB_SCENE_PATH):
			get_tree().change_scene_to_file(CLUB_SCENE_PATH)
		return
	while minute < 90:
		minute += 1
		_simulate_minute()
	match_finished = true
	events_log.append("Матч завершён! Итоговый счёт: %d:%d" % [home_goals, away_goals])
	_refresh_ui()

func _on_tactic_pressed() -> void:
	match tactic:
		"balanced":
			tactic = "attacking"
			events_log.append("%d' Тактика: АТАКА (больше моментов, выше риск)." % minute)
		"attacking":
			tactic = "defensive"
			events_log.append("%d' Тактика: ОБОРОНА (надёжный тыл)." % minute)
		_:
			tactic = "balanced"
			events_log.append("%d' Тактика: БАЛАНС." % minute)
	_refresh_ui()

func _on_advice_pressed() -> void:
	var gs := get_node_or_null("/root/GameState")
	var my_club = gs.get_active_club() if (gs and gs.has_method("get_active_club")) else null
	var squad := _get_club_players(gs, _get_id(my_club, ""))
	var captain_name := "Капитан"
	if not squad.is_empty():
		captain_name = _get_name(squad[0], "Капитан")

	var tip := ""
	if home_goals < away_goals:
		tip = "%s: «Уступаем — переходим в АТАКУ и давим!»" % captain_name
	elif home_goals > away_goals:
		tip = "%s: «Впереди — садимся плотнее в ОБОРОНУ и ловим на контратаках.»" % captain_name
	else:
		tip = "%s: «Ничья. Держим темп и ждём свой шанс.»" % captain_name
	events_log.append("%d' %s" % [minute, tip])
	_refresh_ui()

func _on_back_to_club_pressed() -> void:
	if minute > 0 or match_finished:
		_finish_and_apply_result()
	if ResourceLoader.exists(CLUB_SCENE_PATH):
		get_tree().change_scene_to_file(CLUB_SCENE_PATH)

func _simulate_minute() -> void:
	var gs := get_node_or_null("/root/GameState")
	var my_club = gs.get_active_club() if (gs and gs.has_method("get_active_club")) else null
	var my_ovr := _get_team_ovr(gs, _get_id(my_club, ""), _get_int(my_club, "reputation", 60))
	var opp_ovr := _get_int(opponent_club, "reputation", 60) + 10

	var attack_mod := 1.0
	var defense_mod := 1.0
	match tactic:
		"attacking":
			attack_mod = 1.32
			defense_mod = 1.25
		"defensive":
			attack_mod = 0.78
			defense_mod = 0.72

	var my_chance := clampf((0.014 + float(my_ovr - opp_ovr) * 0.0005) * attack_mod, 0.004, 0.055)
	var opp_chance := clampf((0.013 + float(opp_ovr - my_ovr) * 0.0005) * defense_mod, 0.004, 0.050)

	var r := randf()
	if r < my_chance:
		home_goals += 1
		var scorer := _pick_scorer(gs, _get_id(my_club, ""))
		events_log.append("%d' ГОООЛ! %s! Счёт %d:%d" % [minute, scorer, home_goals, away_goals])
	elif r < my_chance + opp_chance:
		away_goals += 1
		var opp_name := _get_name(opponent_club, "Соперник")
		events_log.append("%d' Гол забивает %s. Счёт %d:%d" % [minute, opp_name, home_goals, away_goals])
	elif randf() < 0.035:
		events_log.append("%d' Опасный момент у ворот — вратарь тащит!" % minute)

func _finish_and_apply_result() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	var my_club = gs.get_active_club() if gs.has_method("get_active_club") else null
	var my_id := _get_id(my_club, "")
	var opp_id := _get_id(opponent_club, "")

	if my_club != null:
		_add_int(my_club, "played", 1)
		_add_int(my_club, "goals_for", home_goals)
		_add_int(my_club, "goals_against", away_goals)
		if home_goals > away_goals:
			_add_int(my_club, "won", 1)
			_add_int(my_club, "points", 3)
			_add_int(my_club, "budget", 250000)
		elif home_goals < away_goals:
			_add_int(my_club, "lost", 1)
			_add_int(my_club, "budget", 50000)
		else:
			_add_int(my_club, "drawn", 1)
			_add_int(my_club, "points", 1)
			_add_int(my_club, "budget", 120000)

	if opponent_club != null:
		_add_int(opponent_club, "played", 1)
		_add_int(opponent_club, "goals_for", away_goals)
		_add_int(opponent_club, "goals_against", home_goals)
		if away_goals > home_goals:
			_add_int(opponent_club, "won", 1)
			_add_int(opponent_club, "points", 3)
		elif away_goals < home_goals:
			_add_int(opponent_club, "lost", 1)
		else:
			_add_int(opponent_club, "drawn", 1)
			_add_int(opponent_club, "points", 1)

	var sched := get_node_or_null("/root/ScheduleSystem")
	if sched != null and "fixtures" in sched and sched.fixtures is Array:
		for fx in sched.fixtures:
			if fx is Dictionary and not bool(fx.get("played", false)):
				var h := str(fx.get("home_id", ""))
				var a := str(fx.get("away_id", ""))
				if (h == my_id and a == opp_id) or (h == opp_id and a == my_id):
					fx["played"] = true
					fx["home_goals"] = home_goals
					fx["away_goals"] = away_goals
					break

	if "last_match_report" in gs:
		gs.last_match_report = {
			"home_id": my_id,
			"away_id": opp_id,
			"home_goals": home_goals,
			"away_goals": away_goals,
			"opponent": _get_name(opponent_club, "Соперник"),
			"tactic": tactic
		}
	if gs.has_signal("state_changed"):
		gs.emit_signal("state_changed")

func _refresh_ui() -> void:
	var gs := get_node_or_null("/root/GameState")
	var my_club = gs.get_active_club() if (gs and gs.has_method("get_active_club")) else null
	var my_name := _get_name(my_club, "Клуб")
	var opp_name := _get_name(opponent_club, "Соперник")

	if _title_label:
		_title_label.text = "Матч (%d') | %s %d:%d %s" % [minute, my_name, home_goals, away_goals, opp_name]

	if _tactic_btn:
		match tactic:
			"attacking":
				_tactic_btn.text = "Тактика: Атака"
			"defensive":
				_tactic_btn.text = "Тактика: Оборона"
			_:
				_tactic_btn.text = "Тактика: Баланс"

	if _fast_btn:
		_fast_btn.text = "К клубу (итог)" if match_finished else "Быстрый матч"
	if _step_btn:
		_step_btn.disabled = match_finished

	if _log_label:
		_log_label.text = "\n".join(events_log)

func _pick_opponent(gs: Node, my_club):
	var my_id := _get_id(my_club, "")
	var sched := get_node_or_null("/root/ScheduleSystem")
	if sched != null and sched.has_method("get_next_fixture_for_club") and gs and "clubs" in gs and gs.clubs is Dictionary:
		var fx: Dictionary = sched.get_next_fixture_for_club(my_id)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var opp_id := aid if hid == my_id else hid
			if gs.clubs.has(opp_id) and gs.clubs[opp_id] != null:
				return gs.clubs[opp_id]

	if gs and "clubs" in gs and gs.clubs is Dictionary:
		var candidates: Array = []
		for k in gs.clubs.keys():
			var c = gs.clubs[k]
			if c != null and _get_id(c, str(k)) != my_id:
				candidates.append(c)
		if not candidates.is_empty():
			return candidates[randi() % candidates.size()]
	return {"id": "rival_fc", "name": "Соперник ФК", "reputation": 65}

func _get_club_players(gs: Node, club_id: String) -> Array:
	var res: Array = []
	if gs == null or not ("players" in gs) or not (gs.players is Dictionary):
		return res
	for k in gs.players.keys():
		var p = gs.players[k]
		if p != null and _get_str(p, "club_id", "") == club_id and not _get_bool(p, "retired", false):
			res.append(p)
	return res

func _get_team_ovr(gs: Node, club_id: String, fallback: int) -> int:
	var squad := _get_club_players(gs, club_id)
	if squad.is_empty():
		return fallback
	var total := 0
	for p in squad:
		total += _get_int(p, "overall", fallback)
	return int(round(float(total) / float(squad.size())))

func _pick_scorer(gs: Node, club_id: String) -> String:
	var squad := _get_club_players(gs, club_id)
	if squad.is_empty():
		return "Форвард"
	var attackers: Array = []
	for p in squad:
		var pos := _get_str(p, "position", "")
		if pos in ["ST", "LW", "RW", "CAM", "CM"]:
			attackers.append(p)
	var pool := attackers if not attackers.is_empty() else squad
	return _get_name(pool[randi() % pool.size()], "Игрок")

func _find_label(paths: Array) -> Label:
	for p in paths:
		var n := find_child(str(p), true, false)
		if n is Label:
			return n
	for n in find_children("*", "Label", true, false):
		if n is Label:
			return n
	return null

func _find_richtext(paths: Array) -> RichTextLabel:
	for p in paths:
		var n := find_child(str(p), true, false)
		if n is RichTextLabel:
			return n
	for n in find_children("*", "RichTextLabel", true, false):
		if n is RichTextLabel:
			return n
	return null

func _find_button(tokens: Array) -> Button:
	for b in find_children("*", "Button", true, false):
		if b is Button:
			var b_text := b.text.strip_edges().to_lower()
			var b_name := String(b.name).to_lower()
			for t in tokens:
				var tl := str(t).to_lower()
				if tl in b_text or tl in b_name:
					return b
	return null

func _get_id(item, fallback: String) -> String:
	return _get_str(item, "id", fallback)

func _get_name(item, fallback: String) -> String:
	return _get_str(item, "name", fallback)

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

func _add_int(item, key: String, delta: int) -> void:
	var cur := _get_int(item, key, 0)
	var next_v := cur + delta
	if item is Dictionary:
		item[key] = next_v
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, next_v)
				return
