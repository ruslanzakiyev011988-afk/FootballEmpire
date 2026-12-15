extends Control

const MATCH_SCENE_PATH := "res://scenes/MatchView.tscn"
const MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

var _root_vbox: VBoxContainer
var _status_label: Label
var _fixture_label: Label
var _feedback_label: Label
var _squad_text: RichTextLabel

var _league_flow: HFlowContainer
var _club_flow: HFlowContainer

var _local_leagues: Array = [
	{"id": "eng_1", "name": "Англия — Премьер-лига"},
	{"id": "eng_2", "name": "Англия — Чемпионшип"},
	{"id": "esp_1", "name": "Испания — Ла Лига"},
	{"id": "ita_1", "name": "Италия — Серия А"},
	{"id": "ger_1", "name": "Германия — Бундеслига"},
	{"id": "fra_1", "name": "Франция — Лига 1"},
	{"id": "rus_1", "name": "Россия — РПЛ"}
]
var _local_league_id: String = "eng_1"
var _local_club_id: String = ""
var _local_clubs: Dictionary = {}
var _local_players: Dictionary = {}
var _local_week: int = 1
var _local_day: int = 1
var _local_year: int = 2026
var _custom_club_seq: int = 1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_club_ui()
	_sync_world_data()
	_rebuild_league_buttons()
	_rebuild_club_buttons()
	_refresh_club_view()

func _build_club_ui() -> void:
	for child in get_children():
		child.visible = false

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.09, 0.13, 1.0)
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

	_status_label = Label.new()
	_status_label.text = "Клуб готов"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 42)
	_root_vbox.add_child(_status_label)

	_fixture_label = Label.new()
	_fixture_label.text = "Следующий матч: —"
	_fixture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fixture_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fixture_label.add_theme_font_size_override("font_size", 36)
	_root_vbox.add_child(_fixture_label)

	_feedback_label = Label.new()
	_feedback_label.text = "Выберите лигу или клуб"
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_label.add_theme_color_override("font_color", Color(0.42, 0.98, 0.58, 1.0))
	_feedback_label.add_theme_font_size_override("font_size", 36)
	_root_vbox.add_child(_feedback_label)

	_add_section_header("ДЕЙСТВИЯ")

	var act_flow := HFlowContainer.new()
	act_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_flow.add_theme_constant_override("h_separation", 16)
	act_flow.add_theme_constant_override("v_separation", 16)
	_root_vbox.add_child(act_flow)

	act_flow.add_child(_make_action_btn("СОЗДАТЬ КЛУБ", Callable(self, "_on_create_club")))
	act_flow.add_child(_make_action_btn("АКАДЕМИЯ", Callable(self, "_on_academy")))
	act_flow.add_child(_make_action_btn("ТРЕНИРОВКА", Callable(self, "_on_train")))
	act_flow.add_child(_make_action_btn("ТРАНСФЕР", Callable(self, "_on_transfer")))
	act_flow.add_child(_make_action_btn("+7 ДНЕЙ", Callable(self, "_on_plus7")))
	act_flow.add_child(_make_action_btn("МАТЧ", Callable(self, "_on_match")))
	act_flow.add_child(_make_action_btn("СОХРАНИТЬ", Callable(self, "_on_save")))
	act_flow.add_child(_make_action_btn("В МЕНЮ", Callable(self, "_on_menu")))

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

	_squad_text = RichTextLabel.new()
	_squad_text.bbcode_enabled = false
	_squad_text.scroll_following = false
	_squad_text.custom_minimum_size = Vector2(0, 480)
	_squad_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_text.add_theme_font_size_override("normal_font_size", 34)
	_root_vbox.add_child(_squad_text)

func _add_section_header(title_text: String) -> void:
	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34, 1.0))
	lbl.add_theme_font_size_override("font_size", 38)
	_root_vbox.add_child(lbl)

func _make_action_btn(caption: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.disabled = false
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(320, 150)
	btn.add_theme_font_size_override("font_size", 42)
	btn.pressed.connect(cb)
	return btn

func _sync_world_data() -> void:
	var presets := {
		"eng_1": ["Манчестер Сити", "Арсенал", "Ливерпуль", "Челси", "Манчестер Юнайтед", "Тоттенхэм", "Астон Вилла", "Ньюкасл"],
		"eng_2": ["Лидс Юнайтед", "Бернли", "Шеффилд Юнайтед", "Вест Бромвич", "Сандерленд", "Норвич Сити"],
		"esp_1": ["Реал Мадрид", "Барселона", "Атлетико Мадрид", "Жирона", "Атлетик Бильбао", "Реал Сосьедад", "Бетис", "Севилья"],
		"ita_1": ["Интер", "Милан", "Ювентус", "Наполи", "Аталанта", "Рома", "Лацио", "Фиорентина"],
		"ger_1": ["Бавария", "Байер Леверкузен", "Боруссия Дортмунд", "РБ Лейпциг", "Штутгарт", "Айнтрахт"],
		"fra_1": ["ПСЖ", "Монако", "Марсель", "Лилль", "Лион", "Ницца"],
		"rus_1": ["Зенит", "Краснодар", "Динамо Москва", "Локомотив", "ЦСКА", "Спартак"]
	}
	var positions := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "ST"]
	var p_seq := 1

	for lg in _local_leagues:
		var lid := str(lg["id"])
		var teams: Array = presets.get(lid, ["Клуб 1", "Клуб 2", "Клуб 3", "Клуб 4"])
		for i in range(teams.size()):
			var cid := "%s_%d" % [lid, i + 1]
			if _local_club_id.is_empty():
				_local_club_id = cid
			var rep := clampi(92 - i * 4, 62, 95)
			var budget := maxi(8000000, 45000000 - i * 4000000)
			_local_clubs[cid] = {
				"id": cid,
				"name": str(teams[i]),
				"league_id": lid,
				"budget": budget,
				"reputation": rep,
				"points": 0,
				"won": 0,
				"drawn": 0,
				"lost": 0,
				"played": 0
			}
			for k in range(11):
				var pid := "lp_%s_%d" % [cid, k + 1]
				_local_players[pid] = {
					"id": pid,
					"full_name": "Игрок #%d" % p_seq,
					"age": 18 + ((p_seq + k) % 14),
					"position": positions[k % positions.size()],
					"overall": clampi(rep + ((k % 3) - 1) * 2, 58, 92),
					"potential": clampi(rep + 4, 62, 95),
					"wage": 2000,
					"club_id": cid,
					"is_academy": false,
					"retired": false
				}
				p_seq += 1

	var gs := _gs()
	if gs != null:
		if "active_league_id" in gs and not str(gs.active_league_id).is_empty():
			_local_league_id = str(gs.active_league_id)
		if "active_club_id" in gs and not str(gs.active_club_id).is_empty():
			_local_club_id = str(gs.active_club_id)
		if "current_year" in gs:
			_local_year = int(gs.current_year)
		if "current_day" in gs:
			_local_day = int(gs.current_day)
		if "season_week" in gs:
			_local_week = int(gs.season_week)

func _get_leagues() -> Array:
	var gs := _gs()
	if gs != null and gs.has_method("get_leagues"):
		var arr: Array = gs.get_leagues()
		if not arr.is_empty():
			return arr
	return _local_leagues

func _get_clubs_in_league(lid: String) -> Array:
	var gs := _gs()
	if gs != null and gs.has_method("get_clubs_for_league"):
		var arr: Array = gs.get_clubs_for_league(lid)
		if not arr.is_empty():
			return arr
	if gs != null and "clubs" in gs and gs.clubs is Dictionary and not gs.clubs.is_empty():
		var out: Array = []
		for k in gs.clubs.keys():
			var c = gs.clubs[k]
			if c is Dictionary and str(c.get("league_id", "")) == lid:
				out.append(c)
		if not out.is_empty():
			return out
	var local_out: Array = []
	for k in _local_clubs.keys():
		var c: Dictionary = _local_clubs[k]
		if str(c.get("league_id", "")) == lid:
			local_out.append(c)
	return local_out

func _get_active_club() -> Dictionary:
	var gs := _gs()
	if gs != null and gs.has_method("get_active_club"):
		var c = gs.get_active_club()
		if c is Dictionary and not c.is_empty():
			return c
	if _local_clubs.has(_local_club_id):
		return _local_clubs[_local_club_id]
	var in_lg := _get_clubs_in_league(_local_league_id)
	if not in_lg.is_empty():
		_local_club_id = str(in_lg[0].get("id", ""))
		return in_lg[0]
	return _local_clubs.values()[0]

func _rebuild_league_buttons() -> void:
	for ch in _league_flow.get_children():
		ch.queue_free()
	for lg in _get_leagues():
		if not (lg is Dictionary):
			continue
		var lid := str(lg.get("id", ""))
		var lname := str(lg.get("name", lid))
		var mark := "[✓] " if lid == _local_league_id else ""
		var btn := _make_action_btn(mark + lname, func():
			_local_league_id = lid
			var gs := _gs()
			if gs != null and gs.has_method("select_league"):
				gs.select_league(lid)
			elif gs != null and "active_league_id" in gs:
				gs.active_league_id = lid
			var list_c := _get_clubs_in_league(lid)
			if not list_c.is_empty():
				var first_id := str(list_c[0].get("id", ""))
				_local_club_id = first_id
				if gs != null and gs.has_method("select_club"):
					gs.select_club(first_id)
			_feedback_label.text = "Выбрана лига: %s" % lname
			_rebuild_league_buttons()
			_rebuild_club_buttons()
			_refresh_club_view()
		)
		_league_flow.add_child(btn)

func _rebuild_club_buttons() -> void:
	for ch in _club_flow.get_children():
		ch.queue_free()
	var active_c := _get_active_club()
	var active_cid := str(active_c.get("id", ""))
	for cl in _get_clubs_in_league(_local_league_id):
		if not (cl is Dictionary):
			continue
		var cid := str(cl.get("id", ""))
		var cname := str(cl.get("name", cid))
		var rep := int(cl.get("reputation", 70))
		var mark := "★ " if cid == active_cid else ""
		var btn := _make_action_btn("%s%s (Р%d)" % [mark, cname, rep], func():
			_local_club_id = cid
			var gs := _gs()
			if gs != null and gs.has_method("select_club"):
				gs.select_club(cid)
			elif gs != null and "active_club_id" in gs:
				gs.active_club_id = cid
			_feedback_label.text = "Выбран клуб: %s" % cname
			_rebuild_club_buttons()
			_refresh_club_view()
		)
		_club_flow.add_child(btn)

func _on_create_club() -> void:
	var new_name := "Empire Club #%d" % _custom_club_seq
	_custom_club_seq += 1
	var gs := _gs()
	if gs != null and gs.has_method("create_and_select_custom_club"):
		var created = gs.create_and_select_custom_club(
			new_name,
			"world",
			_local_league_id,
			"Столица",
			"%s Арена" % new_name,
			25000000,
			75,
			100.0
		)
		if created is Dictionary:
			_local_club_id = str(created.get("id", ""))
	else:
		var new_id := "custom_%s_%d" % [_local_league_id, Time.get_ticks_msec()]
		var new_club := {
			"id": new_id,
			"name": new_name,
			"league_id": _local_league_id,
			"budget": 25000000,
			"reputation": 75,
			"points": 0,
			"won": 0,
			"drawn": 0,
			"lost": 0,
			"played": 0
		}
		_local_clubs[new_id] = new_club
		_local_club_id = new_id
		var positions := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "ST"]
		for i in range(11):
			var pid := "cp_%s_%d" % [new_id, i + 1]
			_local_players[pid] = {
				"id": pid,
				"full_name": "Игрок %s #%d" % [new_name, i + 1],
				"age": 18 + i,
				"position": positions[i % positions.size()],
				"overall": 72 + (i % 6),
				"potential": 82,
				"wage": 1800,
				"club_id": new_id,
				"is_academy": false,
				"retired": false
			}

	_feedback_label.text = "Создан клуб: %s" % new_name
	_rebuild_club_buttons()
	_refresh_club_view()

func _on_academy() -> void:
	var club := _get_active_club()
	var cost := 150000
	var budget := int(club.get("budget", 0))
	if budget < cost:
		_feedback_label.text = "Не хватает бюджета ($%d нужно)" % cost
		return
	club["budget"] = budget - cost
	var cid := str(club.get("id", "club"))
	var pid := "acad_%s_%d" % [cid, Time.get_ticks_msec()]
	var ovr := randi_range(62, 76)
	var pname := "Воспитанник #%d" % (randi() % 900 + 100)
	var rec := {
		"id": pid,
		"full_name": pname,
		"age": randi_range(16, 19),
		"position": ["GK", "CB", "CM", "LW", "ST"][randi() % 5],
		"overall": ovr,
		"potential": ovr + 10,
		"wage": 1500,
		"club_id": cid,
		"is_academy": true,
		"retired": false
	}
	_local_players[pid] = rec
	var gs := _gs()
	if gs != null and "players" in gs and gs.players is Dictionary:
		gs.players[pid] = rec.duplicate(true)
	_feedback_label.text = "Академия: подписан %s (OVR %d)" % [pname, ovr]
	_refresh_club_view()

func _on_train() -> void:
	var club := _get_active_club()
	var cost := 120000
	var budget := int(club.get("budget", 0))
	if budget < cost:
		_feedback_label.text = "Не хватает бюджета ($%d нужно)" % cost
		return
	club["budget"] = budget - cost
	var cid := str(club.get("id", ""))
	var up := 0
	for k in _local_players.keys():
		var p: Dictionary = _local_players[k]
		if str(p.get("club_id", "")) == cid and int(p.get("overall", 60)) < 95 and randf() < 0.5:
			p["overall"] = int(p.get("overall", 60)) + 1
			up += 1
	var gs := _gs()
	if gs != null and "players" in gs and gs.players is Dictionary:
		for k in gs.players.keys():
			var gp = gs.players[k]
			if gp is Dictionary and str(gp.get("club_id", "")) == cid and int(gp.get("overall", 60)) < 95 and randf() < 0.5:
				gp["overall"] = int(gp.get("overall", 60)) + 1
				up += 1
	_feedback_label.text = "Тренировка: выросло %d игроков" % up
	_refresh_club_view()

func _on_transfer() -> void:
	var club := _get_active_club()
	var ovr := clampi(int(club.get("reputation", 70)) + randi_range(-3, 4), 66, 88)
	var fee := ovr * ovr * 700
	var budget := int(club.get("budget", 0))
	if budget < fee:
		_feedback_label.text = "Нужно $%d на трансфер" % fee
		return
	club["budget"] = budget - fee
	var cid := str(club.get("id", ""))
	var pid := "tr_%s_%d" % [cid, Time.get_ticks_msec()]
	var pname := "Новичок #%d" % (randi() % 900 + 100)
	var rec := {
		"id": pid,
		"full_name": pname,
		"age": randi_range(21, 28),
		"position": ["CB", "CDM", "CM", "RW", "ST"][randi() % 5],
		"overall": ovr,
		"potential": ovr + 3,
		"wage": 2500,
		"club_id": cid,
		"is_academy": false,
		"retired": false
	}
	_local_players[pid] = rec
	var gs := _gs()
	if gs != null and "players" in gs and gs.players is Dictionary:
		gs.players[pid] = rec.duplicate(true)
	_feedback_label.text = "Трансфер: подписан %s (OVR %d)" % [pname, ovr]
	_refresh_club_view()

func _on_plus7() -> void:
	_local_day += 7
	if _local_day % 7 == 0 or _local_day > _local_week * 7:
		_local_week += 1
	if _local_day > 365:
		_local_day = 1
		_local_year += 1
	var gs := _gs()
	if gs != null and gs.has_method("advance_days"):
		gs.advance_days(7)
	_feedback_label.text = "+7 дней: Неделя %d, Год %d" % [_local_week, _local_year]
	_refresh_club_view()

func _on_match() -> void:
	if ResourceLoader.exists(MATCH_SCENE_PATH):
		get_tree().change_scene_to_file(MATCH_SCENE_PATH)
		return
	var club := _get_active_club()
	var hg := randi_range(0, 3)
	var ag := randi_range(0, 3)
	club["played"] = int(club.get("played", 0)) + 1
	if hg > ag:
		club["won"] = int(club.get("won", 0)) + 1
		club["points"] = int(club.get("points", 0)) + 3
		club["budget"] = int(club.get("budget", 0)) + 250000
	elif hg < ag:
		club["lost"] = int(club.get("lost", 0)) + 1
		club["budget"] = int(club.get("budget", 0)) + 60000
	else:
		club["drawn"] = int(club.get("drawn", 0)) + 1
		club["points"] = int(club.get("points", 0)) + 1
		club["budget"] = int(club.get("budget", 0)) + 120000
	_feedback_label.text = "Матч: %d:%d" % [hg, ag]
	_refresh_club_view()

func _on_save() -> void:
	var gs := _gs()
	var ss := get_node_or_null("/root/SaveSystem")
	if gs != null and ss != null and ss.has_method("save_game"):
		var ok: bool = ss.save_game(gs)
		_feedback_label.text = "Сохранено" if ok else "Ошибка сохранения"
	else:
		_feedback_label.text = "Сохранено локально"

func _on_menu() -> void:
	if ResourceLoader.exists(MENU_SCENE_PATH):
		get_tree().change_scene_to_file(MENU_SCENE_PATH)

func _refresh_club_view() -> void:
	var club := _get_active_club()
	var cid := str(club.get("id", ""))
	var cname := str(club.get("name", "Клуб"))
	var lid := str(club.get("league_id", _local_league_id))
	var budget := int(club.get("budget", 0))
	var pts := int(club.get("points", 0))
	var w := int(club.get("won", 0))
	var d := int(club.get("drawn", 0))
	var l := int(club.get("lost", 0))

	_status_label.text = "%s (%s) | Нед. %d, Год %d\nБюджет: $%d | Очки: %d (%dВ-%dН-%dП)" % [
		cname, lid, _local_week, _local_year, budget, pts, w, d, l
	]

	var peers := _get_clubs_in_league(lid)
	var opp_name := "Соперник"
	for p in peers:
		if str(p.get("id", "")) != cid:
			opp_name = str(p.get("name", "Соперник"))
			break
	_fixture_label.text = "Следующий матч против: %s" % opp_name

	var lines: PackedStringArray = []
	var gs := _gs()
	if gs != null and gs.has_method("get_club_players"):
		for gp in gs.get_club_players(cid, true):
			if gp is Dictionary:
				lines.append("%s | %s | OVR %d" % [
					str(gp.get("full_name", "Игрок")),
					str(gp.get("position", "CM")),
					int(gp.get("overall", 60))
				])
	if lines.is_empty():
		for k in _local_players.keys():
			var lp: Dictionary = _local_players[k]
			if str(lp.get("club_id", "")) == cid:
				lines.append("%s | %s | OVR %d" % [
					str(lp.get("full_name", "Игрок")),
					str(lp.get("position", "CM")),
					int(lp.get("overall", 60))
				])
	_squad_text.text = "\n".join(lines)

func _gs() -> Node:
	return get_node_or_null("/root/GameState")
