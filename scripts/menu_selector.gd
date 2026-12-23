extends Control

@onready var player1_button: Button = %Player1
@onready var player2_button: Button = %Player2
@onready var roster: HFlowContainer = %Roster
@onready var selection: Label = %Selection
@onready var fight_button: Button = %Fight
@onready var previews: Array[PanelContainer] = [%PreviewP1, %PreviewP2]

var current_player: int = 0
var choices: Array[StringName] = [&"", &""]

func _ready() -> void:
	preload("res://scripts/selector_tools.gd").new().mount(self)
	player1_button.pressed.connect(_edit_player.bind(0))
	player2_button.pressed.connect(_edit_player.bind(1))
	var first_slot: Button = %Sergio
	first_slot.button_group.pressed.connect(_on_fighter_selected)
	for slot: Button in roster.get_children():
		slot.text = Global.fighter_label(slot.name)
		slot.mouse_entered.connect(_preview_slot.bind(slot))
		slot.focus_entered.connect(_preview_slot.bind(slot))
		slot.mouse_exited.connect(_restore_previews)
		slot.focus_exited.connect(_restore_previews)
	fight_button.pressed.connect(_start_match)
	%BackToMaps.pressed.connect(_return_to_maps)
	_update_menu()
	first_slot.grab_focus()
	
	# Cosas de sonidos (tiene que ir después del grab_focus())
	for btn: Button in [player1_button, player2_button, fight_button, %BackToMaps]:
		btn.pressed.connect(SoundManager.play_menu_sfx_select.bind(btn))
		btn.mouse_entered.connect(SoundManager.play_menu_sfx_select_hover.bind(btn))
		btn.focus_entered.connect(SoundManager.play_menu_sfx_select_hover.bind(btn))
	
	for personaje: Button in roster.get_children():
		# Sin el connect de pressed pq ahí ya suena el otro sonido
		personaje.mouse_entered.connect(SoundManager.play_menu_sfx_select_hover.bind(personaje))
		personaje.focus_entered.connect(SoundManager.play_menu_sfx_select_hover.bind(personaje))

func _edit_player(player: int) -> void:
	current_player = player
	_update_menu()


func _on_fighter_selected(slot: BaseButton) -> void:
	choices[current_player] = slot.name
	SoundManager.play_player_select_sound(slot.name)
	if current_player == 0 and choices[1] == &"":
		current_player = 1
	_update_menu()


func _preview_slot(slot: Button) -> void:
	if not slot.disabled and choices[current_player].is_empty():
		previews[current_player].show_fighter(slot.name)


func _restore_previews() -> void:
	for player in range(previews.size()):
		previews[player].show_fighter(choices[player])


func _update_menu() -> void:
	_restore_previews()
	player1_button.text = _player_label(0)
	player2_button.text = _player_label(1)
	player1_button.set_pressed_no_signal(current_player == 0)
	player2_button.set_pressed_no_signal(current_player == 1)

	for slot: Button in roster.get_children():
		slot.set_pressed_no_signal(slot.name == choices[current_player])

	fight_button.disabled = choices.has(&"")
	if fight_button.disabled:
		selection.text = "Jugador %d, elige tu luchador" % (current_player + 1)
	else:
		selection.text = "Pulsa en un jugador para cambiar su elección"


func _player_label(player: int) -> String:
	var fighter := "Sin elegir" if choices[player] == &"" else Global.fighter_label(choices[player])
	return "Jugador %d\n%s" % [player + 1, fighter]


func _start_match() -> void:
	if fight_button.disabled:
		return

	Global.player1_fighter = choices[0]
	Global.player2_fighter = choices[1]
	fight_button.disabled = true
	var result := get_tree().change_scene_to_file("res://scenes/main.tscn")
	if result != OK:
		fight_button.disabled = false
		selection.text = "No se pudo cargar la arena"


func _return_to_maps() -> void:
	if get_tree().change_scene_to_file("res://scenes/map_selector.tscn") != OK:
		selection.text = "No se pudo abrir el selector de mapas"
