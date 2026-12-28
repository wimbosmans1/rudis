extends Node
## Job 27 + Job 53: persistent player settings in user://settings.cfg (section "rudis").
##   music_enabled  : bool, default true
##   sfx_enabled    : bool, default true
##   violence       : int, BloodFx.Level (0=Family Friendly, 1=Medium No Blood, 2=Full Historical)
##   violence_mode  : String ("family_friendly", "medium", "full"), default "full"
## Loaded once at startup (autoload "Settings") and saved immediately whenever
## a value changes. Other keys in the file are kept.

const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "rudis"
const KEY_MUSIC := "music_enabled"
const KEY_SFX := "sfx_enabled"
const KEY_VIOLENCE := "violence"
const KEY_VIOLENCE_MODE := "violence_mode"
## Job 45: terminology toggle. false = plain English (default), true = Latin terms.
const KEY_LATIN_TERMS := "use_latin_terms"

signal music_changed(enabled: bool)
signal sfx_changed(enabled: bool)
signal violence_changed(level: int)
## Job 45: emitted whenever the English / Latin terminology mode changes.
signal terms_changed(use_latin: bool)

var music_enabled := true
var sfx_enabled := true
var violence_level: int = BloodFx.DEFAULT_LEVEL
var violence_mode: String = BloodFx.mode_of(BloodFx.DEFAULT_LEVEL)
## Job 45: false = plain English labels (default), true = original Latin terms.
var use_latin_terms := false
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
	violence_level = BloodFx.DEFAULT_LEVEL
	violence_mode = BloodFx.mode_of(violence_level)
	use_latin_terms = false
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
	violence_mode = BloodFx.mode_of(violence_level)
	var lt: Variant = cfg.get_value(SETTINGS_SECTION, KEY_LATIN_TERMS, false)
	if typeof(lt) == TYPE_BOOL:
		use_latin_terms = lt


func save_settings() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.load(path)  # keep any other keys; a missing file is fine
	cfg.set_value(SETTINGS_SECTION, KEY_MUSIC, music_enabled)
	cfg.set_value(SETTINGS_SECTION, KEY_SFX, sfx_enabled)
	cfg.set_value(SETTINGS_SECTION, KEY_VIOLENCE, violence_level)
	cfg.set_value(SETTINGS_SECTION, KEY_VIOLENCE_MODE, violence_mode)
	cfg.set_value(SETTINGS_SECTION, KEY_LATIN_TERMS, use_latin_terms)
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
	violence_level = clampi(level, BloodFx.Level.FAMILY_FRIENDLY, BloodFx.Level.FULL)
	violence_mode = BloodFx.mode_of(violence_level)
	save_settings()
	violence_changed.emit(violence_level)


func set_violence_mode(mode: String) -> void:
	set_violence_level(BloodFx.level_from_mode(mode))


func set_use_latin_terms(on: bool) -> void:
	use_latin_terms = on
	save_settings()
	terms_changed.emit(on)


func toggle_latin_terms() -> void:
	set_use_latin_terms(not use_latin_terms)
