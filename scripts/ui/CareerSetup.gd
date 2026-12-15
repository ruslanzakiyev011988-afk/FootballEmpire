extends Control

@onready var coach_input: LineEdit = $VBox/CoachInput
@onready var club_name_input: LineEdit = $VBox/ClubNameInput
@onready var mode_option: OptionButton = $VBox/ModeOption
@onready var preset_club_option: OptionButton = $VBox/PresetClubOption
@onready var start_btn: Button = $VBox/StartBtn
@onready var back_btn: Button = $VBox/BackBtn

var _preset_ids: Array = []

func _ready() -> void:
	if mode_option:
		mode_option.clear()
		mode_option.add_item("Владелец клуба и тренер", 0)
		mode_option.add_item("Главный тренер", 1)

	if preset_club_option:
		preset_club_option.clear()
		_preset_ids.clear()
		for c_id in GameState.clubs.keys():
			var c: Club = GameState.clubs[c_id]
			preset_club_option.add_item("%s (%s)" % [c.name, c.league_id])
			_preset_ids.append(c.id)
		preset_club_option.add_item("Создать свой клуб...")
		_preset_ids.append("__CUSTOM__")

	if start_btn:
		start_btn.pressed.connect(_on_start_pressed)
	if back_btn:
		back_btn.pressed.connect(_on_back_pressed)

func _on_start_pressed() -> void:
	var chosen_mode := "club_owner" if (mode_option == null or mode_option.selected == 0) else "manager"
	var coach_name := coach_input.text if coach_input else "Главный тренер"
	var idx := preset_club_option.selected if preset_club_option else 0
	var selected_id := str(_preset_ids[idx]) if idx >= 0 and idx < _preset_ids.size() else "real_madrid"

	if selected_id == "__CUSTOM__":
		var custom_name := club_name_input.text if club_name_input else "Empire United"
		GameState.create_and_select_custom_club(
			custom_name, "ESP", "ESP_D1", "Мадрид", custom_name + " Arena", 15000000, 68, 51.0
		)
		GameState.mode = chosen_mode
		GameState.coach_name = coach_name.strip_edges() if not coach_name.strip_edges().is_empty() else "Главный тренер"
		GameState.current_year = 2026
		GameState.current_day = 1
		GameState.season_week = 1
	else:
		GameState.start_new_career(chosen_mode, coach_name, selected_id)

	get_tree().change_scene_to_file("res://scenes/ClubView.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
