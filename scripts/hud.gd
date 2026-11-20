class_name CombatHUD
extends CanvasLayer

# Señal que utilizaremos para solicitar el reinicio al controlador del juego.
signal restart_requested

# Referencias a los elementos visuales.
@onready var health_bar_p1: ProgressBar = $UI/HealthBarP1
@onready var health_bar_p2: ProgressBar = $UI/HealthBarP2

@onready var game_over_panel: Control = $UI/GameOverPanel
@onready var winner_label: Label = $UI/GameOverPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/WinnerLabel
@onready var restart_button: Button = $UI/GameOverPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/RestartButton


func _ready() -> void:
	# El HUD debe seguir funcionando cuando el juego esté pausado.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Ocultar la pantalla de victoria al comenzar.
	game_over_panel.hide()

	# Inicializar las barras de vida.
	update_health(1, 100, 100)
	update_health(2, 100, 100)

	# Conectar el botón de reinicio.
	restart_button.pressed.connect(_on_restart_pressed)


# Actualiza la barra de vida del jugador indicado.
func update_health(player_id: int, current: int, maximum: int) -> void:
	var bar: ProgressBar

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


# Muestra la pantalla de victoria y pausa el combate.
func show_game_over(winner_id: int) -> void:
	match winner_id:
		1:
			winner_label.text = "¡GANA JUGADOR 1!"
		2:
			winner_label.text = "¡GANA JUGADOR 2!"
		_:
			winner_label.text = "¡FIN DEL COMBATE!"

	game_over_panel.show()
	get_tree().paused = true


# Solicita el reinicio de la partida.
func _on_restart_pressed() -> void:
	get_tree().paused = false
	restart_requested.emit()
