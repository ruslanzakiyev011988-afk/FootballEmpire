extends Control

@onready var score_label: Label = $VBox/ScoreLabel
@onready var log_list: ItemList = $VBox/LogList
@onready var fast_sim_btn: Button = $VBox/ControlsRow/FastSimBtn
@onready var step_15_btn: Button = $VBox/ControlsRow/Step15Btn
@onready var tactic_btn: Button = $VBox/ControlsRow/TacticBtn
@onready var captain_btn: Button = $VBox/ControlsRow/CaptainBtn
@onready var back_btn: Button = $VBox/ControlsRow/BackBtn

var _engine: MatchEngine
var _offside_trap: bool = false
var _tactics := ["balanced", "pressing", "counter_attack", "possession", "defensive"]
var _tactic_idx: int = 0

func _ready() -> void:
	var my_club := GameState.get_active_club()
	var opponent := GameState._pick_opponent(my_club)
	_engine = MatchEngine.new()
	_engine.setup(my_club, opponent, GameState.players)

	if fast_sim_btn:
		fast_sim_btn.pressed.connect(_on_fast_sim_pressed)
	if step_15_btn:
		step_15_btn.pressed.connect(_on_step_15_pressed)
	if tactic_btn:
		tactic_btn.pressed.connect(_on_tactic_pressed)
	if captain_btn:
		captain_btn.pressed.connect(_on_captain_pressed)
	if back_btn:
		back_btn.pressed.connect(_on_back_pressed)

	_refresh_match_ui(_engine.get_snapshot())

func _on_fast_sim_pressed() -> void:
	var snap := _engine.simulate_fast()
	_finalize_if_finished(snap)
	_refresh_match_ui(snap)

func _on_step_15_pressed() -> void:
	var snap := _engine.step_chunk(15)
	_finalize_if_finished(snap)
	_refresh_match_ui(snap)

func _on_tactic_pressed() -> void:
	_tactic_idx = (_tactic_idx + 1) % _tactics.size()
	if _tactic_idx == 0:
		_offside_trap = not _offside_trap
	_engine.set_home_tactic(_tactics[_tactic_idx], _offside_trap)
	_refresh_match_ui(_engine.get_snapshot())

func _on_captain_pressed() -> void:
	_engine.request_captain_idea()
	_refresh_match_ui(_engine.get_snapshot())

func _finalize_if_finished(snap: Dictionary) -> void:
	if not bool(snap.get("finished", false)):
		return
	if GameState.last_match_report.get("finished", false):
		return

	GameState.last_match_report = snap
	var my_club := GameState.get_active_club()
	var hg := int(snap.get("home_goals", 0))
	var ag := int(snap.get("away_goals", 0))

	my_club.played += 1
	my_club.goals_for += hg
	my_club.goals_against += ag
	if hg > ag:
		my_club.won += 1
		my_club.points += 3
	elif hg < ag:
		my_club.lost += 1
	else:
		my_club.drawn += 1
		my_club.points += 1

	GameState.advance_days(7)

func _refresh_match_ui(snap: Dictionary) -> void:
	if score_label:
		score_label.text = "%s %d : %d %s (%d')" % [
			str(snap.get("home_name", "Home")),
			int(snap.get("home_goals", 0)),
			int(snap.get("away_goals", 0)),
			str(snap.get("away_name", "Away")),
			int(snap.get("minute", 0))
		]

	if log_list:
		log_list.clear()
		for ev in snap.get("events", []):
			log_list.add_item(str(ev))

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ClubView.tscn")
