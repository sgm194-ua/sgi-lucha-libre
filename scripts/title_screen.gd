extends Control

const SELECTOR_PATH := "res://scenes/map_selector.tscn"

@onready var fire: TextureRect = $Fire
@onready var heading: VBoxContainer = $Heading
@onready var title: Label = $Heading/Title
@onready var subtitle: Label = $Heading/Subtitle
@onready var prompt: Label = $Prompt


func _ready() -> void:
	resized.connect(_layout_screen)
	heading.resized.connect(_fit_fire_band)
	fire.resized.connect(_update_fire_scale)
	_layout_screen()
	_fit_fire_band()
	var blink := create_tween().set_loops()
	blink.tween_property(prompt, "modulate:a", 0.0, 0.45)
	blink.tween_property(prompt, "modulate:a", 1.0, 0.45)
	SoundManager.play_music(Global.MENU_MUSIC)


func _layout_screen() -> void:
	title.add_theme_font_size_override("font_size", clampi(roundi(size.x * 0.103), 30, 144))
	subtitle.add_theme_font_size_override("font_size", clampi(roundi(size.x * 0.034), 15, 48))


func _fit_fire_band() -> void:
	fire.offset_bottom = heading.size.y + 36.0
	_update_fire_scale()


func _update_fire_scale() -> void:
	var tile_width := fire.size.y * fire.texture.get_size().aspect() / 0.60
	var fire_material := fire.material as ShaderMaterial
	fire_material.set_shader_parameter("horizontal_tiles", fire.size.x / maxf(tile_width, 1.0))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			if get_tree().change_scene_to_file(SELECTOR_PATH) != OK:
				prompt.text = "No se pudo abrir el selector"
