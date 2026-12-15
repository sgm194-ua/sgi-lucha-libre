
extends Node3D

# Referencias a los luchadores y al HUD.
@onready var player1: Fighter = $Kirby
@onready var player2: Fighter = $ReyBobOmb
@onready var hud: CombatHUD = $HUD


func _ready() -> void:
	hud.set_fighter_names("Iker", "Javi")

	# Conectar cambios de vida al HUD.
	player1.health_changed.connect(hud.update_health)
	player2.health_changed.connect(hud.update_health)

	# Conectar la derrota de cada luchador.
	player1.died.connect(_on_fighter_died)
	player2.died.connect(_on_fighter_died)

	# Conectar el botón de reinicio.
	hud.restart_requested.connect(_on_restart_requested)

	# Inicializar las barras con la vida real.
	hud.update_health(
		player1.player_id,
		player1.health,
		player1.max_health
	)
	hud.update_health(
		player2.player_id,
		player2.health,
		player2.max_health
	)


# Se ejecuta cuando un luchador es derrotado.
func _on_fighter_died(defeated_id: int) -> void:
	if defeated_id == player1.player_id:
		hud.show_game_over(player2.player_id)
	elif defeated_id == player2.player_id:
		hud.show_game_over(player1.player_id)


# Se ejecuta al solicitar el reinicio.
func _on_restart_requested() -> void:
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")


# Controles temporales para comprobar el HUD:
# Tecla 1: quitar 25 HP al jugador 1.
# Tecla 2: quitar 25 HP al jugador 2.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				player1.take_damage(25)
			KEY_2:
				player2.take_damage(25)
