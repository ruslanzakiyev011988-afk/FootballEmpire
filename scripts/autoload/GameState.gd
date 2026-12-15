extends Node

signal state_changed

const GAME_VERSION := "0.2.0"

var mode: String = "club_owner"
var coach_name: String = "Главный тренер"
var active_league_id: String = "eng_1"
var active_club_id: String = ""
var current_year: int = 2026
var current_day: int = 1
var season_week: int = 1

var countries: Array = []
var leagues: Array = []
var clubs: Dictionary = {}
var players: Dictionary = {}
var transfer_market: Array = []
var last_match_report: Dictionary = {}

const FIRST_NAMES := [
	"Александр", "Дмитрий", "Максим", "Артём", "Иван", "Михаил", "Даниил", "Кирилл", "Егор", "Роман",
	"Лиам", "Ноа", "Оливер", "Гарри", "Джек", "Джордж", "Чарли", "Томас", "Джеймс", "Люк",
	"Матео", "Лукас", "Давид", "Пабло", "Адриан", "Марк", "Хави", "Серхио", "Уго", "Лео",
	"Лоренцо", "Маттео", "Алессандро", "Федерико", "Николо", "Давиде", "Симоне", "Андреа", "Томмазо", "Эдоардо",
	"Элиас", "Тим", "Феликс", "Леон", "Максимилиан", "Юлиан", "Никлас", "Янник", "Флориан", "Кай",
	"Рафаэль", "Бруну", "Жоау", "Диогу", "Педру", "Гонсалу", "Тьягу", "Кевин", "Энцо", "Паулу"
]

const LAST_NAMES := [
	"Соколов", "Морозов", "Волков", "Алексеев", "Лебедев", "Семёнов", "Егоров", "Павлов", "Козлов", "Степанов",
	"Смит", "Джонс", "Уильямс", "Браун", "Тейлор", "Дэвис", "Уилсон", "Эванс", "Томас", "Робертс",
	"Гарсия", "Мартинес", "Родригес", "Лопес", "Санчес", "Перес", "Гомес", "Мартин", "Хименес", "Руис",
	"Росси", "Руссо", "Феррари", "Эспозито", "Бианки", "Романо", "Коломбо", "Риччи", "Марино", "Греко",
	"Мюллер", "Шмидт", "Шнайдер", "Фишер", "Вебер", "Майер", "Вагнер", "Беккер", "Хоффманн", "Шефер",
	"Силва", "Сантос", "Феррейра", "Перейра", "Оливейра", "Кошта", "Родригеш", "Мартинш", "Алвеш", "Лопеш"
]

const DEFAULT_LEAGUES := [
	{"id": "eng_1", "name": "Англия — Премьер-лига", "country_id": "england", "tier": 1, "club_count": 20},
	{"id": "eng_2", "name": "Англия — Чемпионшип", "country_id": "england", "tier": 2, "club_count": 20},
	{"id": "esp_1", "name": "Испания — Ла Лига", "country_id": "spain", "tier": 1, "club_count": 20},
	{"id": "ita_1", "name": "Италия — Серия А", "country_id": "italy", "tier": 1, "club_count": 20},
	{"id": "ger_1", "name": "Германия — Бундеслига", "country_id": "germany", "tier": 1, "club_count": 18},
	{"id": "fra_1", "name": "Франция — Лига 1", "country_id": "france", "tier": 1, "club_count": 18},
	{"id": "por_1", "name": "Португалия — Примейра", "country_id": "portugal", "tier": 1, "club_count": 18},
	{"id": "ned_1", "name": "Нидерланды — Эредивизи", "country_id": "netherlands", "tier": 1, "club_count": 18},
	{"id": "tur_1", "name": "Турция — Суперлига", "country_id": "turkey", "tier": 1, "club_count": 19},
	{"id": "sau_1", "name": "Саудовская Аравия — Про-лига", "country_id": "saudi_arabia", "tier": 1, "club_count": 18},
	{"id": "bra_1", "name": "Бразилия — Серия А", "country_id": "brazil", "tier": 1, "club_count": 20},
	{"id": "arg_1", "name": "Аргентина — Примера", "country_id": "argentina", "tier": 1, "club_count": 20},
	{"id": "rus_1", "name": "Россия — РПЛ", "country_id": "russia", "tier": 1, "club_count": 16},
	{"id": "aze_1", "name": "Азербайджан — Премьер-лига", "country_id": "azerbaijan", "tier": 1, "club_count": 10}
]

const NAMED_CLUBS := {
	"eng_1": [
		"Манчестер Сити", "Арсенал", "Ливерпуль", "Астон Вилла", "Тоттенхэм",
		"Челси", "Манчестер Юнайтед", "Ньюкасл Юнайтед", "Вест Хэм", "Брайтон",
		"Борнмут", "Кристал Пэлас", "Вулверхэмптон", "Фулхэм", "Эвертон",
		"Брентфорд", "Ноттингем Форест", "Лестер Сити", "Ипсвич Таун", "Саутгемптон"
	],
	"esp_1": [
		"Реал Мадрид", "Барселона", "Атлетико Мадрид", "Жирона", "Атлетик Бильбао",
		"Реал Сосьедад", "Реал Бетис", "Вильярреал", "Валенсия", "Севилья",
		"Осасуна", "Сельта", "Мальорка", "Хетафе", "Райо Вальекано",
		"Алавес", "Эспаньол", "Лас-Пальмас", "Вальядолид", "Леганес"
	],
	"rus_1": [
		"Зенит", "Краснодар", "Динамо Москва", "Локомотив Москва", "ЦСКА Москва",
		"Спартак Москва", "Ростов", "Рубин", "Крылья Советов", "Ахмат",
		"Пари НН", "Урал", "Факел", "Оренбург", "Химки", "Акрон"
	],
	"aze_1": [
		"Карабах", "Зиря", "Сабах", "Нефтчи", "Туран Товуз",
		"Сумгаит", "Араз-Нахчыван", "Кяпаз", "Шамахы", "Сабаил"
	]
}

const CITY_PREFIXES := [
	"Юнайтед", "Сити", "Атлетик", "Спортинг", "Реал", "Динамо", "Локомотив", "Олимпик", "Интер", "Академия"
]

func _ready() -> void:
	ensure_world_ready(false)

func ensure_world_ready(force_reset: bool = false) -> void:
	if force_reset or leagues.is_empty() or clubs.is_empty() or players.is_empty():
		load_seed_data()
	elif transfer_market.is_empty():
		refresh_transfer_market()

func make_player_name(seed_num: int) -> String:
	var fn := str(FIRST_NAMES[abs(seed_num) % FIRST_NAMES.size()])
	var ln := str(LAST_NAMES[(abs(seed_num) * 7 + 13) % LAST_NAMES.size()])
	return "%s %s" % [fn, ln]

func load_seed_data() -> void:
	countries.clear()
	leagues.clear()
	clubs.clear()
	players.clear()
	transfer_market.clear()
	last_match_report.clear()

	current_year = 2026
	current_day = 1
	season_week = 1

	var c_data := _read_json("res://data/countries.json")
	for item in c_data.get("countries", []):
		countries.append(item)

	var l_data := _read_json("res://data/leagues.json")
	var loaded_leagues: Array = l_data.get("leagues", [])
	if loaded_leagues.is_empty():
		for item in DEFAULT_LEAGUES:
			leagues.append(item.duplicate(true))
	else:
		for item in loaded_leagues:
			if item is Dictionary:
				var l_copy: Dictionary = item.duplicate(true)
				if not l_copy.has("club_count"):
					l_copy["club_count"] = 18
				leagues.append(l_copy)

	_populate_all_leagues_with_clubs_and_players()

	if not leagues.is_empty():
		active_league_id = str(leagues[0].get("id", "eng_1"))
	var initial_clubs := get_clubs_for_league(active_league_id)
	if not initial_clubs.is_empty():
		active_club_id = str(initial_clubs[0].get("id", ""))
	elif not clubs.is_empty():
		active_club_id = str(clubs.keys()[0])

	refresh_transfer_market()
	_rebuild_schedule()
	emit_signal("state_changed")

func _populate_all_leagues_with_clubs_and_players() -> void:
	var pos_list := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"]
	var p_counter := 1

	for league_item in leagues:
		if not (league_item is Dictionary):
			continue
		var lid := str(league_item.get("id", "league"))
		var lname := str(league_item.get("name", "Лига"))
		var cid_country := str(league_item.get("country_id", "world"))
		var tier := clampi(int(league_item.get("tier", 1)), 1, 5)
		var count := clampi(int(league_item.get("club_count", 18)), 6, 24)

		var named_arr: Array = NAMED_CLUBS.get(lid, [])
		var total_slots := maxi(count, named_arr.size())

		for i in range(total_slots):
			var club_id := "%s_club_%d" % [lid, i + 1]
			var club_name := ""
			if i < named_arr.size():
				club_name = str(named_arr[i])
			else:
				var prefix := str(CITY_PREFIXES[i % CITY_PREFIXES.size()])
				club_name = "%s %s #%d" % [lname.split(" ")[0], prefix, i + 1]

			var tier_factor := maxi(1, 5 - tier)
			var slot_bonus := maxi(0, total_slots - i)
			var rep := clampi(46 + tier_factor * 9 + int(round(float(slot_bonus) * 0.65)), 40, 95)
			var budget := 1200000 + tier_factor * 7500000 + slot_bonus * 650000

			clubs[club_id] = {
				"id": club_id,
				"name": club_name,
				"league_id": lid,
				"league_name": lname,
				"country_id": cid_country,
				"tier": tier,
				"budget": budget,
				"reputation": rep,
				"points": 0,
				"won": 0,
				"drawn": 0,
				"lost": 0,
				"played": 0,
				"goals_for": 0,
				"goals_against": 0,
				"academy_level": clampi(tier_factor, 1, 3),
				"training_level": clampi(tier_factor, 1, 3),
				"stadium_capacity": 8000 + tier_factor * 14000 + slot_bonus * 1200
			}

			for p_idx in range(11):
				var pid := "p_%s_%d" % [club_id, p_idx + 1]
				var ovr := clampi(rep + ((p_idx % 5) - 2) * 2, 45, 93)
				var age := 18 + ((p_counter + p_idx) % 15)
				players[pid] = {
					"id": pid,
					"full_name": make_player_name(p_counter + p_idx * 11),
					"age": age,
					"position": str(pos_list[p_idx % pos_list.size()]),
					"overall": ovr,
					"potential": clampi(ovr + ((p_counter % 4) + 1) * 2, ovr, 96),
					"wage": ovr * 1200,
					"value": ovr * ovr * 900,
					"club_id": club_id,
					"is_academy": false,
					"retired": false
				}
				p_counter += 1

func refresh_transfer_market() -> void:
	transfer_market.clear()
	var club: Dictionary = get_active_club()
	var base_rep := clampi(int(club.get("reputation", 70)), 50, 92)
	var positions := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"]

	for i in range(8):
		var ovr := clampi(base_rep + randi_range(-6, 5), 62, 91)
		var pot := clampi(ovr + randi_range(1, 7), ovr, 96)
		var fee := ovr * ovr * 650
		var m_id := "mkt_%d_%d_%d_%d" % [current_year, season_week, i + 1, randi() % 10000]
		transfer_market.append({
			"id": m_id,
			"full_name": make_player_name(randi_range(1000, 99999) + i * 31),
			"age": randi_range(18, 30),
			"position": positions[i % positions.size()],
			"overall": ovr,
			"potential": pot,
			"wage": ovr * 1200,
			"value": fee
		})

func buy_market_player(market_player_id: String) -> Dictionary:
	var club: Dictionary = get_active_club()
	var cid := str(club.get("id", ""))
	if cid.is_empty():
		return {"ok": false, "message": "Активный клуб не выбран."}

	for idx in range(transfer_market.size()):
		var item = transfer_market[idx]
		if not (item is Dictionary):
			continue
		if str(item.get("id", "")) != market_player_id:
			continue

		var fee := int(item.get("value", 1000000))
		var budget := int(club.get("budget", 0))
		if budget < fee:
			return {"ok": false, "message": "Не хватает бюджета ($%d нужно, доступно $%d)." % [fee, budget]}

		club["budget"] = budget - fee
		var pid := "pl_%s_%d_%d" % [cid, Time.get_ticks_msec(), idx]
		var new_player := {
			"id": pid,
			"full_name": str(item.get("full_name", "Игрок")),
			"age": int(item.get("age", 22)),
			"position": str(item.get("position", "CM")),
			"overall": int(item.get("overall", 72)),
			"potential": int(item.get("potential", 80)),
			"wage": int(item.get("wage", 2000)),
			"value": fee,
			"club_id": cid,
			"is_academy": false,
			"retired": false
		}
		players[pid] = new_player
		transfer_market.remove_at(idx)
		if transfer_market.is_empty():
			refresh_transfer_market()
		emit_signal("state_changed")
		return {
			"ok": true,
			"message": "Подписан %s (%s, OVR %d) в клуб %s за $%d." % [
				str(new_player["full_name"]),
				str(new_player["position"]),
				int(new_player["overall"]),
				str(club.get("name", "Клуб")),
				fee
			]
		}

	return {"ok": false, "message": "Кандидат на рынке не найден."}

func recruit_academy_player() -> Dictionary:
	var club: Dictionary = get_active_club()
	var cid := str(club.get("id", ""))
	if cid.is_empty():
		return {"ok": false, "message": "Активный клуб не выбран."}

	var lvl := maxi(1, int(club.get("academy_level", 1)))
	var cost := 150000 * lvl
	var budget := int(club.get("budget", 0))
	if budget < cost:
		return {"ok": false, "message": "Не хватает бюджета на академию ($%d)." % cost}

	club["budget"] = budget - cost
	var ovr := clampi(58 + lvl * 4 + randi_range(-2, 5), 55, 82)
	var pot := clampi(ovr + lvl * 4 + randi_range(6, 14), ovr, 96)
	var pid := "acad_%s_%d" % [cid, Time.get_ticks_msec()]
	var p_name := make_player_name(randi_range(2000, 99999))
	var pos: String = str(["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"][randi() % 9])

	players[pid] = {
		"id": pid,
		"full_name": p_name,
		"age": randi_range(16, 19),
		"position": pos,
		"overall": ovr,
		"potential": pot,
		"wage": 1500 * lvl,
		"value": ovr * ovr * 500,
		"club_id": cid,
		"is_academy": true,
		"retired": false
	}
	emit_signal("state_changed")
	return {
		"ok": true,
		"message": "Академия: подписан %s (%s, OVR %d -> Пот %d) в %s." % [
			p_name, pos, ovr, pot, str(club.get("name", "Клуб"))
		]
	}

func run_club_training() -> Dictionary:
	var club: Dictionary = get_active_club()
	var cid := str(club.get("id", ""))
	if cid.is_empty():
		return {"ok": false, "message": "Активный клуб не выбран."}

	var lvl := maxi(1, int(club.get("training_level", 1)))
	var cost := 120000 * lvl
	var budget := int(club.get("budget", 0))
	if budget < cost:
		return {"ok": false, "message": "Не хватает бюджета на тренировку ($%d)." % cost}

	club["budget"] = budget - cost
	var improved := 0
	for k in players.keys():
		var p = players[k]
		if not (p is Dictionary):
			continue
		if str(p.get("club_id", "")) == cid and not bool(p.get("retired", false)):
			var ovr := int(p.get("overall", 60))
			var pot := int(p.get("potential", 80))
			if ovr < pot and randf() < 0.5:
				p["overall"] = ovr + 1
				improved += 1

	emit_signal("state_changed")
	return {
		"ok": true,
		"message": "Тренировка завершена: рейтинг вырос у %d игроков (-$%d)." % [improved, cost]
	}

func get_leagues() -> Array:
	return leagues

func get_clubs_for_league(league_id: String) -> Array:
	var res: Array = []
	for k in clubs.keys():
		var c = clubs[k]
		if c is Dictionary and str(c.get("league_id", "")) == league_id:
			res.append(c)
	res.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("points", 0))
		var pb := int(b.get("points", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("reputation", 50)) > int(b.get("reputation", 50))
	)
	return res

func select_league(league_id: String) -> void:
	active_league_id = league_id
	var l_clubs := get_clubs_for_league(league_id)
	if not l_clubs.is_empty():
		active_club_id = str(l_clubs[0].get("id", active_club_id))
	refresh_transfer_market()
	emit_signal("state_changed")

func select_club(club_id: String) -> void:
	if clubs.has(club_id):
		active_club_id = club_id
		var c = clubs[club_id]
		if c is Dictionary and c.has("league_id"):
			active_league_id = str(c.get("league_id", active_league_id))
		refresh_transfer_market()
		emit_signal("state_changed")

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func get_active_club() -> Dictionary:
	if clubs.has(active_club_id) and clubs[active_club_id] is Dictionary:
		return clubs[active_club_id]
	for k in clubs.keys():
		if clubs[k] is Dictionary:
			active_club_id = str(k)
			return clubs[k]
	return {}

func get_club_players(club_id: String, include_academy: bool = true) -> Array:
	var result: Array = []
	for p_id in players.keys():
		var p = players[p_id]
		if not (p is Dictionary):
			continue
		var p_club_id := str(p.get("club_id", ""))
		var is_retired := bool(p.get("retired", false))
		var is_acad := bool(p.get("is_academy", false))
		if p_club_id == club_id and not is_retired:
			if include_academy or not is_acad:
				result.append(p)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("overall", 50)) > int(b.get("overall", 50))
	)
	return result

func start_new_career(p_mode: String, p_coach_name: String, club_id: String) -> void:
	mode = p_mode if not p_mode.strip_edges().is_empty() else "club_owner"
	coach_name = p_coach_name.strip_edges() if not p_coach_name.strip_edges().is_empty() else "Главный тренер"
	if clubs.has(club_id):
		select_club(club_id)
	current_year = 2026
	current_day = 1
	season_week = 1
	last_match_report.clear()
	refresh_transfer_market()
	_rebuild_schedule()
	emit_signal("state_changed")

func create_and_select_custom_club(
	club_name: String,
	country_id: String,
	league_id: String,
	city: String,
	stadium_name: String,
	budget: int,
	reputation: int,
	equity_percent: float
) -> Dictionary:
	var target_league := league_id if not league_id.strip_edges().is_empty() else active_league_id
	var cid := "custom_club_%d_%d" % [Time.get_ticks_msec(), randi() % 9000 + 1000]
	var league_title := target_league
	for lg in leagues:
		if lg is Dictionary and str(lg.get("id", "")) == target_league:
			league_title = str(lg.get("name", target_league))
			break

	var club := {
		"id": cid,
		"name": club_name.strip_edges() if not club_name.strip_edges().is_empty() else "Empire United",
		"country_id": country_id,
		"league_id": target_league,
		"league_name": league_title,
		"city": city,
		"stadium_name": stadium_name,
		"budget": maxi(5000000, budget),
		"reputation": clampi(reputation, 45, 95),
		"equity_percent": equity_percent,
		"points": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"played": 0,
		"goals_for": 0,
		"goals_against": 0,
		"academy_level": 1,
		"training_level": 1,
		"stadium_capacity": 25000
	}
	clubs[cid] = club

	var pos_list := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"]
	var base_ovr := clampi(int(club["reputation"]), 65, 88)
	for i in range(11):
		var pid := "p_%s_%d" % [cid, i + 1]
		var ovr := clampi(base_ovr + ((i % 3) - 1) * 2, 58, 92)
		players[pid] = {
			"id": pid,
			"full_name": make_player_name(randi_range(1000, 99999) + i * 17),
			"age": 18 + (i % 14),
			"position": str(pos_list[i % pos_list.size()]),
			"overall": ovr,
			"potential": clampi(ovr + 6, 65, 95),
			"wage": base_ovr * 1100,
			"value": ovr * ovr * 900,
			"club_id": cid,
			"is_academy": false,
			"retired": false
		}

	select_club(cid)
	_rebuild_schedule()
	emit_signal("state_changed")
	return club

func advance_days(days: int = 1) -> void:
	var step_days := maxi(1, days)
	for _i in range(step_days):
		current_day += 1
		if current_day % 7 == 0:
			season_week += 1
			var econ := get_node_or_null("/root/EconomySim")
			if econ != null and econ.has_method("process_weekly_finances"):
				econ.process_weekly_finances(self)
			_run_due_matches()
		if current_day > 365:
			current_day = 1
			current_year += 1
			var wsim := get_node_or_null("/root/WorldSim")
			if wsim != null and wsim.has_method("advance_world_year"):
				wsim.advance_world_year(self)
			_rebuild_schedule()
	emit_signal("state_changed")

func _rebuild_schedule() -> void:
	var sched := get_node_or_null("/root/ScheduleSystem")
	if sched != null and sched.has_method("generate_season_schedule"):
		sched.generate_season_schedule(self)

func _run_due_matches() -> void:
	var sched := get_node_or_null("/root/ScheduleSystem")
	if sched == null or not sched.has_method("simulate_due_fixtures"):
		return
	var played_list: Array = sched.simulate_due_fixtures(self, season_week)
	for fx in played_list:
		if fx is Dictionary:
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			if hid == active_club_id or aid == active_club_id:
				last_match_report = fx

func play_next_match(detailed: bool = false, tactic: String = "balanced") -> Dictionary:
	var my_club: Dictionary = get_active_club()
	var opponent: Dictionary = _pick_opponent(my_club)
	var my_id := str(my_club.get("id", ""))
	var opp_id := str(opponent.get("id", "rival_fc"))
	var my_name := str(my_club.get("name", "Ваш клуб"))
	var opp_name := str(opponent.get("name", "Соперник"))

	var my_ovr := _get_team_ovr(my_id, int(my_club.get("reputation", 70)))
	var opp_ovr := _get_team_ovr(opp_id, int(opponent.get("reputation", 70)))

	var atk_mod := 0.005 if tactic == "attack" else (-0.003 if tactic == "defense" else 0.0)
	var def_mod := -0.004 if tactic == "attack" else (0.004 if tactic == "defense" else 0.0)

	var hg := 0
	var ag := 0
	var events: Array = []

	for minute in range(1, 91):
		var h_prob := clampf(0.015 + float(my_ovr - opp_ovr) * 0.0005 + atk_mod, 0.004, 0.060)
		var a_prob := clampf(0.013 + float(opp_ovr - my_ovr) * 0.0005 + def_mod, 0.004, 0.055)
		var roll := randf()
		if roll < h_prob:
			hg += 1
			events.append("%d' — ГОЛ! %s забивает!" % [minute, my_name])
		elif roll < h_prob + a_prob:
			ag += 1
			events.append("%d' — ГОЛ! %s забивает." % [minute, opp_name])

	var report := {
		"home_id": my_id,
		"away_id": opp_id,
		"home_name": my_name,
		"away_name": opp_name,
		"opponent": opp_name,
		"home_goals": hg,
		"away_goals": ag,
		"tactic": tactic,
		"detailed": detailed,
		"events": events
	}
	last_match_report = report

	my_club["played"] = int(my_club.get("played", 0)) + 1
	my_club["goals_for"] = int(my_club.get("goals_for", 0)) + hg
	my_club["goals_against"] = int(my_club.get("goals_against", 0)) + ag

	if clubs.has(opp_id) and clubs[opp_id] is Dictionary:
		var opp_ref: Dictionary = clubs[opp_id]
		opp_ref["played"] = int(opp_ref.get("played", 0)) + 1
		opp_ref["goals_for"] = int(opp_ref.get("goals_for", 0)) + ag
		opp_ref["goals_against"] = int(opp_ref.get("goals_against", 0)) + hg

	if hg > ag:
		my_club["won"] = int(my_club.get("won", 0)) + 1
		my_club["points"] = int(my_club.get("points", 0)) + 3
		my_club["budget"] = int(my_club.get("budget", 0)) + 300000
		if clubs.has(opp_id) and clubs[opp_id] is Dictionary:
			clubs[opp_id]["lost"] = int(clubs[opp_id].get("lost", 0)) + 1
	elif hg < ag:
		if clubs.has(opp_id) and clubs[opp_id] is Dictionary:
			clubs[opp_id]["won"] = int(clubs[opp_id].get("won", 0)) + 1
			clubs[opp_id]["points"] = int(clubs[opp_id].get("points", 0)) + 3
		my_club["lost"] = int(my_club.get("lost", 0)) + 1
		my_club["budget"] = int(my_club.get("budget", 0)) + 75000
	else:
		my_club["drawn"] = int(my_club.get("drawn", 0)) + 1
		my_club["points"] = int(my_club.get("points", 0)) + 1
		if clubs.has(opp_id) and clubs[opp_id] is Dictionary:
			clubs[opp_id]["drawn"] = int(clubs[opp_id].get("drawn", 0)) + 1
			clubs[opp_id]["points"] = int(clubs[opp_id].get("points", 0)) + 1
		my_club["budget"] = int(my_club.get("budget", 0)) + 140000

	advance_days(7)
	emit_signal("state_changed")
	return report

func _get_team_ovr(club_id: String, fallback: int) -> int:
	var roster := get_club_players(club_id, false)
	if roster.is_empty():
		return fallback
	var total := 0
	for p in roster:
		total += int(p.get("overall", fallback))
	return int(round(float(total) / float(roster.size())))

func _pick_opponent(my_club: Dictionary) -> Dictionary:
	var my_id := str(my_club.get("id", ""))
	var my_league := str(my_club.get("league_id", ""))
	var sched := get_node_or_null("/root/ScheduleSystem")
	if sched != null and sched.has_method("get_next_fixture_for_club"):
		var fx: Dictionary = sched.get_next_fixture_for_club(my_id)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var opp_id := aid if hid == my_id else hid
			if clubs.has(opp_id) and clubs[opp_id] is Dictionary:
				return clubs[opp_id]

	var league_peers := get_clubs_for_league(my_league)
	for peer in league_peers:
		if peer is Dictionary and str(peer.get("id", "")) != my_id:
			return peer

	for c_id in clubs.keys():
		if str(c_id) != my_id and clubs[c_id] is Dictionary:
			return clubs[c_id]
	return {
		"id": "rival_fc",
		"name": "Rival FC",
		"reputation": int(my_club.get("reputation", 70))
	}
