extends Node
## Job 27: persistent player settings in user://settings.cfg (section "rudis").
##   music_enabled  : bool, default true
##   sfx_enabled    : bool, default true
##   violence       : int, BloodFx.Level, default Family-Friendly (same key job 6
##                    already used, so an older saved choice is kept)
## Loaded once at startup (autoload "Settings") and saved immediately whenever
## a value changes. Other keys in the file are kept.

const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "rudis"
const KEY_MUSIC := "music_enabled"
const KEY_SFX := "sfx_enabled"
const KEY_VIOLENCE := "violence"

signal music_changed(enabled: bool)
signal sfx_changed(enabled: bool)
signal violence_changed(level: int)

var music_enabled := true
var sfx_enabled := true
var violence_level: int = BloodFx.Level.FAMILY_FRIENDLY
## Where the settings are read and written (tests may point this elsewhere).
var path := SETTINGS_PATH
## When false nothing is read from or written to disk.
var persist := true


func _ready() -> void:
	load_settings()


func load_settings(from_path: String = "") -> void:
	if not from_path.is_empty():
		path = from_path
	music_enabled = true
	sfx_enabled = true
	violence_level = BloodFx.Level.FAMILY_FRIENDLY
	if not persist:
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var m: Variant = cfg.get_value(SETTINGS_SECTION, KEY_MUSIC, true)
	if typeof(m) == TYPE_BOOL:
		music_enabled = m
	var s: Variant = cfg.get_value(SETTINGS_SECTION, KEY_SFX, true)
	if typeof(s) == TYPE_BOOL:
		sfx_enabled = s
	violence_level = BloodFx.load_saved_level(path)


func save_settings() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.load(path)  # keep any other keys; a missing file is fine
	cfg.set_value(SETTINGS_SECTION, KEY_MUSIC, music_enabled)
	cfg.set_value(SETTINGS_SECTION, KEY_SFX, sfx_enabled)
	cfg.set_value(SETTINGS_SECTION, KEY_VIOLENCE, violence_level)
	cfg.save(path)  # web storage may be unavailable: ignore failure


func set_music_enabled(on: bool) -> void:
	music_enabled = on
	save_settings()
	music_changed.emit(on)


func set_sfx_enabled(on: bool) -> void:
	sfx_enabled = on
	save_settings()
	sfx_changed.emit(on)


func set_violence_level(level: int) -> void:
	violence_level = clampi(level, BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.REALISTIC)
	save_settings()
	violence_changed.emit(violence_level)
