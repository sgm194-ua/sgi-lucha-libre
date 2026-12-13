extends PanelContainer

const FRONT_ANGLES: Dictionary[StringName, float] = {
	&"Sergio": -1.35,
	&"Samuel": -1.0,
}

const RIGHT_PANEL_OFFSETS: Dictionary[StringName, Vector3] = {
	&"Sergio": Vector3(-0.05, 0, 0),
	&"Javi": Vector3(-0.12, 0.08, 0),
	&"Samuel": Vector3(-0.15, 0, 0),
}

const LEFT_PANEL_OFFSETS: Dictionary[StringName, Vector3] = {
	&"Sergio": Vector3(0.43, 0, 0),
	&"Javi": Vector3(0.10, 0.08, 0),
}

@export var inward_turn: float = 0.30

@onready var model_root: Node3D = $Content/Render/Viewport/ModelRoot
@onready var camera: Camera3D = $Content/Render/Viewport/Camera
@onready var placeholder: Label = $Content/Placeholder
@onready var render: SubViewportContainer = $Content/Render

var shown_fighter: StringName


func show_fighter(fighter: StringName) -> void:
	if shown_fighter == fighter or not camera.is_inside_tree():
		return
	shown_fighter = fighter
	for child in model_root.get_children():
		model_root.remove_child(child)
		child.queue_free()

	placeholder.visible = fighter.is_empty()
	render.visible = not placeholder.visible
	if fighter.is_empty():
		return

	var scene := Global.get_fighter_scene(fighter)
	var instance := scene.instantiate()
	var model := instance.get_node("Model") as Node3D
	instance.remove_child(model)
	instance.free()
	model.rotation.y = float(FRONT_ANGLES.get(fighter, -PI / 2.0)) + inward_turn
	model_root.add_child(model)

	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null:
		for animation in player.get_animation_list():
			if animation.to_lower() == "idle":
				player.play(animation)
				player.advance(0.0)
				break

	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree() and mesh.mesh != null:
			var box := mesh.global_transform * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)

	var offsets := LEFT_PANEL_OFFSETS if inward_turn > 0 else RIGHT_PANEL_OFFSETS
	var center: Vector3 = bounds.get_center() + offsets.get(fighter, Vector3.ZERO)
	camera.position = Vector3(center.x, center.y + 0.12, center.z + 8.0)
	camera.look_at(center)
	camera.size = clampf(bounds.size.y * 1.32, 2.4, 3.2)
