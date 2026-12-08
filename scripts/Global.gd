extends Node

const FIGHTER_PATHS: Dictionary[StringName, String] = {
	&"Sergio": "res://scenes/fighter_sergio.tscn",
	&"Iker": "res://scenes/fighter_iker.tscn",
	&"Javi": "res://scenes/fighter_javier.tscn",
}

var player1_fighter: StringName = &"Sergio"
var player2_fighter: StringName = &"Javi"


func get_fighter_scene(fighter: StringName) -> PackedScene:
	return load(FIGHTER_PATHS[fighter]) as PackedScene
