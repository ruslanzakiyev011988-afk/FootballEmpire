extends Control

const CLUB_SCENE_PATHS := [
	"res://scenes/ClubView.tscn",
	"res://Scenes/ClubView.tscn",
	"res://ClubView.tscn"
]
const BG_IMAGE_PATHS := [
	"res://assets/bg_stadium.png",
	"res://assets/bg_stadium.jpg",
	"res://assets/bg_stadium.webp"
]

var _root_vbox: VBoxContainer
var _status_label: Label
var _coach_input: LineEdit
var _mode_option: OptionButton

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("ensure_world_ready"):
		gs.ensure_world_ready(false)
	_build_menu_ui()
	_refresh_menu_status()

func _load_bg_texture() -> Texture2D:
	for p in BG_IMAGE_PATHS:
		var path_str := str(p)
		if ResourceLoader.exists(path_str):
			var res = ResourceLoader.load(path_str)
			if res is Texture2D:
				return res
	return null

func _build_menu_ui() -> void:
	for child in get_children():
		child.visible = false

	var base_bg := ColorRect.new()
	base_bg.color = Color(0.05, 0.08, 0.12, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(base_bg)

	var tex := _load_bg_texture()
	if tex != null:
		var bg_tex := TextureRect.new()
		bg_tex.texture = tex
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.07, 0.11, 0.70)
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
	_root_vbox.add_theme_constant_override("separation", 20)
	scroll.add_child(_root_vbox)

	var title := Label.new()
	title.text = "FOOTBALL EMPIRE  v0.2.0"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
	title.add_theme_font_size_override("font_size", 50)
	_root_vbox.add_child(title)

	_status_label = Label.new()
	_status_label.text = "Готово к старту карьеры"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 34)
	_root_vbox.add_child(_status_label)

	var coach_lbl := Label.new()
	coach_lbl.text = "Имя тренера / руководителя:"
	coach_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coach_lbl.add_theme_font_size_override("font_size", 32)
	_root_vbox.add_child(coach_lbl)

	_coach_input = LineEdit.new()
	_coach_input.text = "Главный тренер"
	_coach_input.custom_minimum_size = Vector2(0, 112)
	_coach_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_input.add_theme_font_size_override("font_size", 34)
	_root_vbox.add_child(_coach_input)

	var mode_lbl := Label.new()
	mode_lbl.text = "Режим карьеры:"
	mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_lbl.add_theme_font_size_override("font_size", 32)
	_root_vbox.add_child(mode_lbl)

	_mode_option = OptionButton.new()
	_mode_option.custom_minimum_size = Vector2(0, 115)
	_mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_option.add_theme_font_size_override("font_size", 34)
	_mode_option.add_item("Владелец клуба (Club Owner)", 0)
	_mode_option.add_item("Главный тренер (Manager)", 1)
	_root_vbox.add_child(_mode_option)

	_root_vbox.add_child(_make_menu_btn("НОВАЯ КАРЬЕРА", Callable(self, "_on_new_career"), Color(0.14, 0.45, 0.24, 0.92)))
	_root_vbox.add_child(_make_menu_btn("ПРОДОЛЖИТЬ СОХРАНЕНИЕ", Callable(self, "_on_load_career"), Color(0.14, 0.28, 0.48, 0.92)))
	_root_vbox.add_child(_make_menu_btn("ОТКРЫТЬ КЛУБ И ЛИГИ", Callable(self, "_on_open_club"), Color(0.20, 0.24, 0.34, 0.92)))
	_root_vbox.add_child(_make_menu_btn("ПЕРЕЗАГРУЗИТЬ БАЗУ ЛИГ", Callable(self, "_on_reset_world"), Color(0.30, 0.20, 0.14, 0.92)))

func _make_menu_btn(caption: String, cb: Callable, tint: Color) -> Button:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = Color(0.95, 0.82, 0.36, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(18)

	var hover := style.duplicate()
	hover.bg_color = tint.lightened(0.12)

	var btn := Button.new()
	btn.text = caption
	btn.disabled = false
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 145)
	btn.add_theme_font_size_override("font_size", 40)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.pressed.connect(cb)
	return btn

func _refresh_menu_status() -> void:
	var ss := get_node_or_null("/root/SaveSystem")
	var has_s := false
	if ss != null and ss.has_method("has_save"):
		has_s = bool(ss.has_save())

	var gs := get_node_or_null("/root/GameState")
	var l_cnt := 0
	var c_cnt := 0
	if gs != null:
		if "leagues" in gs and gs.leagues is Array:
			l_cnt = gs.leagues.size()
		if "clubs" in gs and gs.clubs is Dictionary:
			c_cnt = gs.clubs.size()

	var save_txt := "Сохранение найдено" if has_s else "Сохранений пока нет"
	_status_label.text = "%s | Лиг: %d | Клубов: %d" % [save_txt, l_cnt, c_cnt]

func _selected_mode() -> String:
	if _mode_option != null and _mode_option.selected == 1:
		return "manager"
	return "club_owner"

func _coach_text() -> String:
	if _coach_input != null and not _coach_input.text.strip_edges().is_empty():
		return _coach_input.text.strip_edges()
	return "Главный тренер"

func _on_new_career() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_method("load_seed_data"):
			gs.load_seed_data()
		var club_id := str(gs.active_club_id) if "active_club_id" in gs else ""
		if gs.has_method("start_new_career"):
			gs.start_new_career(_selected_mode(), _coach_text(), club_id)
	_go_to_club()

func _on_load_career() -> void:
	var gs := get_node_or_null("/root/GameState")
	var ss := get_node_or_null("/root/SaveSystem")
	if gs == null or ss == null or not ss.has_method("load_game"):
		_status_label.text = "Система сохранений недоступна."
		return
	var ok := bool(ss.load_game(gs))
	if ok:
		_go_to_club()
	else:
		_status_label.text = "Нет сохранённой карьеры. Нажмите «НОВАЯ КАРЬЕРА»."

func _on_open_club() -> void:
	_go_to_club()

func _on_reset_world() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("load_seed_data"):
		gs.load_seed_data()
	_refresh_menu_status()
	_status_label.text = "Мир лиг и клубов пересоздан!"

func _go_to_club() -> void:
	for p in CLUB_SCENE_PATHS:
		var path_str := str(p)
		if ResourceLoader.exists(path_str):
			var err := get_tree().change_scene_to_file(path_str)
			if err == OK:
				return
	_status_label.text = "Сцена клуба не найдена!"
