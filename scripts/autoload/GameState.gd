extends Node

signal state_changed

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
var last_match_report: Dictionary = {}

const DEFAULT_LEAGUES := [
	{"id": "eng_1", "name": "Англия — Премьер-лига", "country_id": "england", "tier": 1, "club_count": 20},
	{"id": "eng_2", "name": "Англия — Чемпионшип", "country_id": "england", "tier": 2, "club_count": 20},
	{"id": "eng_3", "name": "Англия — Первая лига", "country_id": "england", "tier": 3, "club_count": 20},
	{"id": "eng_4", "name": "Англия — Вторая лига", "country_id": "england", "tier": 4, "club_count": 20},

	{"id": "esp_1", "name": "Испания — Ла Лига", "country_id": "spain", "tier": 1, "club_count": 20},
	{"id": "esp_2", "name": "Испания — Сегунда", "country_id": "spain", "tier": 2, "club_count": 20},
	{"id": "esp_3", "name": "Испания — Примера РФЕФ", "country_id": "spain", "tier": 3, "club_count": 20},
	{"id": "esp_4", "name": "Испания — Сегунда РФЕФ", "country_id": "spain", "tier": 4, "club_count": 18},

	{"id": "ita_1", "name": "Италия — Серия А", "country_id": "italy", "tier": 1, "club_count": 20},
	{"id": "ita_2", "name": "Италия — Серия B", "country_id": "italy", "tier": 2, "club_count": 20},
	{"id": "ita_3", "name": "Италия — Серия C", "country_id": "italy", "tier": 3, "club_count": 20},
	{"id": "ita_4", "name": "Италия — Серия D", "country_id": "italy", "tier": 4, "club_count": 18},

	{"id": "ger_1", "name": "Германия — Бундеслига", "country_id": "germany", "tier": 1, "club_count": 18},
	{"id": "ger_2", "name": "Германия — 2. Бундеслига", "country_id": "germany", "tier": 2, "club_count": 18},
	{"id": "ger_3", "name": "Германия — 3. Лига", "country_id": "germany", "tier": 3, "club_count": 20},
	{"id": "ger_4", "name": "Германия — Регионаллига", "country_id": "germany", "tier": 4, "club_count": 18},

	{"id": "fra_1", "name": "Франция — Лига 1", "country_id": "france", "tier": 1, "club_count": 18},
	{"id": "fra_2", "name": "Франция — Лига 2", "country_id": "france", "tier": 2, "club_count": 18},
	{"id": "fra_3", "name": "Франция — Насьональ", "country_id": "france", "tier": 3, "club_count": 18},

	{"id": "por_1", "name": "Португалия — Примейра", "country_id": "portugal", "tier": 1, "club_count": 18},
	{"id": "por_2", "name": "Португалия — Сегунда", "country_id": "portugal", "tier": 2, "club_count": 18},

	{"id": "ned_1", "name": "Нидерланды — Эредивизи", "country_id": "netherlands", "tier": 1, "club_count": 18},
	{"id": "ned_2", "name": "Нидерланды — Эрстедивизи", "country_id": "netherlands", "tier": 2, "club_count": 20},

	{"id": "tur_1", "name": "Турция — Суперлига", "country_id": "turkey", "tier": 1, "club_count": 19},
	{"id": "tur_2", "name": "Турция — 1. Лига", "country_id": "turkey", "tier": 2, "club_count": 20},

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
	"eng_2": [
		"Лидс Юнайтед", "Бернли", "Шеффилд Юнайтед", "Вест Бромвич", "Сандерленд",
		"Норвич Сити", "Мидлсбро", "Ковентри Сити", "Халл Сити", "Бристоль Сити",
		"Суонси Сити", "Кардифф Сити", "Сток Сити", "Куинз Парк Рейнджерс", "Престон",
		"Уотфорд", "Миллуолл", "Дерби Каунти", "Оксфорд Юнайтед", "Плимут Аргайл"
	],
	"esp_1": [
		"Реал Мадрид", "Барселона", "Атлетико Мадрид", "Жирона", "Атлетик Бильбао",
		"Реал Сосьедад", "Реал Бетис", "Вильярреал", "Валенсия", "Севилья",
		"Осасуна", "Сельта", "Мальорка", "Хетафе", "Райо Вальекано",
		"Алавес", "Эспаньол", "Лас-Пальмас", "Вальядолид", "Леганес"
	],
	"esp_2": [
		"Гранада", "Альмерия", "Кадис", "Эльче", "Сарагоса",
		"Спортинг Хихон", "Леванте", "Овьедо", "Расинг Сантандер", "Бургос",
		"Тенерифе", "Эйбар", "Уэска", "Кордова", "Депортиво Ла-Корунья",
		"Малага", "Кастельон", "Альбасете", "Мирандес", "Картахена"
	],
	"ita_1": [
		"Интер", "Милан", "Ювентус", "Аталанта", "Болонья",
		"Рома", "Наполи", "Фиорентина", "Лацио", "Торино",
		"Дженоа", "Монца", "Верона", "Лечче", "Удинезе",
		"Кальяри", "Эмполи", "Парма", "Комо", "Венеция"
	],
	"ita_2": [
		"Сассуоло", "Салернитана", "Фрозиноне", "Кремонезе", "Палермо",
		"Сампдория", "Бари", "Читтаделла", "Модена", "Зюдтироль",
		"Реджана", "Козенца", "Специя", "Катандзаро", "Пиза",
		"Мантова", "Чезена", "Каррарезе", "Брешиа", "Юве Стабия"
	],
	"ger_1": [
		"Байер Леверкузен", "Бавария", "Штутгарт", "РБ Лейпциг", "Боруссия Дортмунд",
		"Айнтрахт Франкфурт", "Хоффенхайм", "Хайденхайм", "Вердер", "Фрайбург",
		"Аугсбург", "Вольфсбург", "Майнц 05", "Боруссия М", "Унион Берлин",
		"Бохум", "Санкт-Паули", "Хольштайн Киль"
	],
	"ger_2": [
		"Кёльн", "Дармштадт 98", "Гамбург", "Фортуна Дюссельдорф", "Карлсруэ",
		"Ганновер 96", "Падерборн", "Гройтер Фюрт", "Герта Берлин", "Шальке 04",
		"Эльферсберг", "Нюрнберг", "Кайзерслаутерн", "Магдебург", "Айнтрахт Брауншвейг",
		"Ян Регенсбург", "Пройссен Мюнстер", "Ульм"
	],
	"fra_1": [
		"ПСЖ", "Монако", "Брест", "Лилль", "Ницца",
		"Лион", "Ланс", "Марсель", "Реймс", "Ренн",
		"Тулуза", "Монпелье", "Страсбур", "Нант", "Гавр",
		"Анже", "Осер", "Сент-Этьен"
	],
	"por_1": [
		"Спортинг", "Бенфика", "Порту", "Брага", "Витория Гимарайнш",
		"Морейренсе", "Арока", "Фамаликан", "Боавишта", "Каса Пиа",
		"Эшторил", "Жил Висенте", "Риу Аве", "Насьонал", "Санта-Клара",
		"Эштрела", "Фаренсе", "AVS"
	],
	"ned_1": [
		"ПСВ", "Фейеноорд", "Твенте", "АЗ Алкмар", "Аякс",
		"Утрехт", "Гоу Эхед Иглз", "Спарта Роттердам", "Херенвен", "Зволле",
		"Фортуна Ситтард", "НЕК Неймеген", "Валвейк", "Гронинген", "Бреда",
		"Хераклес", "Алмере Сити", "Волендам"
	],
	"tur_1": [
		"Галатасарай", "Фенербахче", "Трабзонспор", "Бешикташ", "Башакшехир",
		"Касымпаша", "Сивасспор", "Аланьяспор", "Антальяспор", "Коньяспор",
		"Кайсериспор", "Газиантеп", "Хатайспор", "Ризеспор", "Анкарагюджю",
		"Самсунспор", "Адана Демирспор", "Бодрумспор", "Эюпспор"
	],
	"sau_1": [
		"Аль-Хиляль", "Аль-Наср", "Аль-Ахли", "Аль-Иттихад", "Аль-Таавун",
		"Аль-Иттифак", "Аль-Фатех", "Аль-Шабаб", "Аль-Фейха", "Дамак",
		"Аль-Раед", "Аль-Халидж", "Аль-Вахда", "Аль-Охдуд", "Аль-Рияд",
		"Аль-Кадисия", "Аль-Оруба", "Аль-Холуд"
	],
	"bra_1": [
		"Палмейрас", "Атлетико Минейро", "Фламенго", "Ботафого", "Гремио",
		"Ред Булл Брагантино", "Флуминенсе", "Атлетико Паранаэнсе", "Интернасьонал", "Форталеза",
		"Сан-Паулу", "Крузейро", "Коринтианс", "Васко да Гама", "Баия",
		"Куяба", "Гояс", "Сантос", "Витория", "Жувентуде"
	],
	"arg_1": [
		"Ривер Плейт", "Бока Хуниорс", "Расинг", "Индепендьенте", "Сан-Лоренсо",
		"Эстудиантес", "Тальерес", "Велес Сарсфилд", "Уракан", "Архентинос Хуниорс",
		"Росарио Сентраль", "Ньюэллс Олд Бойз", "Ланус", "Банфилд", "Химнасия ЛП",
		"Дефенса и Хустисия", "Бельграно", "Годой Крус", "Платенсе", "Тигре"
	],
	"rus_1": [
		"Зенит", "Краснодар", "Динамо Москва", "Локомотив Москва", "ЦСКА Москва",
		"Спартак Москва", "Ростов", "Рубин", "Крылья Советов", "Ахмат",
		"Пари НН", "Урал", "Факел", "Оренбург", "Химки",
		"Акрон"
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
	load_seed_data()

func load_seed_data() -> void:
	countries.clear()
	leagues.clear()
	clubs.clear()
	players.clear()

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
				var l_copy := item.duplicate(true)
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

			var club := {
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
			clubs[club_id] = club

			for p_idx in range(11):
				var pid := "p_%s_%d" % [club_id, p_idx + 1]
				var ovr := clampi(rep + ((p_idx % 5) - 2) * 2, 45, 93)
				players[pid] = {
					"id": pid,
					"full_name": "Игрок #%d" % p_counter,
					"age": 18 + ((p_counter + p_idx) % 15),
					"position": str(pos_list[p_idx % pos_list.size()]),
					"overall": ovr,
					"potential": clampi(ovr + ((p_counter % 4) + 1) * 2, ovr, 96),
					"wage": ovr * 1200,
					"club_id": club_id,
					"is_academy": false,
					"retired": false
				}
				p_counter += 1

func get_leagues() -> Array:
	return leagues

func get_clubs_for_league(league_id: String) -> Array:
	var res: Array = []
	for k in clubs.keys():
		var c = clubs[k]
		if c is Dictionary and str(c.get("league_id", "")) == league_id:
			res.append(c)
	res.sort_custom(func(a, b) -> bool:
		return int(a.get("reputation", 50)) > int(b.get("reputation", 50))
	)
	return res

func select_league(league_id: String) -> void:
	active_league_id = league_id
	var l_clubs := get_clubs_for_league(league_id)
	if not l_clubs.is_empty():
		active_club_id = str(l_clubs[0].get("id", active_club_id))
	emit_signal("state_changed")

func select_club(club_id: String) -> void:
	if clubs.has(club_id):
		active_club_id = club_id
		var c = clubs[club_id]
		if c is Dictionary and c.has("league_id"):
			active_league_id = str(c.get("league_id", active_league_id))
		emit_signal("state_changed")

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func get_active_club():
	if clubs.has(active_club_id) and clubs[active_club_id] != null:
		return clubs[active_club_id]
	for k in clubs.keys():
		if clubs[k] != null:
			active_club_id = str(k)
			return clubs[k]
	return {
		"id": "default_club",
		"name": "Стартовый клуб",
		"league_id": active_league_id,
		"budget": 15000000,
		"points": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"played": 0,
		"goals_for": 0,
		"goals_against": 0,
		"reputation": 70
	}

func get_club_players(club_id: String, include_academy: bool = true) -> Array:
	var result: Array = []
	for p_id in players.keys():
		var p = players[p_id]
		if p == null:
			continue
		var p_club_id := _read_str(p, "club_id", "")
		var is_retired := _read_bool(p, "retired", false)
		var is_acad := _read_bool(p, "is_academy", false)
		if p_club_id == club_id and not is_retired:
			if include_academy or not is_acad:
				result.append(p)
	result.sort_custom(func(a, b) -> bool:
		return _read_int(a, "overall", 50) > _read_int(b, "overall", 50)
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
):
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
		players[pid] = {
			"id": pid,
			"full_name": "Игрок %s #%d" % [str(club["name"]), i + 1],
			"age": 18 + (i % 14),
			"position": str(pos_list[i % pos_list.size()]),
			"overall": clampi(base_ovr + ((i % 3) - 1) * 2, 58, 92),
			"potential": clampi(base_ovr + 6, 65, 95),
			"wage": base_ovr * 1100,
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
			if has_node("/root/EconomySim") and EconomySim.has_method("process_weekly_finances"):
				EconomySim.process_weekly_finances(self)
			_run_due_matches()
		if current_day > 365:
			current_day = 1
			current_year += 1
			if has_node("/root/WorldSim") and WorldSim.has_method("advance_world_year"):
				WorldSim.advance_world_year(self)
			_rebuild_schedule()
	emit_signal("state_changed")

func _rebuild_schedule() -> void:
	if has_node("/root/ScheduleSystem") and ScheduleSystem.has_method("generate_season_schedule"):
		ScheduleSystem.generate_season_schedule(self)

func _run_due_matches() -> void:
	if not has_node("/root/ScheduleSystem") or not ScheduleSystem.has_method("simulate_due_fixtures"):
		return
	var played_list: Array = ScheduleSystem.simulate_due_fixtures(self, season_week)
	for fx in played_list:
		if fx is Dictionary:
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			if hid == active_club_id or aid == active_club_id:
				last_match_report = fx

func play_next_match(detailed: bool = false) -> Dictionary:
	var my_club = get_active_club()
	var opponent = _pick_opponent(my_club)
	var my_id := _read_str(my_club, "id", "")
	var opp_id := _read_str(opponent, "id", "rival_fc")

	var my_ovr := _get_team_ovr(my_id, _read_int(my_club, "reputation", 70))
	var opp_ovr := _get_team_ovr(opp_id, _read_int(opponent, "reputation", 70))
	var hg := 0
	var ag := 0
	for _m in range(90):
		var h_prob := clampf(0.014 + float(my_ovr - opp_ovr) * 0.0005, 0.004, 0.055)
		var a_prob := clampf(0.012 + float(opp_ovr - my_ovr) * 0.0005, 0.004, 0.050)
		var roll := randf()
		if roll < h_prob:
			hg += 1
		elif roll < h_prob + a_prob:
			ag += 1

	var report := {
		"home_id": my_id,
		"away_id": opp_id,
		"opponent": _read_str(opponent, "name", "Соперник"),
		"home_goals": hg,
		"away_goals": ag,
		"detailed": detailed
	}
	last_match_report = report

	_add_int_safe(my_club, "played", 1)
	_add_int_safe(my_club, "goals_for", hg)
	_add_int_safe(my_club, "goals_against", ag)

	_add_int_safe(opponent, "played", 1)
	_add_int_safe(opponent, "goals_for", ag)
	_add_int_safe(opponent, "goals_against", hg)

	if hg > ag:
		_add_int_safe(my_club, "won", 1)
		_add_int_safe(my_club, "points", 3)
		_add_int_safe(my_club, "budget", 250000)
		_add_int_safe(opponent, "lost", 1)
	elif hg < ag:
		_add_int_safe(opponent, "won", 1)
		_add_int_safe(opponent, "points", 3)
		_add_int_safe(my_club, "lost", 1)
		_add_int_safe(my_club, "budget", 60000)
	else:
		_add_int_safe(my_club, "drawn", 1)
		_add_int_safe(my_club, "points", 1)
		_add_int_safe(opponent, "drawn", 1)
		_add_int_safe(opponent, "points", 1)
		_add_int_safe(my_club, "budget", 120000)

	advance_days(7)
	emit_signal("state_changed")
	return report

func _get_team_ovr(club_id: String, fallback: int) -> int:
	var roster := get_club_players(club_id, false)
	if roster.is_empty():
		return fallback
	var total := 0
	for p in roster:
		total += _read_int(p, "overall", fallback)
	return int(round(float(total) / float(roster.size())))

func _pick_opponent(my_club):
	var my_id := _read_str(my_club, "id", "")
	var my_league := _read_str(my_club, "league_id", "")
	if has_node("/root/ScheduleSystem") and ScheduleSystem.has_method("get_next_fixture_for_club"):
		var fx: Dictionary = ScheduleSystem.get_next_fixture_for_club(my_id)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var opp_id := aid if hid == my_id else hid
			if clubs.has(opp_id) and clubs[opp_id] != null:
				return clubs[opp_id]

	var league_peers := get_clubs_for_league(my_league)
	for peer in league_peers:
		if str(peer.get("id", "")) != my_id:
			return peer

	for c_id in clubs.keys():
		if str(c_id) != my_id and clubs[c_id] != null:
			return clubs[c_id]
	return {
		"id": "rival_fc",
		"name": "Rival FC",
		"reputation": _read_int(my_club, "reputation", 70)
	}

func _read_raw(item, key: String, default_val):
	if item is Dictionary:
