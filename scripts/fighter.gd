class_name Fighter
extends CharacterBody3D

@export var player_id: int = 1		# Esto puede valer 1 o 2
@export var speed: float = 5.0
@export var jump_velocity: float = 6.0
@export var gravity: float = 20.0
@export var max_health: int = 100

var health: int
var facing: int = 1		# -1 es mirar hacia -Z (izquierda), 1 es mirar hacia +Z (derecha)

func _ready() -> void:
	health = max_health
	add_to_group("fighters")
	axis_lock_linear_x = true	# Para el 2.5D (solo se mueve en el plano ZY (arriba/abajo/izq/dcha)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_handle_jump()
	_handle_movement()
	_face_rival()		# Esto no estoy seguro si hace falta o no
	move_and_slide()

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

func _handle_movement() -> void:
	# Devuelve -1/+1 según si se ha pulsado izq o dcha
	var dir: int = Input.get_axis(_action("left"), _action("right"))
	velocity.z += dir * speed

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
		facing -1
		rotation.y = PI / 2.0
	
