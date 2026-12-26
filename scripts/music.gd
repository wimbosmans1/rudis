extends Node
## Job 27: original Roman arena theme (sounds/roman_theme.ogg, made by
## tools/make_roman_music.py), looping seamlessly across the menus, the Ludus
## and the arena. During an active fight it ducks by about 5 dB so sword
## clangs, grunts and crowd cheers stay crisp.
##
## Browsers (iPhone Safari especially) only allow sound after a tap or key
## press, so playback is (re)tried on every tap / key and when the page
## returns, the same way sfx.gd wakes the sound effects.

const THEME := preload("res://sounds/roman_theme.ogg")
## Loudness in the menus / Ludus, and during active arena combat (ASSUMED).
const MENU_DB := -8.0
const DUCK_DB := 5.0
const FADE_SPEED := 12.0  # dB per second

var music_enabled := true
var ducked := false
## True once playback has been requested (for the automatic test).
var started := false

var _player: AudioStreamPlayer
var _level_db := MENU_DB
var _sfx: Node


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = THEME.duplicate()
	stream.loop = true
	_player.stream = stream
	_player.volume_db = MENU_DB
	add_child(_player)
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		music_enabled = settings.music_enabled
		settings.music_changed.connect(set_music_enabled)
	_sfx = get_parent().get_node_or_null("Sfx")
	if music_enabled:
		_start()


func _process(delta: float) -> void:
	if _sfx != null:
		ducked = bool(_sfx.fight_active)
	var target := MENU_DB - (DUCK_DB if ducked else 0.0)
	_level_db = move_toward(_level_db, target, delta * FADE_SPEED)
	_player.volume_db = _level_db
	if music_enabled and started and not _player.playing:
		_player.play()


func _start() -> void:
	started = true
	if not _player.playing:
		_player.play()


func set_music_enabled(on: bool) -> void:
	music_enabled = on
	if on:
		_start()
	else:
		started = false
		_player.stop()


func is_playing() -> bool:
	return _player.playing


func current_db() -> float:
	return _player.volume_db


func target_db() -> float:
	return MENU_DB - (DUCK_DB if ducked else 0.0)


func get_player() -> AudioStreamPlayer:
	return _player


## Retry after the browser unlocks audio on the first user interaction.
func _input(event: InputEvent) -> void:
	if not music_enabled:
		return
	if (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventKey and event.pressed and not event.echo):
		_start()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if music_enabled:
			_start()
