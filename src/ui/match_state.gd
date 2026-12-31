class_name MatchState
extends RefCounted

enum Mode { MENU, PLAYING, PAUSED, COMPLETE, DEFEAT }

var raid
var operation = preload("res://src/combat/operation.gd").new()
var mode := Mode.MENU
var elapsed := 0.0
var score := 0
var kills := 0
var hit := 0.0
var hurt := 0.0
var zoom := 0.0
var kill_confirmed := false
var practice := false
var long_range := false
var profile: ProfileStore
var record_prefix: String
var new_record := false
var saved_run: Dictionary = {}


func key() -> String:
	return record_prefix + (("drift" if long_range else "quick") if practice else "combat")


func finish(extracted := false) -> void:
	if mode != Mode.PLAYING:
		return
	mode = Mode.COMPLETE if practice or extracted else Mode.DEFEAT
	new_record = profile.submit(key(), roundi(elapsed * 1000) if practice else score, practice)


func record_text() -> String:
	var best = profile.records.get(key())
	if best == null:
		return ""
	var value = "%.3f s" % (best / 1000.0) if practice else "%06d PTS" % best
	return ("NEW BEST    " if new_record else "BEST    ") + value


func award(quick: bool, head: bool, stunt: bool, count: int) -> void:
	score += 100 + 100 * int(quick) + 50 * int(head) + 75 * int(stunt) + 150 * (count - 1)
	kills += 1
	kill_confirmed = true
	hit = 0.24
