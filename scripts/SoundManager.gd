extends Node

const MUSIC_VOLUME_DB := -30.0	# Volumen normal de la música
const SILENT_DB := -60.0		# Volumen "apagado" durante el fade
const FADE_TIME := 0.8			# Tiempo (s) a cada mitad del fade

var _audio_player := AudioStreamPlayer.new()
var _current_path := ""
var _tween: Tween		# Se usa para el fade

var _sfx_player := AudioStreamPlayer.new()
var _player_sfx_player := AudioStreamPlayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Para que no se pause con el juego
	_audio_player.volume_db = MUSIC_VOLUME_DB
	add_child(_audio_player)
	add_child(_sfx_player)
	add_child(_player_sfx_player)

func _play_sfx(sfx_path: String, player: AudioStreamPlayer=_sfx_player) -> void:
	var stream := load(sfx_path) as AudioStream
	if stream == null:
		return
	player.stream = stream
	player.play()

func play_menu_sfx_select(btn: Button) -> void:
	if btn.disabled:
		return
	_play_sfx(Global.SFX_MENU_SELECT)

func play_menu_sfx_select_hover(btn: Button) -> void:
	if btn.disabled:
		return
	_play_sfx(Global.SFX_MENU_SELECT_HOVER)

func play_player_select_sound(fighter: StringName) -> void:
	
	if fighter == &"Samuel":
		_player_sfx_player.volume_db = -9.0
	else:
		_player_sfx_player.volume_db = 0.0
	_play_sfx(Global.get_fighter_sound_path(fighter, "select"), _player_sfx_player)


func play_music(path: String) -> void:
	if path == _current_path and _audio_player.playing:
		return  # Para que no vuelva a empezar una canción al cambiar de menú
	var stream := load(path) as AudioStream
	if stream == null:
		return
	
	if stream is AudioStreamMP3:
		stream.loop = true
	_current_path = path
	
	if _tween:
		_tween.kill()
	_tween = create_tween()
	
	if _audio_player.playing:
		# Baja el volumen a la canción actual antes de cambiarla
		_tween.tween_property(_audio_player, "volume_db", SILENT_DB, FADE_TIME)
		# También baja el volumen al efecto select de cada jugador al entrar al mapa
		_tween.tween_property(_player_sfx_player, "volume_db", SILENT_DB, FADE_TIME)
	else:
		_audio_player.volume_db = SILENT_DB
	_tween.tween_callback(_start_stream.bind(stream))
	_tween.tween_property(_audio_player, "volume_db", MUSIC_VOLUME_DB, FADE_TIME)


func _start_stream(stream: AudioStream) -> void:
	_audio_player.stream = stream
	_audio_player.play()


func stop_music() -> void:
	_current_path = ""
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_audio_player, "volume_db", SILENT_DB, FADE_TIME)
	_tween.tween_callback(_audio_player.stop)
