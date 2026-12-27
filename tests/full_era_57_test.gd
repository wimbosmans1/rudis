extends SceneTree
## Job 57: continuous simulation of the full gladiator period, 264 BC - AD 404.

const ET = preload("res://scripts/era_trends.gd")
const FE = preload("res://scripts/full_era.gd")
const CHECKPOINTS := [-264, -150, -72, -45, -20, 1, 80, 160, 250, 350, 404]

var _passed := 0
var _failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS  " + msg)
	else:
		_failed += 1
		print("FAIL  " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _period() -> Dictionary:
	return {"bouts": 0, "deaths": 0, "fighter_quarters": 0}

func _rate(p: Dictionary) -> float:
	return 100.0 * float(p["deaths"]) / float(maxi(1, int(p["bouts"])))

func _slave_pct(t: Dictionary) -> float:
	return 100.0 * float(t["slaves"]) / float(maxi(1, int(t["fighters"])))

func _negative(w: Dictionary) -> int:
	var n := 0
	for aid in w["amphitheatres"]:
		var v: Dictionary = w["amphitheatres"][aid]
		for p in v["politicians"]:
			if int(p["treasury"]) < 0:
				n += 1
		for l in v["ludi"]:
			if int(l["treasury"]) < 0:
				n += 1
			for f in l["fighters"]:
				if int(f.get("peculium", 0)) < 0:
					n += 1
	return n

func _record(w: Dictionary, events: Dictionary, year: int, quarter: int) -> int:
	var bad := 0
	for ev in w["chronicle_log"]:
		if int(ev["year"]) != year or int(ev["quarter"]) != quarter:
			continue
		var id := str(ev["id"])
		if not events.has(id):
			events[id] = {"year": year, "quarter": quarter}
			for field in ["title_en", "title_la", "body_en", "body_la", "effect_en", "effect_la"]:
				if str(ev.get(field, "")).strip_edges().is_empty():
					bad += 1
	return bad

func _snapshot(w: Dictionary, year: int, p: Dictionary) -> Dictionary:
	var t := RomanUniverse.world_population_totals(w)
	var st := {"timber": 0, "stone": 0, "monumental": 0}
	for aid in w["amphitheatres"]:
		var v: Dictionary = w["amphitheatres"][aid]
		if FE.is_active(v):
			var structure := str(v.get("structure", ""))
			st[structure] = int(st.get(structure, 0)) + 1
	return {
		"year": year,
		"venues": int(t["venues"]),
		"timber": int(st["timber"]),
		"stone": int(st["stone"]),
		"monumental": int(st["monumental"]),
		"ludi": int(t["ludi"]),
		"politicians": int(t["politicians"]),
		"fighters": int(t["fighters"]),
		"slave": _slave_pct(t),
		"free": 100.0 - _slave_pct(t),
		"death": _rate(p),
		"fights": 8.0 * float(p["bouts"]) / float(maxi(1, int(p["fighter_quarters"]))),
		"money": int(t["total_denarii_held"]),
		"ruler": str(w["era_state"]["current_emperor"]),
	}

func _run() -> void:
	_test_calendar_and_defaults()
	_test_full_simulation()
	print("FULL ERA (JOB 57) SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _test_calendar_and_defaults() -> void:
	_check(RomanUniverse.format_year(-264) == "264 BC" and RomanUniverse.format_year(80) == "AD 80", "English BC and AD year formatting")
	_check(RomanUniverse.format_year(-264, true) == "264 a.C.n." and RomanUniverse.format_year(80, true) == "80 p.C.n.", "Latin BC and AD year formatting")
	_check(ET.date_label(-1, 4) == "1 BC · Q4" and ET.date_label(1, 1, true) == "1 p.C.n. · Q1", "quarter date labels use the shared year formatter")
	var nxt := ET.next_quarter(-1, 4)
	_check(nxt[0] == 1 and nxt[1] == 1, "1 BC Q4 advances directly to AD 1 Q1")

	var default_world := RomanUniverse.create_world(8080)
	_check(int(default_world["era_state"]["year"]) == 80 and not default_world.has("full_era"), "create_world defaults to AD 80 without the full-era model")
	_check(int(RomanUniverse.world_population_totals(default_world)["venues"]) == 45, "default AD 80 world retains all 45 venues")
	var c := CareerState.new()
	c.start_role(CareerState.Role.LANISTA, Fighter.GladiatorClass.MURMILLO, 5757)
	_check(c.year == 80 and c.quarter == 1 and CareerState.START_YEAR == 80, "Career Mode still starts in AD 80 Q1")
	c.active = false

	var middle := RomanUniverse.create_world(99, -1)
	var seen: Array = []
	for i in 5:
		RomanUniverse.advance_world(middle, seen)
	_check(int(middle["calendar_year"]) == 1 and int(middle["calendar_quarter"]) == 1 and int(middle["era_state"]["year"]) == 1,
		"a world started in 1 BC crosses into AD 1")
	_check(bool(middle["amphitheatres"]["pompeii"]["active"]), "Pompeii is active in a world started in 1 BC")

	var restored = bytes_to_var(var_to_bytes(middle))
	_check(restored is Dictionary and bool(restored.get("full_era", false)) and int(restored["calendar_year"]) == 1,
		"full-era world state survives serialization")

func _test_full_simulation() -> void:
	var w := RomanUniverse.create_world(8080, -264)
	var seen: Array = []
	var initial := RomanUniverse.world_population_totals(w)
	_check(int(initial["venues"]) == 2 and FE.is_active(w["amphitheatres"]["colosseum"]) and FE.is_active(w["amphitheatres"]["capua"]),
		"264 BC begins with Rome and Capua only")
	_check(str(w["amphitheatres"]["colosseum"]["name"]) == "Forum Boarium (Rome)", "Rome begins at the Forum Boarium")
	_check(int(initial["fighters"]) >= 20 and int(initial["fighters"]) <= 60, "264 BC begins with 20-60 fighters (%d)" % int(initial["fighters"]))
	_check(_slave_pct(initial) >= 90.0, "264 BC fighters are at least 90%% enslaved (%.1f%%)" % _slave_pct(initial))
	_check(str(w["era_state"]["current_emperor"]) == "Roman Senate (Republic)", "264 BC is ruled by the Roman Senate")
	var initial_timber := true
	for aid in w["amphitheatres"]:
		var v: Dictionary = w["amphitheatres"][aid]
		if FE.is_active(v) and str(v["structure"]) != "timber":
			initial_timber = false
	_check(initial_timber, "all 264 BC venues are temporary timber or forum stands")

	var events := {}
	var bad_text := _record(w, events, -264, 1)
	var rows := {}
	var period := _period()
	var first_century := _period()
	var third_century := _period()
	var neg := 0
	var zero_years := 0
	var premature_stone := 0
	var pompeii_revived := 0
	var inactive_populated := 0
	var crossed := false
	var prev_year := -264
	var prev_quarter := 1
	var elapsed := 0
	var quarters := 0

	var spartacus_ok := false
	var fire_ok := false
	var vesuvius_ok := false
	var pompeii_stone := false
	var taurus_stone := false
	var colosseum_ok := false
	var augustus_before := ""
	var augustus_after := ""
	var all_open_before_vesuvius := 0
	var first_bouts := -1
	var revolt_security := 0

	for q in range(2672):
		var before := 0
		for aid in w["amphitheatres"]:
			for l in w["amphitheatres"][aid]["ludi"]:
				before += (l["fighters"] as Array).size()
		var t0 := Time.get_ticks_usec()
		var tick := RomanUniverse.advance_world(w, seen)
		elapsed += Time.get_ticks_usec() - t0
		quarters += 1
		var year := int(w["calendar_year"])
		var quarter := int(w["calendar_quarter"])
		if year == 0 or int(w["era_state"]["year"]) == 0:
			zero_years += 1
		if prev_year == -1 and prev_quarter == 4 and year == 1 and quarter == 1:
			crossed = true
		prev_year = year
		prev_quarter = quarter

		var e: Dictionary = tick["economy"]
		var s: Dictionary = w["era_state"]
		var amphs: Dictionary = w["amphitheatres"]
		if q == 0:
			first_bouts = int(e["bouts_fought"])
		var periods: Array = [period]
		if year >= 1 and year <= 100:
			periods.append(first_century)
		if year >= 200 and year <= 250:
			periods.append(third_century)
		for p in periods:
			p["bouts"] = int(p["bouts"]) + int(e["bouts_fought"])
			p["deaths"] = int(p["deaths"]) + int(e["arena_deaths"])
			p["fighter_quarters"] = int(p["fighter_quarters"]) + before

		bad_text += _record(w, events, year, quarter)
		neg += _negative(w)

		if year < -80:
			for aid in amphs:
				if FE.is_active(amphs[aid]) and str(amphs[aid]["structure"]) != "timber":
					premature_stone += 1
		if (year > 79 or (year == 79 and quarter >= 3)) and FE.is_active(amphs["pompeii"]):
			pompeii_revived += 1
		if quarter == 4:
			for aid in amphs:
				var v: Dictionary = amphs[aid]
				if not FE.is_active(v) and (not (v["ludi"] as Array).is_empty() or not (v["politicians"] as Array).is_empty()):
					inactive_populated += 1

		if year == -80 and quarter == 1:
			pompeii_stone = FE.is_active(amphs["pompeii"]) and str(amphs["pompeii"]["structure"]) == "stone"
		if year == -73 and quarter == 2:
			spartacus_ok = int(s.get("full_era_escaped", 0)) > 0 and int(s.get("full_era_died", 0)) >= 0
			revolt_security = int(s.get("security_cost", 0))
		if year == -29 and quarter == 2:
			taurus_stone = str(amphs["colosseum"]["structure"]) == "stone"
		if year == -28 and quarter == 4:
			augustus_before = str(s["current_emperor"])
		if year == -27 and quarter == 1:
			augustus_after = str(s["current_emperor"])
		if year == 64 and quarter == 3:
			fire_ok = str((s["arena_disruption"] as Dictionary).get("amphitheatre_id", "")) == "colosseum"
		if year == 79 and quarter == 2:
			all_open_before_vesuvius = int(RomanUniverse.world_population_totals(w)["venues"])
		if year == 79 and quarter == 3:
			vesuvius_ok = not FE.is_active(amphs["pompeii"]) and str(amphs["pompeii"]["era_status"]) == "destroyed" and int(s.get("full_era_displaced", 0)) > 0
		if year == 80 and quarter == 2:
			colosseum_ok = str(amphs["colosseum"]["structure"]) == "monumental" and str(amphs["colosseum"]["name"]) == "Colosseum"

		if quarter == 4 and CHECKPOINTS.has(year):
			rows[year] = _snapshot(w, year, period)
			period = _period()

	print("")
	print("FULL ERA CHECKPOINTS (seed 8080; each row at Q4; rates cover the period since the previous checkpoint)")
	print("| Year | Active Venues | Timber/Stone/Mon. | Ludi | Politicians | Fighters | Slave/Free % | Death/Bout | Fights/Fighter/Yr | Denarii | Ruler |")
	print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|")
	for year in CHECKPOINTS:
		if not rows.has(year):
			continue
		var r: Dictionary = rows[year]
		print("| %s | %d | %d/%d/%d | %d | %d | %d | %.1f/%.1f | %.2f%% | %.2f | %d | %s |" % [
			RomanUniverse.format_year(int(year)), int(r["venues"]), int(r["timber"]), int(r["stone"]), int(r["monumental"]),
			int(r["ludi"]), int(r["politicians"]), int(r["fighters"]), float(r["slave"]), float(r["free"]),
			float(r["death"]), float(r["fights"]), int(r["money"]), str(r["ruler"])])
	print("FULL_ERA quarters=%d runtime_ms=%.1f runtime_s=%.3f" % [quarters, float(elapsed) / 1000.0, float(elapsed) / 1000000.0])
	print("FULL_ERA first_century_death=%.2f%% third_century_death=%.2f%% spartacus_and_disasters escaped=%d died=%d displaced=%d" % [
		_rate(first_century), _rate(third_century), int(w["era_state"].get("full_era_escaped", 0)),
		int(w["era_state"].get("full_era_died", 0)), int(w["era_state"].get("full_era_displaced", 0))])

	_check(quarters == 2672 and int(w["calendar_year"]) == 404 and int(w["calendar_quarter"]) == 4, "simulated 2,672 quarters from 264 BC through AD 404")
	_check(crossed and zero_years == 0, "continuous simulation skips year 0")
	_check(rows.size() == CHECKPOINTS.size(), "all eleven checkpoints recorded")

	var expected := {
		"era_first_munus_264bc": -264,
		"era_second_punic_218bc": -218,
		"era_lepidus_216bc": -216,
		"era_flamininus_174bc": -174,
		"era_third_punic_149bc": -149,
		"era_carthage_146bc": -146,
		"era_gracchus_122bc": -122,
		"era_pompeii_80bc": -80,
		"era_spartacus_73bc": -73,
		"era_spartacus_end_71bc": -71,
		"era_caesar_65bc": -65,
		"era_caesar_46bc": -46,
		"era_state_42bc": -42,
		"era_taurus_29bc": -29,
		"era_augustus_27bc": -27,
		"era_augustus_22bc": -22,
		"era_tiberius_14": 14,
		"era_caligula_37": 37,
		"era_claudius_41": 41,
		"era_britain_44": 44,
		"era_nero_54": 54,
		"era_fire_64": 64,
		"era_vespasian_69": 69,
		"era_colosseum_build_70": 70,
		"era_titus_79": 79,
		"era_vesuvius_79": 79,
		"era_colosseum_80": 80,
		"era_tax_177": 177,
		"era_price_cap_177": 177,
		"era_constantine_325": 325,
		"era_telemachus_404": 404,
	}
	for id in expected:
		var got := int(events[id]["year"]) if events.has(id) else 0
		_check(got == int(expected[id]), "%s fires in %s (got %s)" % [id, RomanUniverse.format_year(int(expected[id])), RomanUniverse.format_year(got) if got != 0 else "never"])
	_check(bad_text == 0, "all dispatches contain English and Latin terminology")

	_check(first_bouts >= 3, "the first quarter stages the inaugural funeral games (%d bouts)" % first_bouts)
	_check(premature_stone == 0, "no stone amphitheatre before Pompeii in 80 BC")
	_check(pompeii_stone, "Pompeii opens as a stone amphitheatre in 80 BC")
	_check(spartacus_ok and revolt_security > 0, "Spartacus revolt causes escapes and raises security costs")
	_check(taurus_stone, "Statilius Taurus gives Rome a stone amphitheatre in 29 BC")
	_check(augustus_before == "Roman Senate (Republic)" and augustus_after == "Augustus", "27 BC changes the ruler from the Senate to Augustus")
	_check(fire_ok, "AD 64 Great Fire diverts Rome's games")
	_check(all_open_before_vesuvius == 45, "all 45 venues have opened before Vesuvius (%d)" % all_open_before_vesuvius)
	_check(vesuvius_ok and pompeii_revived == 0, "AD 79 Vesuvius permanently destroys Pompeii and displaces survivors")
	_check(colosseum_ok, "AD 80 Colosseum inauguration makes Rome's arena monumental")
	_check(inactive_populated == 0, "inactive venues hold no schools or sponsors")

	if rows.size() == CHECKPOINTS.size():
		var start: Dictionary = rows[-264]
		var mid: Dictionary = rows[-150]
		var imperial: Dictionary = rows[80]
		var pax: Dictionary = rows[160]
		var crisis: Dictionary = rows[250]
		var late: Dictionary = rows[350]
		var end: Dictionary = rows[404]
		_check(int(start["fighters"]) < int(mid["fighters"]) and int(mid["fighters"]) < int(imperial["fighters"]),
			"fighter population grows from 264 BC to 150 BC to AD 80")
		_check(int(imperial["fighters"]) >= 1200 and int(imperial["fighters"]) <= 1600, "AD 80 reaches imperial scale (%d fighters)" % int(imperial["fighters"]))
		_check(int(imperial["venues"]) == 44, "AD 80 has 44 active venues after Pompeii's destruction")
		_check(int(start["venues"]) < int(mid["venues"]) and int(mid["venues"]) < int(imperial["venues"]), "active venues grow through the Republic")
		_check(int(start["ludi"]) < int(imperial["ludi"]) and int(start["politicians"]) < int(imperial["politicians"]), "schools and sponsors grow with the circuit")
		_check(absi(int(pax["fighters"]) - int(imperial["fighters"])) < 250 and absi(int(crisis["fighters"]) - int(imperial["fighters"])) < 250,
			"population remains broadly steady through the 2nd and 3rd centuries")
		_check(int(late["fighters"]) < int(crisis["fighters"]) and int(end["fighters"]) < int(late["fighters"]), "population contracts under late-Empire bans")
		_check(int(end["venues"]) < int(late["venues"]) and int(late["venues"]) < int(crisis["venues"]), "active venues decline in the 4th and 5th centuries")
		_check(float(start["slave"]) > 85.0 and float(mid["slave"]) > 85.0 and float(rows[-45]["slave"]) > 85.0, "Republican fighters are more than 85% enslaved")
		_check(float(pax["free"]) > float(imperial["free"]) and float(imperial["free"]) > float(mid["free"]), "free volunteers increase during the Empire and Pax Romana")
		_check(float(start["fights"]) < float(imperial["fights"]), "early funeral games are less frequent than imperial games")
		_check(str(end["ruler"]) == "Honorius", "AD 404 ends under Honorius")

	_check(_rate(first_century) >= 17.0 and _rate(first_century) <= 25.0, "1st-century AD fatality is about 20%% of bouts (%.2f%%)" % _rate(first_century))
	_check(_rate(third_century) >= 35.0 and _rate(third_century) <= 50.0, "3rd-century AD fatality rises to 35-50%% of bouts (%.2f%%)" % _rate(third_century))
	_check(neg == 0, "zero negative treasuries throughout all 2,672 quarters (got %d)" % neg)
