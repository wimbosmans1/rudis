extends Node
## Sound effects: a "whoosh" for every swing, a "thud" when a blow lands and
## a metallic "clang" when it is blocked.
##
## Job 25 adds the arena atmosphere:
##  - a warm crowd murmur loop (crowd_ambient.wav) while a fight is running,
##    stopped as soon as the fight ends or a menu / the Ludus opens;
##  - crowd reactions: a cheer on a clean hit (a bigger roar on heavy or
##    signature hits), a disappointed "oooh" on a miss, a short appreciative
##    shout on a block or parry, and a long arena roar at the knock-out;
##  - gladiator vocal grunts: effort grunts when swinging, striking, charging
##    or using a signature move, and pain groans when hit (a heavier groan
##    when falling). Each fighter has its own voice channel, so a pain groan
##    cuts off that fighter's own effort grunt, the same sample never plays
##    twice in a row, and the two fighters have slightly different voices.
##
## The swing, hit, clang and grunt sounds are made by tools/make_sounds.py
## and tools/make_arena_sfx.py (pure maths, no recordings, free to use).
## Since job 28 the crowd sounds are excerpts of real CC0 recordings
## (tools/make_crowd_from_recordings.py, sources in sounds/CREDITS.md).
##
## Browsers (especially Safari on iPhone) only allow sound after the player
## has tapped or pressed a key. Godot switches the sound on at the first tap
## or key press by itself; unlock() is called from the Start button as well
## to make sure it is ready before the first blow.

const SOUNDS := {
	"swing": preload("res://sounds/swing.wav"),
	"hit": preload("res://sounds/hit.wav"),
	"clang": preload("res://sounds/clang.wav"),
}
## Loudness in decibels. 0 = full volume, -6 = about half as loud.
const VOLUME_DB := {"swing": -10.0, "hit": -4.0, "clang": -8.0}
## Job 53: Family-Friendly squeaky toy / balloon / cardboard / boing SFX.
const FF_SOUNDS := {
	"swing": [preload("res://assets/audio/sfx/family_friendly/balloon_swing.wav")],
	"hit": [
		preload("res://assets/audio/sfx/family_friendly/squeak_hit_1.wav"),
		preload("res://assets/audio/sfx/family_friendly/squeak_hit_2.wav"),
	],
	"clang": [preload("res://assets/audio/sfx/family_friendly/cardboard_block.wav")],
	"ko": [preload("res://assets/audio/sfx/family_friendly/comic_ko_boing.wav")],
}
const FF_SOUND_NAMES := {
	"swing": ["balloon_swing"],
	"hit": ["squeak_hit_1", "squeak_hit_2"],
	"clang": ["cardboard_block"],
	"ko": ["comic_ko_boing"],
}
const FF_VOLUME_DB := {"swing": -8.0, "hit": -3.5, "clang": -6.0, "ko": -2.5}
## How many sounds can play at the same moment.
const VOICES := 6

const CROWD_AMBIENT := preload("res://sounds/crowd_ambient.wav")
const CROWD_HIT := [preload("res://sounds/crowd_hit_1.wav"), preload("res://sounds/crowd_hit_2.wav")]
const CROWD_HIT_HEAVY := preload("res://sounds/crowd_hit_3.wav")
const CROWD_MISS := [preload("res://sounds/crowd_miss_1.wav"), preload("res://sounds/crowd_miss_2.wav")]
const CROWD_BLOCK := [preload("res://sounds/crowd_block_1.wav"), preload("res://sounds/crowd_block_2.wav")]
const CROWD_KO := preload("res://sounds/crowd_ko.wav")
const EFFORT_GRUNTS := [
	preload("res://sounds/grunt_effort_1.wav"), preload("res://sounds/grunt_effort_2.wav"),
	preload("res://sounds/grunt_effort_3.wav"), preload("res://sounds/grunt_effort_4.wav"),
	preload("res://sounds/grunt_effort_5.wav"), preload("res://sounds/grunt_effort_6.wav"),
]
const PAIN_GRUNTS := [
	preload("res://sounds/grunt_pain_1.wav"), preload("res://sounds/grunt_pain_2.wav"),
	preload("res://sounds/grunt_pain_3.wav"), preload("res://sounds/grunt_pain_4.wav"),
	preload("res://sounds/grunt_pain_5.wav"), preload("res://sounds/grunt_pain_6.wav"),
]
const KO_GROAN := preload("res://sounds/grunt_ko.wav")

const AMBIENT_DB := -17.0
const CROWD_DB := {"hit": -9.0, "heavy": -6.5, "miss": -10.0, "block": -12.0, "ko": -5.0}
const GRUNT_DB := {"effort": -7.0, "signature": -5.0, "pain": -5.5, "ko": -4.0}
## Random pitch range for grunts (job 25 asks for about 0.91 - 1.11).
const GRUNT_PITCH_MIN := 0.91
const GRUNT_PITCH_MAX := 1.11
## Slight voice difference between the player and the opponent.
const VOICE_TIMBRE := {"player": 0.95, "opponent": 1.06}
## Shortest time between two crowd reactions of the same kind.
const CROWD_GAP := {"hit": 0.35, "miss": 0.6, "block": 0.4}
## A clean hit dealing at least this much damage gets the heavier roar.
const HEAVY_HIT_DAMAGE := 14.0

## Sound effects on/off. Job 27's Options screen will switch this.
var sfx_enabled := true:
	set(value):
		sfx_enabled = value
		if not sfx_enabled:
			_stop_all_effects()

## Job 53: when true (Violence = Family Friendly), plays squeaky/balloon/cardboard/boing SFX.
var family_friendly := false
## Every sound played, for the automatic test.
var played: Array[String] = []
## Specific Family-Friendly SFX played (for tests).
var ff_played: Array[String] = []
## Crowd reactions and grunts played, newest last (for the automatic test).
var crowd_played: Array[String] = []
var grunts_played: Array[String] = []
## True while a fight is running (the ambient crowd only plays then).
var fight_active := false

var _players: Array[AudioStreamPlayer] = []
var _next := 0
## Separate silent player, so waking the sound never cuts off a swing, hit or block.
var _unlock_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _crowd_player: AudioStreamPlayer
var _voice_players := {}
var _voice_kind := {}
var _last_pick := {}
var _last_crowd_time := {}
var _clock := 0.0
var _watched: Array[Fighter] = []
var _last_damage := {}
var _fade := 0.0


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_unlock_player = AudioStreamPlayer.new()
	add_child(_unlock_player)
	_ambient_player = AudioStreamPlayer.new()
	var loop: AudioStreamWAV = CROWD_AMBIENT.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = int(round(loop.get_length() * loop.mix_rate))
	_ambient_player.stream = loop
	_ambient_player.volume_db = -60.0
	add_child(_ambient_player)
	_crowd_player = AudioStreamPlayer.new()
	add_child(_crowd_player)
	_listen_for_return()


func _process(delta: float) -> void:
	_clock += delta
	# Gentle fade in / out of the ambient murmur.
	var want := 1.0 if (fight_active and sfx_enabled) else 0.0
	if not is_equal_approx(_fade, want):
		_fade = move_toward(_fade, want, delta * 2.5)
		if _fade <= 0.0:
			if _ambient_player.playing:
				_ambient_player.stop()
		else:
			if not _ambient_player.playing:
				_ambient_player.play()
			_ambient_player.volume_db = AMBIENT_DB + linear_to_db(maxf(_fade, 0.001))
	elif want > 0.0 and not _ambient_player.playing:
		_ambient_player.play()


## Lets this script listen to a fighter. Called once per fighter by main.gd.
func watch(fighter: Fighter) -> void:
	_watched.append(fighter)
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	_voice_players[fighter] = voice
	fighter.attack_started.connect(func(_kind: int) -> void:
		play("swing")
		if fight_active:
			play_effort_grunt(fighter))
	fighter.got_hit.connect(func(result: String) -> void:
		play("clang" if result == "blocked" else "hit")
		if not fight_active:
			return
		if result == "blocked":
			play_crowd("block")
		else:
			_on_clean_hit.call_deferred(fighter))
	fighter.attack_missed.connect(func() -> void:
		if fight_active:
			play_crowd("miss"))
	fighter.net_landed.connect(func() -> void:
		if fight_active:
			play_crowd("hit"))
	# Sprint 1: the 3rd cut breaks the net (the cuts themselves swing).
	fighter.net_broken.connect(func() -> void:
		play("clang"))
	fighter.clean_weapon_hit.connect(func(_i: Vector2, _a: float, damage: float, _f: bool) -> void:
		_last_damage[fighter] = damage)
	# main.gd marks the fight as over in its own died handler, which may run
	# before this one, so the knock-out sounds are not gated on fight_active.
	fighter.died.connect(func(_f: Fighter) -> void:
		if fight_active or _ended_recently():
			play_pain_grunt(fighter, true)
			play_crowd("ko"))


## Runs right after the blow is resolved, so the damage and a knock-out are known.
func _on_clean_hit(fighter: Fighter) -> void:
	if not fight_active or fighter.is_dead():
		return
	play_crowd("heavy" if _was_heavy_hit(fighter) else "hit")
	play_pain_grunt(fighter, false)


func _was_heavy_hit(victim: Fighter) -> bool:
	var attacker := victim.opponent
	if attacker == null:
		return false
	if attacker.is_using_signature():
		return true
	return float(_last_damage.get(victim, 0.0)) >= HEAVY_HIT_DAMAGE


## Starts / stops the fight atmosphere. Called by main.gd when a fight
## starts, ends, or a menu or the Ludus opens.
func set_fight_active(on: bool) -> void:
	if fight_active and not on:
		_fight_ended_frame = Engine.get_process_frames()
	fight_active = on
	if not on:
		for f in _voice_players:
			var v: AudioStreamPlayer = _voice_players[f]
			if v.playing and String(_voice_kind.get(f, "")) == "effort":
				v.stop()


var _fight_ended_frame := -100


func _ended_recently() -> bool:
	return Engine.get_process_frames() - _fight_ended_frame <= 1


func ambient_playing() -> bool:
	return _ambient_player.playing


## Plays one of the sounds, slightly higher or lower each time so it does
## not sound like a machine gun.
func set_violence_level(level: int) -> void:
	family_friendly = level == BloodFx.Level.FAMILY_FRIENDLY


func play(sound_name: String) -> void:
	if not sfx_enabled:
		return
	played.append(sound_name)
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	if family_friendly and FF_SOUNDS.has(sound_name):
		var list: Array = FF_SOUNDS[sound_name]
		var names: Array = FF_SOUND_NAMES[sound_name]
		var idx := _pick("ff_" + sound_name, list.size())
		ff_played.append(String(names[idx]))
		player.stream = list[idx]
		player.volume_db = float(FF_VOLUME_DB[sound_name])
		player.pitch_scale = randf_range(0.95, 1.06)
		player.play()
		return
	if not SOUNDS.has(sound_name):
		return
	player.stream = SOUNDS[sound_name]
	player.volume_db = VOLUME_DB[sound_name]
	player.pitch_scale = randf_range(0.92, 1.08)
	player.play()


## Picks a sample index that is not the previous one of this group.
func _pick(group: String, count: int) -> int:
	if count <= 1:
		return 0
	var last: int = int(_last_pick.get(group, -1))
	var idx := randi() % count
	if idx == last:
		idx = (idx + 1 + randi() % (count - 1)) % count
	_last_pick[group] = idx
	return idx


## kind: "hit", "heavy", "miss", "block" or "ko".
func play_crowd(kind: String) -> void:
	if not sfx_enabled:
		return
	var gap_key := "hit" if kind == "heavy" else kind
	if CROWD_GAP.has(gap_key):
		var last: float = float(_last_crowd_time.get(gap_key, -100.0))
		if _clock - last < float(CROWD_GAP[gap_key]):
			return
		_last_crowd_time[gap_key] = _clock
	var stream: AudioStream = null
	match kind:
		"hit":
			stream = CROWD_HIT[_pick("crowd_hit", CROWD_HIT.size())]
		"heavy":
			stream = CROWD_HIT_HEAVY
		"miss":
			stream = CROWD_MISS[_pick("crowd_miss", CROWD_MISS.size())]
		"block":
			stream = CROWD_BLOCK[_pick("crowd_block", CROWD_BLOCK.size())]
		"ko":
			stream = CROWD_KO
	if stream == null:
		return
	crowd_played.append(kind)
	# A knock-out roar replaces any smaller reaction still sounding.
	_crowd_player.stream = stream
	_crowd_player.volume_db = float(CROWD_DB[kind])
	_crowd_player.pitch_scale = 1.0 if kind == "ko" or kind == "heavy" else randf_range(0.96, 1.04)
	_crowd_player.play()


func _voice_of(fighter: Fighter) -> AudioStreamPlayer:
	if not _voice_players.has(fighter):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voice_players[fighter] = voice
	return _voice_players[fighter]


func _timbre(fighter: Fighter) -> float:
	if _watched.size() > 0 and fighter == _watched[0]:
		return float(VOICE_TIMBRE["player"])
	return float(VOICE_TIMBRE["opponent"])


## Effort grunt when a fighter swings, strikes, charges or uses a signature.
func play_effort_grunt(fighter: Fighter) -> void:
	if not sfx_enabled:
		return
	var voice := _voice_of(fighter)
	# Do not cut off this fighter's own pain groan with a new effort grunt.
	if voice.playing and String(_voice_kind.get(fighter, "")) != "effort":
		return
	var idx := _pick("effort", EFFORT_GRUNTS.size())
	voice.stream = EFFORT_GRUNTS[idx]
	var signature := fighter.is_using_signature()
	voice.volume_db = float(GRUNT_DB["signature" if signature else "effort"])
	voice.pitch_scale = randf_range(GRUNT_PITCH_MIN, GRUNT_PITCH_MAX) * _timbre(fighter) * (0.94 if signature else 1.0)
	voice.play()
	_voice_kind[fighter] = "effort"
	grunts_played.append("effort_%d" % (idx + 1))


## Pain groan when a fighter is hit; the heavier KO groan when he falls.
## It interrupts that fighter's own effort grunt.
func play_pain_grunt(fighter: Fighter, ko: bool) -> void:
	if not sfx_enabled:
		return
	if family_friendly:
		if ko:
			play("ko")
			grunts_played.append("ko")
		return
	var voice := _voice_of(fighter)
	voice.stop()
	if ko:
		voice.stream = KO_GROAN
		voice.volume_db = float(GRUNT_DB["ko"])
		voice.pitch_scale = randf_range(0.95, 1.05) * _timbre(fighter)
		grunts_played.append("ko")
	else:
		var idx := _pick("pain", PAIN_GRUNTS.size())
		voice.stream = PAIN_GRUNTS[idx]
		voice.volume_db = float(GRUNT_DB["pain"])
		voice.pitch_scale = randf_range(GRUNT_PITCH_MIN, GRUNT_PITCH_MAX) * _timbre(fighter)
		grunts_played.append("pain_%d" % (idx + 1))
	voice.play()
	_voice_kind[fighter] = "ko" if ko else "pain"


func voice_player(fighter: Fighter) -> AudioStreamPlayer:
	return _voice_of(fighter)


func _stop_all_effects() -> void:
	for p in _players:
		p.stop()
	if _crowd_player != null:
		_crowd_player.stop()
	if _ambient_player != null:
		_ambient_player.stop()
	for f in _voice_players:
		(_voice_players[f] as AudioStreamPlayer).stop()
	_fade = 0.0


## Plays a silent moment of sound from inside a tap / click, which is what
## iPhone Safari needs before it lets a web page make sound.
func unlock() -> void:
	_unlock_player.stream = SOUNDS["swing"]
	_unlock_player.volume_db = -80.0
	_unlock_player.play()
	_resume_web_audio()


## iPhone can pause a web page's sound when the game leaves the screen, and
## Godot does not always start it again. Wake it on every tap or key, and
## when the page comes back.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		unlock()
	elif event is InputEventMouseButton and event.pressed:
		unlock()
	elif event is InputEventKey and event.pressed and not event.echo:
		unlock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_resume_web_audio()


func _listen_for_return() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(function () {
			if (window.__rudisSoundWake) return;
			window.__rudisSoundWake = true;
			function wake() {
				try {
					if (window.__rudisWakeSound) window.__rudisWakeSound();
				} catch (e) {}
			}
			document.addEventListener('visibilitychange', function () {
				if (!document.hidden) wake();
			});
			window.addEventListener('pageshow', wake);
			window.addEventListener('focus', wake);
		})();
	""", true)


func _resume_web_audio() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(function () {
			try {
				if (window.GodotAudio && GodotAudio.ctx && GodotAudio.ctx.state !== 'running') {
					GodotAudio.ctx.resume();
				}
			} catch (e) {}
		})();
	""", true)
