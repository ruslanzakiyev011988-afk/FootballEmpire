extends Control

@onready var title_label: Label = $VBox/TitleLabel
@onready var new_career_btn: Button = $VBox/NewCareerBtn
@onready var continue_btn: Button = $VBox/ContinueBtn
@onready var quick_start_btn: Button = $VBox/QuickStartBtn

func _ready() -> void:
	if title_label:
		title_label.text = "FOOTBALL EMPIRE"
	if new_career_btn:
		new_career_btn.pressed.connect(_on_new_career_pressed)
	if continue_btn:
		var has_save := SaveSystem.has_save() if (SaveSystem and SaveSystem.has_method("has_save")) else false
		continue_btn.disabled = not has_save
		continue_btn.pressed.connect(_on_continue_pressed)
	if quick_start_btn:
		quick_start_btn.pressed.connect(_on_quick_start_pressed)

func _on_new_career_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/CareerSetup.tscn")

func _on_continue_pressed() -> void:
	if SaveSystem and SaveSystem.has_method("load_game"):
		if SaveSystem.load_game(GameState):
			get_tree().change_scene_to_file("res://scenes/ClubView.tscn")

func _on_quick_start_pressed() -> void:
	if GameState:
		if GameState.has_method("load_seed_data"):
			GameState.load_seed_data()
		if GameState.has_method("start_new_career"):
			GameState.start_new_career("club_owner", "Главный тренер", "real_madrid")
	get_tree().change_scene_to_file("res://scenes/ClubView.tscn")
