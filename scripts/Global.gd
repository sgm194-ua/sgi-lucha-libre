extends Node

enum Map { BUDAPEST, AULARIO_II }

const MAP_PATHS: Dictionary[Map, String] = {
	Map.BUDAPEST: "res://scenes/arena_budapest.tscn",
	Map.AULARIO_II: "res://scenes/mapa_aulario_ii.tscn",
}

const FIGHTER_PATHS: Dictionary[StringName, String] = {
	&"Sergio": "res://scenes/fighter_sergio.tscn",
	&"Iker": "res://scenes/fighter_iker.tscn",
	&"Javi": "res://scenes/fighter_javier.tscn",
	&"Israel": ("res://scenes/fighter_israel.tscn"),
	&"Samuel": "res://scenes/fighter_samuel.tscn",
}

const MENU_MUSIC := \
  "res://assets/sonidos/musica/nickpanek-hauntsync-style-cosmic-cthulhu-nu-doom-overture-565675.mp3"

const MAP_MUSIC: Dictionary[Map, String] = {
	Map.AULARIO_II: "res://assets/sonidos/musica/the_mountain-metal-doom-317789.mp3",
	Map.BUDAPEST: "res://assets/sonidos/musica/warbringerghesh-abyssal-splitter-580391.mp3",
}

const SFX_MENU_SELECT_HOVER := "res://assets/sonidos/ui/select_hover.ogg"
const SFX_MENU_SELECT := "res://assets/sonidos/ui/select.ogg"

const SOUND_FOLDERS: Dictionary[StringName, String] = {
	# Nota para quién cambie esto.
	# Los nombres de la izquierda son los nombres "artísticos",
	# pero los de la derecha son nombres de carpetas, así que si los vas a 
	# cambiar mira que sigan siendo los nombres de las carpetas de sonidos
	&"Sergio": "sergio",
	&"Iker": "iker",
	&"Javi": "javier",
	&"Israel": "israel",
	&"Samuel": "samuel",
}

var selected_map: Map = Map.BUDAPEST
var player1_fighter: StringName = &"Sergio"
var player2_fighter: StringName = &"Javi"


func get_fighter_scene(fighter: StringName) -> PackedScene:
	return load(FIGHTER_PATHS[fighter]) as PackedScene


func get_map_scene() -> PackedScene:
	return load(MAP_PATHS[selected_map]) as PackedScene


func get_fighter_sound(fighter: StringName, sound: String) -> AudioStream:
	var path := get_fighter_sound_path(fighter, sound)
	if path == "":
		return null
	return load(path) as AudioStream
	
func get_fighter_sound_path(fighter: StringName, sound: String) -> String:
	var path := "res://assets/sonidos/%s/%s.ogg" % [SOUND_FOLDERS[fighter], sound]
	if not ResourceLoader.exists(path):
		return ""
	return path


# Solo presentación. Las claves también identifican los modelos y sonidos.
const FIGHTER_NAMES: Dictionary[StringName, String] = {
	&"Sergio": "Robot",
	&"Iker": "Kirby",
	&"Javi": "Rey Bob Omb",
	&"Israel": "Pandora's actor",
	&"Samuel": "OZ-05",
}


func fighter_label(id: StringName) -> String:
	return FIGHTER_NAMES.get(id, String(id))
