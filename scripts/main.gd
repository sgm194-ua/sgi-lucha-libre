
extends Node3D

const MATCH_JUMP_VELOCITY := 9.0

@export var spawn_match_fighters: bool = true
@export var game_over_delay: float = 1.7	# Segundos entre el K.O. y el cartel de victoria
@export var victory_delay: float = 0.5	# Segundos entre el K.O. y la celebración del ganador

@onready var hud: CombatHUD = $HUD

var player1: Fighter
var player2: Fighter

var combat_finished: bool = false
var fighter_scale: float = 1.0


func _ready() -> void:
	if not spawn_match_fighters:
		hud.hide()
		return

	_mount_map()
	player1 = _spawn_fighter(Global.player1_fighter, 1, $SpawnLeft)
	player2 = _spawn_fighter(Global.player2_fighter, 2, $SpawnRight)
	hud.set_fighter_names(Global.player1_fighter, Global.player2_fighter)
	hud.restart_requested.connect(_on_restart_requested)

	for fighter: Fighter in [player1, player2]:
		fighter.health_changed.connect(hud.update_health)
		fighter.died.connect(_on_fighter_died)
		hud.update_health(fighter.player_id, fighter.health, fighter.max_health)


func _mount_map() -> void:
	var map_scene := Global.get_map_scene()
	SoundManager.play_music(Global.MAP_MUSIC[Global.selected_map])
	if map_scene == null:
		push_error("No se pudo cargar el mapa seleccionado.")
		return

	var mount: Node3D = $BudapestMount if Global.selected_map == Global.Map.BUDAPEST else $AularioMount
	var stage := map_scene.instantiate() as Node3D
	if stage.has_node("WorldEnvironment"):
		$WorldEnvironment.free()
	if stage.has_node("DirectionalLight3D"):
		$DirectionalLight3D.free()
	mount.add_child(stage)

	$Ground.free()
	$Walls.free()
	$Props.free()

	var camera: Camera3D = $Camera3D
	camera.global_position = stage.get_node("CameraPosition").global_position
	camera.look_at(stage.get_node("CameraTarget").global_position, Vector3.UP)
	camera.fov = 66.0

	if Global.selected_map == Global.Map.BUDAPEST:
		camera.fov = 56.0
		var boat_combat: Node3D = stage.get_node("BoatCombat")
		fighter_scale = boat_combat.scale.x
		$SpawnLeft.global_position = boat_combat.get_node("SpawnLeft").global_position
		$SpawnRight.global_position = boat_combat.get_node("SpawnRight").global_position


func _spawn_fighter(selection: StringName, id: int, spawn: Marker3D) -> Fighter:
	var fighter := Global.get_fighter_scene(selection).instantiate() as Fighter
	fighter.name = "Player%d" % id
	fighter.player_id = id
	fighter.transform = spawn.transform
	if Global.selected_map == Global.Map.BUDAPEST:
		fighter.scale *= fighter_scale
		fighter.speed *= fighter_scale
		fighter.gravity *= fighter_scale
		fighter.knockback_force *= fighter_scale
	fighter.jump_velocity = maxf(fighter.jump_velocity, MATCH_JUMP_VELOCITY) * fighter_scale
	add_child(fighter)
	return fighter


# Gestionar la derrota de un luchador.
func _on_fighter_died(defeated_id: int) -> void:
	if combat_finished:
		return

	combat_finished = true

	var winner: Fighter = player2 if defeated_id == 1 else player1

	# Primero se ve caer al derrotado, y después celebra el ganador
	await get_tree().create_timer(victory_delay).timeout
	winner.celebrate()

	# El tiempo que queda hasta el cartel
	await get_tree().create_timer(maxf(game_over_delay - victory_delay, 0.0)).timeout

	if defeated_id == 1:
		hud.show_game_over(2)
	elif defeated_id == 2:
		hud.show_game_over(1)


# Reiniciar el combate.
func _on_restart_requested() -> void:
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")
