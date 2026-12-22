extends HBoxContainer

var help := AcceptDialog.new()
var previous: Control


func mount(screen: Control) -> void:
	name = "SelectorTools"
	screen.add_child(self)
	# Reservar espacio en la cabecera incluso si la lista ocupa dos filas.
	var margin := screen.get_node("Margin") as MarginContainer
	margin.add_theme_constant_override("margin_top", 66)
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	offset_left = 22
	offset_right = -22
	offset_top = 12
	var home := _button("Volver al título", _home)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(spacer)
	var guide := _button("Cómo jugar   [F1]", _open_help)
	home.focus_neighbor_right = home.get_path_to(guide)
	guide.focus_neighbor_left = guide.get_path_to(home)
	help.title = "Cómo jugar"
	help.exclusive = true
	help.ok_button_text = "Cerrar"
	add_child(help)
	help.visibility_changed.connect(_restore_focus)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	help.add_child(content)
	content.add_child(_label("Reduce la vida del rival a cero.", Color("ffce79"), 23))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 9)
	content.add_child(grid)
	for row in [
		["Acción", "Jugador 1", "Jugador 2"],
		["Moverse", "A / D", "← / →"],
		["Saltar", "W", "↑"],
		["Bloquear", "S", "↓"],
		["Ataque rápido", "F", "K"],
		["Ataque fuerte", "G", "L"],
	]:
		for i in range(3):
			grid.add_child(_label(row[i], [Color.WHITE, Color("ffa28b"), Color("93ceff")][i], 18))
	content.add_child(_label("Para bloquear, mantén la tecla en el suelo.", Color.WHITE, 16))


func _label(value: String, tint: Color, points: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", tint)
	return label


func _button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(198, 42)
	add_child(button)
	button.pressed.connect(SoundManager.play_menu_sfx_select.bind(button))
	button.pressed.connect(action)
	return button


func _open_help() -> void:
	previous = get_viewport().gui_get_focus_owner()
	help.popup_centered(Vector2i(530, 380))
	help.get_ok_button().grab_focus()


func _restore_focus() -> void:
	if not help.visible and is_instance_valid(previous):
		previous.grab_focus.call_deferred()


func _home() -> void:
	if get_tree().change_scene_to_file("res://scenes/title_screen.tscn") != OK:
		push_error("No se pudo abrir la pantalla de título")


func _unhandled_key_input(event: InputEvent) -> void:
	if help.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		_open_help()
