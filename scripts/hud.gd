class_name CombatHUD
extends CanvasLayer

signal restart_requested

const FIGHTER_SELECTOR := "res://scenes/menu_selector.tscn"

@onready var health_bar_p1: Range = $UI/HealthBarP1
@onready var health_bar_p2: Range = $UI/HealthBarP2
@onready var player_name_p1: Label = %PlayerNameP1
@onready var player_name_p2: Label = %PlayerNameP2
@onready var game_over_panel: Control = $UI/GameOverPanel
@onready var winner_label: Label = %WinnerLabel
@onready var restart_button: Button = %RestartButton
@onready var selector_button: Button = %SelectorButton

var fighter_names: Array[String] = ["Jugador 1", "Jugador 2"]


func _ready() -> void:
	game_over_panel.hide()
	update_health(1, 100, 100)
	update_health(2, 100, 100)
	restart_button.pressed.connect(_on_restart_pressed)
	selector_button.pressed.connect(_on_selector_pressed)


func set_fighter_names(player1_name: String, player2_name: String) -> void:
	player1_name = Global.fighter_label(player1_name)
	player2_name = Global.fighter_label(player2_name)
	fighter_names[0] = player1_name
	fighter_names[1] = player2_name
	player_name_p1.text = "P1   %s" % player1_name
	player_name_p2.text = "P2   %s" % player2_name


func update_health(player_id: int, current: int, maximum: int) -> void:
	var bar: Range
	match player_id:
		1:
			bar = health_bar_p1
		2:
			bar = health_bar_p2
		_:
			push_warning("Jugador desconocido: %d" % player_id)
			return

	bar.max_value = max(1, maximum)
	bar.value = clampi(current, 0, maximum)


func show_game_over(winner_id: int) -> void:
	winner_label.text = "Gana P%d · %s" % [winner_id, fighter_names[winner_id - 1]] if winner_id in [1, 2] else "Fin del combate"
	game_over_panel.show()
	get_tree().paused = true
	restart_button.grab_focus()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	restart_requested.emit()


func _on_selector_pressed() -> void:
	var tree := get_tree()
	var result := tree.change_scene_to_file(FIGHTER_SELECTOR)
	if result == OK:
		tree.paused = false
	else:
		push_error("No se pudo abrir el selector de luchadores: %s" % error_string(result))
