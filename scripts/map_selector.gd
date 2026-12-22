extends Control

const FIGHTER_SELECTOR := "res://scenes/menu_selector.tscn"

@onready var budapest_button: Button = %Budapest
@onready var aulario_button: Button = %AularioII
@onready var feedback: Label = %Feedback


func _ready() -> void:
	preload("res://scripts/selector_tools.gd").new().mount(self)
	budapest_button.pressed.connect(_choose_map.bind(Global.Map.BUDAPEST))
	aulario_button.pressed.connect(_choose_map.bind(Global.Map.AULARIO_II))
	
	var selected_button := budapest_button if Global.selected_map == Global.Map.BUDAPEST else aulario_button
	selected_button.grab_focus()
	
	# Cosas de sonidos (tiene que ir después del grab_focus())
	for btn: Button in [budapest_button, aulario_button]:
		btn.pressed.connect(SoundManager.play_menu_sfx_select.bind(btn))
		btn.mouse_entered.connect(SoundManager.play_menu_sfx_select_hover.bind(btn))
		btn.focus_entered.connect(SoundManager.play_menu_sfx_select_hover.bind(btn))


func _choose_map(map_choice: Global.Map) -> void:
	Global.selected_map = map_choice
	if get_tree().change_scene_to_file(FIGHTER_SELECTOR) != OK:
		feedback.text = "No se pudo abrir el selector de luchadores"
