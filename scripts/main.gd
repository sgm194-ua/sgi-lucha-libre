
extends Node3D

@onready var hud: CombatHUD = $HUD

var player1: Fighter
var player2: Fighter

var combat_finished: bool = false


func _ready() -> void:
	# Conectar el botón de reinicio.
	hud.restart_requested.connect(_on_restart_requested)

	# Localizar los dos luchadores.
	for node in get_tree().get_nodes_in_group("fighters"):
		if node is Fighter:
			if node.player_id == 1:
				player1 = node
			elif node.player_id == 2:
				player2 = node

	# Comprobar que existen ambos jugadores.
	if player1 == null or player2 == null:
		push_error("No se han encontrado los dos luchadores.")
		return

	# Conectar las señales de vida.
	player1.health_changed.connect(hud.update_health)
	player2.health_changed.connect(hud.update_health)

	# Conectar las señales de derrota.
	player1.died.connect(_on_fighter_died)
	player2.died.connect(_on_fighter_died)

	# Inicializar el HUD con la vida real de los jugadores.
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


# Gestionar la derrota de un luchador.
func _on_fighter_died(defeated_id: int) -> void:
	if combat_finished:
		return

	combat_finished = true

	if defeated_id == 1:
		hud.show_game_over(2)
	elif defeated_id == 2:
		hud.show_game_over(1)


# Reiniciar el combate.
func _on_restart_requested() -> void:
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")
