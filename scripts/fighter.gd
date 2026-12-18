class_name Fighter
extends CharacterBody3D

const BACKWARD_WALK_STATE := &"walk_backward"

@export var attack_sound_on_impact: bool = false

@onready var sfx_attack1: AudioStreamPlayer3D = $SfxAttack1
@onready var sfx_attack2: AudioStreamPlayer3D = $SfxAttack2
@onready var sfx_death: AudioStreamPlayer3D = $SfxDeath
@onready var sfx_walk: AudioStreamPlayer3D = $SfxWalk
@onready var sfx_jump: AudioStreamPlayer3D = $SfxJump
@onready var sfx_land: AudioStreamPlayer3D = $SfxLand

@export var player_id: int = 1		# Esto puede valer 1 o 2
@export var speed: float = 5.0
@export var jump_velocity: float = 6.0
@export var gravity: float = 20.0
@export var max_health: int = 100

# Tiempo que dura la mezcla de animaciones al cambiar de una a otra (en segundos)
@export var animation_crossfade_time: float = 0.1
@export var reverse_walk_when_retreating: bool = false

@export_group("Ataques")	# Tiempos en segundos.
# Ataque 1: rápido y flojo.
@export var attack1_damage: int = 8
@export var attack1_startup: float = 0.10
@export var attack1_active: float = 0.15
@export var attack1_recovery: float = 0.20
# Ataque 2: lento y fuerte. 
@export var attack2_damage: int = 14
@export var attack2_startup: float = 0.20
@export var attack2_active: float = 0.20
@export var attack2_recovery: float = 0.35
@export var attack_reach: float = 1	# Alcance del golpe
@export var attack_height: float = 0.5	# Grosor vertical de la caja
@export var attack_offset_y: float = 0.2	# Sube (+) o baja (-) la caja
@export var attack1_knockback_multiplier: float = 1.0	# Retroceso del golpe normal
@export var attack2_knockback_multiplier: float = 1.75	# Retroceso del golpe fuerte

@export_group("Reacciones")
@export var hit_stun_time: float = 0.35
@export var knockback_force: float = 4.0
@export_range(0.0, 1.0) var block_damage_multiplier: float = 0.2
@export var slide_off_speed: float = 6.0	# Fuerza para resbalar de la cabeza del rival

signal health_changed(player_id: int, current: int, maximum: int)
signal died(player_id: int)				# main.gd deberá escuchar esto para mostrar el Game Over

enum State { IDLE, WALK, JUMP, ATTACK, BLOCK, HIT, KO, VICTORY }

var health: int
var facing: int = 1		# -1 es mirar hacia -Z (izquierda), 1 es mirar hacia +Z (derecha)
var state: State = State.IDLE

var _state_time: float = 0.0
var _attack: Dictionary = {}
var _hit_targets: Array[Fighter] = []	# Puede pegar a varios a la vez??
var _initial_jump_done: bool = false         # Para que no suene el sonido land al inicio

@onready var model: Node3D = $Model
@onready var hitbox: Area3D = $AttackHitbox
@onready var hitbox_shape: CollisionShape3D = $AttackHitbox/CollisionShape3D
@onready var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
var _playback: AnimationNodeStateMachinePlayback
var _attack_node: AnimationNodeAnimation
var _attack2_node: AnimationNodeAnimation
var _animation_tree: AnimationTree
var _has_backward_walk: bool = false
var _walking_backward: bool = false
var _victory_has_animation: bool = false
@export var victory_jumps: int = 3	# Saltos de celebración si no tiene animación victory
var _victory_jumps_done: int = 0
var _model_base_basis: Basis
@export var block_crouch_scale: float = 0.99	# Cuánto se agacha al cubrirse
var _block_tween: Tween
var _block_amount: float = 0.0

func _ready() -> void:
	_load_sounds()
	_model_base_basis = model.transform.basis
	health = max_health
	add_to_group("fighters")
	axis_lock_linear_x = true	# Para el 2.5D (solo se mueve en el plano ZY (arriba/abajo/izq/dcha)
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	_setup_hitbox()
	_set_hitbox_active(false)
	_setup_animation_tree()
	# call_deferred se ejecuta después de las físicas etc.
	health_changed.emit.call_deferred(player_id, health, max_health)

func _load_sounds() -> void:
	var fighter_name: StringName = Global.player1_fighter
	if player_id==2:
		fighter_name = Global.player2_fighter
	
	# Esto funciona pq main.gd asigna el id antes de hacer add_child
	sfx_attack1.stream = Global.get_fighter_sound(fighter_name, "attack1")
	sfx_attack2.stream = Global.get_fighter_sound(fighter_name, "attack2")
	sfx_death.stream = Global.get_fighter_sound(fighter_name, "death")
	sfx_jump.stream = Global.get_fighter_sound(fighter_name, "jump")
	sfx_walk.stream = Global.get_fighter_sound(fighter_name, "walk")
	sfx_land.stream = Global.get_fighter_sound(fighter_name, "land")
	# Esto hace falta para que el sonido de K.O. no se pare a mitad
	sfx_death.process_mode = Node.PROCESS_MODE_ALWAYS

func _setup_hitbox() -> void:
	var height := 1.0
	var body_shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if body_shape:
		height = body_shape.position.y
	
	var box := BoxShape3D.new()
	box.size = Vector3(attack_reach, attack_height, 1.0)
	hitbox_shape.shape = box
	hitbox_shape.transform = Transform3D.IDENTITY
	
	# Delante del personaje (+X local)
	hitbox.transform = Transform3D.IDENTITY
	hitbox.position = Vector3(attack_reach / 2.0, height + attack_offset_y, 0.0)
	
	hitbox.monitoring = true
	hitbox.collision_mask = 0xFFFFFFFF

func _setup_animation_tree() -> void:
	if anim == null:
		return
	
	var machine := AnimationNodeStateMachine.new()
	var names: Array[String] = []
	
	# Un estado por cada animación que exista
	for wanted in ["idle", "walk", "jump", "attack", "attack2", "block", "hit", "ko", "victory"]:
		var real := _resolve_animation(wanted)
		if real.is_empty() or real in names:
			continue
		var node := AnimationNodeAnimation.new()
		node.animation = real
		if wanted == "attack" or wanted == "attack2":
			node.use_custom_timeline = true
			node.stretch_time_scale = true
			node.loop_mode = Animation.LOOP_NONE
			if wanted == "attack":
				_attack_node = node
			else:
				_attack2_node = node
		machine.add_node(real, node)
		names.append(real)
		if wanted == "walk" and reverse_walk_when_retreating:
			var backward := AnimationNodeAnimation.new()
			backward.animation = real
			backward.play_mode = AnimationNodeAnimation.PLAY_MODE_BACKWARD
			machine.add_node(BACKWARD_WALK_STATE, backward)
			names.append(String(BACKWARD_WALK_STATE))
			_has_backward_walk = true
	
	# Transiciones con mezcla entre todos los estados
	for a in names:
		for b in names:
			if a != b:
				var transition := AnimationNodeStateMachineTransition.new()
				transition.xfade_time = animation_crossfade_time
				machine.add_transition(a, b, transition)
	
	var tree := AnimationTree.new()
	_animation_tree = tree
	tree.tree_root = machine
	anim.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(anim)
	tree.active = true
	_playback = tree.get("parameters/playback")
	
	var idle := _resolve_animation("idle")
	if not idle.is_empty():
		_playback.start(idle)

func play_sound(sfx: AudioStreamPlayer3D, check_playing: bool=true,
				check_conflicting_sounds: bool=true) -> void:
	if sfx.stream == null or (check_playing and sfx.playing):
		return
	if check_conflicting_sounds:
		if sfx == sfx_jump:
			if sfx_land.playing:
				sfx_land.stop()
			if sfx_walk.playing:
				sfx_walk.stop()
		if sfx == sfx_attack1 or sfx == sfx_attack2:
			if sfx_land.playing:
				sfx_land.stop()
			if sfx_walk.playing:
				sfx_walk.stop()
	sfx.play()

func _physics_process(delta: float) -> void:
	var was_on_floor: bool = is_on_floor()
	_apply_gravity(delta)
	_handle_state(delta)
	
	move_and_slide()
	# No va a sonar nada si no hay animación de land
	if is_on_floor() and not was_on_floor:
		if _initial_jump_done:
			play_sound(sfx_land, false)
		else:
			_initial_jump_done = true
	_slide_off_rival(delta)

func _slide_off_rival(delta: float) -> void:
	# Mira qué hay justo debajo, sin mover al personaje
	var collision := move_and_collide(Vector3.DOWN * 0.1, true)
	if collision == null:
		return
	
	var below := collision.get_collider() as Fighter
	if below == null or global_position.y < below.global_position.y + 0.3:
		return
	
	# Hacia el lado en el que ya está
	var dir := signf(global_position.z - below.global_position.z)
	if dir == 0.0:
		dir = -float(facing)
	
	var push := Vector3(0.0, 0.0, dir * slide_off_speed * delta)
	move_and_collide(push)
	below.move_and_collide(-push)	# Así funciona también junto a una pared

func _handle_state(delta: float) -> void:
	match state:
		State.KO:
			velocity.z = move_toward(velocity.z, 0.0, speed * 4.0 * delta)
		State.HIT:
			_state_time -= delta
			velocity.z = move_toward(velocity.z, 0.0, speed * 2.0 * delta)
			if _state_time <= 0.0:
				_change_state(State.IDLE)
		State.ATTACK:
			_update_attack(delta)
			velocity.z = move_toward(velocity.z, 0.0, speed * 6.0 * delta)
		State.VICTORY:
			_face_rival()
			velocity.z = move_toward(velocity.z, 0.0, speed * 6.0 * delta)
			# Sin animación de victoria, salta un número fijo de veces
			if not _victory_has_animation and is_on_floor() and _victory_jumps_done < victory_jumps:
				velocity.y = jump_velocity
				_victory_jumps_done += 1
		_:
			_face_rival()
			_handle_actions()

# Construye el nombre de la acción según el jugador: p1_left, p2_left, etc.
# se usa directamente como _action("left"), etc.
func _action(action_name: String) -> String:
	return "p%d_%s" % [player_id, action_name]

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

func _handle_jump() -> void:
	if is_on_floor() and Input.is_action_just_pressed(_action("up")):
		velocity.y = jump_velocity
		play_sound(sfx_jump, false)

func _handle_movement() -> int:
	var dir: float = Input.get_axis(_action("left"), _action("right"))
	
	if absf(dir) > 0.01:
		velocity.z = dir * speed
	else:
		velocity.z = move_toward(velocity.z, 0.0, speed * 10.0 * get_physics_process_delta_time())
	
	return float(signf(dir))

func _handle_actions() -> void:
	var on_floor := is_on_floor()
	
	# Cubrirse
	if on_floor and Input.is_action_pressed(_action("down")):
		velocity.z = 0.0
		_change_state(State.BLOCK)
		return
	
	# Ataques
	if Input.is_action_just_pressed(_action("attack1")):
		_start_attack(1)
		return
	if Input.is_action_just_pressed(_action("attack2")):
		_start_attack(2)
		return
	
	_handle_jump()
	var dir: int = _handle_movement()
	
	if not on_floor:
		_change_state(State.JUMP)
	elif absf(dir) > 0.01:
		# Solo cambia al estado de caminar si está en el suelo
		# Si está en el aire puede moverse pero sigue en estado JUMP
		var backward := _has_backward_walk and dir != facing
		var changed_direction := _walking_backward != backward
		_walking_backward = backward
		_change_state(State.WALK, changed_direction)
		play_sound(sfx_walk, true)
	else:
		_change_state(State.IDLE)

func _get_rival() -> Fighter:
	for node in get_tree().get_nodes_in_group("fighters"):
		if node != self and node is Fighter:
			return node
	return null

func _face_rival() -> void:
	var rival: Fighter = _get_rival()
	if rival == null:
		return
	
	var diff := rival.global_position.z - self.global_position.z
	if absf(diff) < 0.05:
		return
	
	# Se rota el nodo raíz para que AttackHitbox gire con el personaje
	if diff > 0.0:
		facing = 1
		rotation.y = -PI / 2.0
	else:
		facing = -1
		rotation.y = PI / 2.0

func _start_attack(type: int) -> void:
	if type == 1:
		_attack = {
			"animation": "attack",
			"damage": attack1_damage,
			"knockback": attack1_knockback_multiplier,
			"startup": attack1_startup,
			"active": attack1_active,
			"recovery": attack1_recovery,
		}
		if not attack_sound_on_impact:
			play_sound(sfx_attack1, true)
	else:
		_attack = {
			"animation": "attack2",
			"damage": attack2_damage,
			"knockback": attack2_knockback_multiplier,
			"startup": attack2_startup,
			"active": attack2_active,
			"recovery": attack2_recovery,
		}
		if not attack_sound_on_impact:
			play_sound(sfx_attack2, true)
	
	_hit_targets.clear()
	_change_state(State.ATTACK, true)
	if is_on_floor():
		velocity.z = 0.0
	var total_time: float = _attack.startup + _attack.active + _attack.recovery
	if _attack_node:
		_attack_node.timeline_length = total_time
	if _attack2_node:
		_attack2_node.timeline_length = total_time

func _update_attack(delta: float) -> void:
	var previous_time := _state_time
	_state_time += delta
	var startup: float = _attack.startup
	if attack_sound_on_impact and previous_time < startup and _state_time >= startup:
		var sound := sfx_attack2 if _attack.animation == "attack2" else sfx_attack1
		play_sound(sound, false)
	var active_end: float = startup + _attack.active
	var total: float = active_end + _attack.recovery
	
	# El hitbox solo se activa durante los frames "active" del golpe
	_set_hitbox_active(_state_time >= startup and _state_time < active_end)
	
	if _state_time >= total:
		_set_hitbox_active(false)
		_change_state(State.IDLE)

func _set_hitbox_active(active: bool) -> void:
	hitbox_shape.set_deferred("disabled", not active)

func _on_hitbox_body_entered(body: Node3D) -> void:
	if body == self or (not (body is Fighter)):
		return		# No se pega a sí mismo xd
	if body in _hit_targets:
		return		# Para que cada golpe solo haga daño una vez por ataque
	_hit_targets.append(body)
	body.take_damage(_attack.damage, global_position, _attack.knockback)

func take_damage(amount: int, attacker_position: Vector3 = Vector3.ZERO, knockback_multiplier: float = 1.0) -> void:
	if state == State.KO:
		return
	
	if state == State.BLOCK:
		# No se comprueba que amount no sea negativo pero no debería pasar
		amount = int(ceil(amount * block_damage_multiplier))
	
	if not _lose_health(amount):
		return
	
	if state != State.BLOCK:
		_set_hitbox_active(false)
		
		# push contiene el signo del knockback
		var push := signf(global_position.z - attacker_position.z)
		velocity.z = push * knockback_force * knockback_multiplier
		_change_state(State.HIT, true)
		_state_time = hit_stun_time			# En el estado HIT cuenta hacia atrás

func recover_from_water(landing: Vector3, damage: int) -> void:
	global_position = landing
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	if _lose_health(damage):
		_set_hitbox_active(false)
		_change_state(State.IDLE, true)


func _lose_health(amount: int) -> bool:
	health = maxi(health - amount, 0)
	health_changed.emit(player_id, health, max_health)
	if health == 0:
		_ko()
	return health > 0


func _ko() -> void:
	_set_hitbox_active(false)
	play_sound(sfx_death, true)
	if _animation_tree != null:
		_animation_tree.process_mode = Node.PROCESS_MODE_ALWAYS
	_change_state(State.KO, true)
	if anim == null or _resolve_animation("ko").is_empty():
		_fall_over()
	died.emit(player_id)

func _fall_over() -> void:
	if _block_tween:
		_block_tween.kill()
	model.position.y += 0.1
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)	# Sigue funcionando con el juego pausado
	tween.tween_method(_set_model_tilt, 0.0, PI / 2.0, 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _set_model_tilt(angle: float) -> void:
	# Gira el modelo sobre el eje Z, respetando su orientación original
	model.transform.basis = Basis(Vector3.BACK, angle) * _model_base_basis

func _has_animation(anim_name: String) -> bool:
	return anim != null and not _resolve_animation(anim_name).is_empty()

func _set_block_pose(active: bool) -> void:
	if _block_tween:
		_block_tween.kill()
	_block_tween = create_tween()
	_block_tween.tween_method(_apply_block_pose, _block_amount, 1.0 if active else 0.0, 0.08)

func _apply_block_pose(amount: float) -> void:
	_block_amount = amount
	var squash := Basis.from_scale(Vector3(1.0, lerpf(1.0, block_crouch_scale, amount), 1.0))
	var lean := Basis(Vector3.BACK, 0.12 * amount)	# Inclinación hacia atras
	model.transform.basis = lean * squash * _model_base_basis

func celebrate() -> void:
	if state == State.KO or state == State.VICTORY:
		return
	_set_hitbox_active(false)
	_victory_has_animation = anim != null and not _resolve_animation("victory").is_empty()
	if _animation_tree != null:
		_animation_tree.process_mode = Node.PROCESS_MODE_ALWAYS
	_victory_jumps_done = 0
	_change_state(State.VICTORY, true)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _change_state(new_state: State, force: bool = false) -> void:
	if new_state == state and not force:
		return
	if new_state != State.WALK and sfx_walk.playing:
		sfx_walk.stop()
	if state == State.BLOCK and _block_amount > 0.0:
		_set_block_pose(false)
	state = new_state
	_state_time = 0.0
	match state:
		State.IDLE: _play("idle")
		State.WALK:
			if _walking_backward:
				_playback.travel(BACKWARD_WALK_STATE)
			else:
				_play("walk")
		State.JUMP: _play("jump")
		State.ATTACK: _play(_attack.get("animation", "attack"))
		State.BLOCK:
			_play("block")
			if not _has_animation("block"):
				_set_block_pose(true)
		State.HIT: _play("hit")
		State.KO: _play("ko")
		State.VICTORY:
			if _victory_has_animation:
				_play("victory")

func _play(anim_name: String) -> void:
	if anim == null:
		return
	
	# Animaciones de reserva por si alguna falta.
	var fallback := {"jump": "idle", "attack2": "attack", "ko": "hit"}
	
	# Buscar la animación ignorando mayúsculas y minúsculas.
	var resolved_name := _resolve_animation(anim_name)
	
	# Si no existe, buscar la animación de reserva.
	if resolved_name.is_empty():
		resolved_name = _resolve_animation(
			fallback.get(anim_name, "idle")
		)
	
	# Si tampoco existe la alternativa, no reproducir nada.
	if resolved_name.is_empty():
		return
	
	if _playback.get_current_node() == resolved_name:
		_playback.start(resolved_name)
	else:
		_playback.travel(resolved_name)


# Resuelve el nombre real de una animación.
func _resolve_animation(anim_name: String) -> String:
	# Priorizar una coincidencia exacta.
	if anim.has_animation(anim_name):
		return anim_name
	
	# Buscar ignorando mayúsculas y minúsculas.
	for available_name in anim.get_animation_list():
		if available_name.to_lower() == anim_name.to_lower():
			return available_name
	
	return ""
