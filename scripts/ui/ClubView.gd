extends Control

@onready var club_info_label: Label = $VBox/ClubInfoLabel
@onready var squad_list: ItemList = $VBox/SquadList
@onready var play_match_btn: Button = $VBox/ActionsRow/PlayMatchBtn
@onready var next_week_btn: Button = $VBox/ActionsRow/NextWeekBtn
@onready var save_btn: Button = $VBox/ActionsRow/SaveBtn
@onready var menu_btn: Button = $VBox/ActionsRow/MenuBtn

func _ready() -> void:
	if not GameState.state_changed.is_connected(_refresh_ui):
		GameState.state_changed.connect(_refresh_ui)
	if play_match_btn:
		play_match_btn.pressed.connect(_on_play_match_pressed)
	if next_week_btn:
		next_week_btn.pressed.connect(_on_next_week_pressed)
	if save_btn:
		save_btn.pressed.connect(_on_save_pressed)
	if menu_btn:
		menu_btn.pressed.connect(_on_menu_pressed)
	_refresh_ui()

func _refresh_ui() -> void:
	var club := GameState.get_active_club()
	if club_info_label:
		club_info_label.text = "%s | Год: %d, День: %d (Нед. %d)\nБюджет: $%d | Очки: %d (%dВ-%dН-%dП)" % [
			club.name,
			GameState.current_year,
			GameState.current_day,
			GameState.season_week,
			club.budget,
			club.points,
			club.won,
			club.drawn,
			club.lost
		]

	if squad_list:
		squad_list.clear()
		var players := GameState.get_club_players(club.id, true)
		for p in players:
			var tag := "Академия" if p.is_academy else p.position
			squad_list.add_item("%s (%d л.) | %s | OVR %d | $%d/нед" % [
				p.full_name, p.age, tag, p.overall, p.wage
			])

func _on_play_match_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MatchView.tscn")

func _on_next_week_pressed() -> void:
	GameState.advance_days(7)

func _on_save_pressed() -> void:
	SaveSystem.save_game(GameState)
	_refresh_ui()

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
