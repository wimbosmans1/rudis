class_name LegacyState
extends RefCounted
## Phase 2 (Job 10): Persistent legacy unlocks and lifetime stats across lives.
## Survives permadeath and new runs in user://legacy.cfg.

const SAVE_PATH := "user://legacy.cfg"

const ROLE_SLAVE := 0
const ROLE_FREE_GLADIATOR := 1
const ROLE_LANISTA := 2
## Sprint 5 (Job 33): political roles, same values as CareerState.Role.
const ROLE_EDITOR := 3
const ROLE_SENATOR := 4
const ROLE_EMPEROR := 5
const ROLE_MAX := ROLE_EMPEROR

const ROLE_NAMES := {
	ROLE_SLAVE: "Slave",
	ROLE_FREE_GLADIATOR: "Free Gladiator",
	ROLE_LANISTA: "Lanista",
	ROLE_EDITOR: "Editor",
	ROLE_SENATOR: "Senator",
	ROLE_EMPEROR: "Emperor",
}

var unlocked_roles: Array[int] = [ROLE_SLAVE]
var rudis_earned := 0
var free_retirements := 0
var runs_played := 0
var best_fame := 0
var highest_role := ROLE_SLAVE


func reset() -> void:
	unlocked_roles = [ROLE_SLAVE]
	rudis_earned = 0
	free_retirements = 0
	runs_played = 0
	best_fame = 0
	highest_role = ROLE_SLAVE


func is_role_unlocked(role: int) -> bool:
	return role in unlocked_roles


func unlock_role(role: int) -> bool:
	var changed := false
	if role not in unlocked_roles:
		unlocked_roles.append(role)
		unlocked_roles.sort()
		changed = true
	if role > highest_role:
		highest_role = role
		changed = true
	return changed


func record_run_started(role: int) -> void:
	runs_played += 1
	if role > highest_role:
		highest_role = role


func record_fame(fame_value: int) -> void:
	if fame_value > best_fame:
		best_fame = fame_value


func record_rudis_earned(fame_value: int) -> bool:
	rudis_earned += 1
	record_fame(fame_value)
	return unlock_role(ROLE_FREE_GLADIATOR)


func record_free_retirement(fame_value: int) -> void:
	free_retirements += 1
	record_fame(fame_value)
	unlock_role(ROLE_FREE_GLADIATOR)


func record_free_gladiator_completed(fame_value: int) -> bool:
	record_fame(fame_value)
	return unlock_role(ROLE_LANISTA)


func record_lanista_founded(fame_value: int) -> bool:
	record_fame(fame_value)
	unlock_role(ROLE_FREE_GLADIATOR)
	return unlock_role(ROLE_LANISTA)


func has_history() -> bool:
	return rudis_earned > 0 or runs_played > 0 or free_retirements > 0


func summary_text() -> String:
	if not has_history():
		return ""
	var role_name := str(ROLE_NAMES.get(highest_role, "Slave"))
	return "Legacy: %d Rudis  ·  %d Runs  ·  Best Fame %d  ·  Highest: %s" % [
		rudis_earned, runs_played, best_fame, role_name]


func save_to_disk(path: String = SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	var packed: Array = []
	for r in unlocked_roles:
		packed.append(int(r))
	cfg.set_value("legacy", "unlocked_roles", packed)
	cfg.set_value("legacy", "rudis_earned", rudis_earned)
	cfg.set_value("legacy", "free_retirements", free_retirements)
	cfg.set_value("legacy", "runs_played", runs_played)
	cfg.set_value("legacy", "best_fame", best_fame)
	cfg.set_value("legacy", "highest_role", highest_role)
	return cfg.save(path) == OK


func load_from_disk(path: String = SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	reset()
	var raw_roles = cfg.get_value("legacy", "unlocked_roles", [ROLE_SLAVE])
	if raw_roles is Array:
		for r in raw_roles:
			var ri := int(r)
			if ri >= ROLE_SLAVE and ri <= ROLE_MAX and ri not in unlocked_roles:
				unlocked_roles.append(ri)
	unlocked_roles.sort()
	rudis_earned = maxi(0, int(cfg.get_value("legacy", "rudis_earned", 0)))
	free_retirements = maxi(0, int(cfg.get_value("legacy", "free_retirements", 0)))
	runs_played = maxi(0, int(cfg.get_value("legacy", "runs_played", 0)))
	best_fame = maxi(0, int(cfg.get_value("legacy", "best_fame", 0)))
	highest_role = clampi(int(cfg.get_value("legacy", "highest_role", ROLE_SLAVE)), ROLE_SLAVE, ROLE_MAX)
	for r in unlocked_roles:
		if r > highest_role:
			highest_role = r
	return true


static func clear_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func load_or_default(path: String = SAVE_PATH) -> LegacyState:
	var leg := LegacyState.new()
	leg.load_from_disk(path)
	return leg
