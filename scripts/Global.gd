extends Node

enum Map { BUDAPEST, AULARIO_II }

const MAP_PATHS: Dictionary[Map, String] = {
	Map.BUDAPEST: "res://scenes/mapa_buda.tscn",
	Map.AULARIO_II: "res://assets/escenario/UA_AularioII.glb",
}

const FIGHTER_PATHS: Dictionary[StringName, String] = {
	&"Sergio": "res://scenes/fighter_sergio.tscn",
	&"Iker": "res://scenes/fighter_iker.tscn",
	&"Javi": "res://scenes/fighter_javier.tscn",
}

var selected_map: Map = Map.BUDAPEST
var player1_fighter: StringName = &"Sergio"
var player2_fighter: StringName = &"Javi"


func get_fighter_scene(fighter: StringName) -> PackedScene:
	return load(FIGHTER_PATHS[fighter]) as PackedScene


func get_map_scene() -> PackedScene:
	return load(MAP_PATHS[selected_map]) as PackedScene
