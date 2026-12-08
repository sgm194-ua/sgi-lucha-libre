extends Area3D

@export var fall_damage: int = 10

const SAMPLE_SPACING := 0.08
const LANDING_CLEARANCE := 0.08

@onready var left_spawn: Marker3D = $"../SpawnLeft"
@onready var right_spawn: Marker3D = $"../SpawnRight"
@onready var water_collision: CollisionShape3D = $ResetCollision

var pending: Dictionary[Fighter, Vector3] = {}
var min_z: float = INF
var max_z: float = -INF
var water_level: float


func _ready() -> void:
	var water_shape := water_collision.shape as BoxShape3D
	water_level = water_collision.to_global(Vector3.UP * water_shape.size.y * 0.5).y
	_include_hull($"../Fisher_Boat/HullCollision")
	_include_hull($"../Speed_Boat/HullCollision")
	body_entered.connect(_queue_recovery)


func _include_hull(collision: CollisionShape3D) -> void:
	var hull := collision.shape as ConcavePolygonShape3D
	for vertex in hull.get_faces():
		var z := collision.to_global(vertex).z
		min_z = minf(min_z, z)
		max_z = maxf(max_z, z)


func _queue_recovery(body: Node3D) -> void:
	if body is Fighter and body.health > 0:
		pending[body as Fighter] = body.global_position


func _physics_process(_delta: float) -> void:
	for fighter: Fighter in pending:
		if is_instance_valid(fighter) and fighter.health > 0 and not get_tree().paused:
			var landing := _nearest_landing(fighter, pending[fighter])
			fighter.recover_from_water(landing, fall_damage)
	pending.clear()


func _nearest_landing(fighter: Fighter, fall: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var body_shape := fighter.get_node("CollisionShape3D") as CollisionShape3D
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1

	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = body_shape.shape
	clearance.collision_mask = fighter.collision_mask
	clearance.exclude = [fighter.get_rid()]

	var center := clampf(fall.z, min_z, max_z)
	var lane_x := left_spawn.global_position.x
	var steps := ceili((max_z - min_z) / SAMPLE_SPACING)
	for step in range(steps + 1):
		var distance := step * SAMPLE_SPACING
		var candidates := [center] if step == 0 else [center - distance, center + distance]
		for z: float in candidates:
			if z < min_z or z > max_z:
				continue
			ray.from = Vector3(lane_x, water_level + 8.0, z)
			ray.to = Vector3(lane_x, water_level, z)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < cos(fighter.floor_max_angle):
				continue
			var hull := hit.collider as StaticBody3D
			if hull == null or hull.get_parent() != get_parent():
				continue

			var landing: Vector3 = hit.position + Vector3.UP * LANDING_CLEARANCE
			var fighter_pose := fighter.global_transform
			fighter_pose.origin = landing
			clearance.transform = fighter_pose * body_shape.transform
			if space.intersect_shape(clearance, 1).is_empty():
				return landing

	var left := left_spawn.global_position
	var right := right_spawn.global_position
	return left if absf(fall.z - left.z) <= absf(fall.z - right.z) else right
