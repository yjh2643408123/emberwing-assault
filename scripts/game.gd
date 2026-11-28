extends Node

const L_PLAYER := 1
const L_PBULLET := 2
const L_ENEMY := 4
const L_EBULLET := 8
const L_PICKUP := 16

signal score_changed(score: int, combo: int)
signal combo_milestone(n: int)

var pending_stage := "cloud"
var score := 0
var combo := 0
var max_combo := 0
var kills := 0
var combo_left := 0.0
var music_on := true
var sfx_on := true
var best := {"cloud": 0, "debris": 0}
var run_started_msec := 0


func _ready() -> void:
	_load()
	_bind_keys()
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if combo_left > 0.0:
		combo_left -= delta
		if combo_left <= 0.0:
			combo = 0
			score_changed.emit(score, combo)


func reset_run() -> void:
	score = 0
	combo = 0
	max_combo = 0
	kills = 0
	combo_left = 0.0
	run_started_msec = Time.get_ticks_msec()
	score_changed.emit(score, combo)


func note_kill(base: int) -> int:
	kills += 1
	combo += 1
	combo_left = 2.6
	if combo > max_combo:
		max_combo = combo
	var mult := 1.0 + float(mini(combo - 1, 40)) * 0.05
	var gained := int(round(float(base) * mult))
	score += gained
	score_changed.emit(score, combo)
	if combo % 10 == 0:
		combo_milestone.emit(combo)
	return gained


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score, combo)


func break_combo() -> void:
	combo = 0
	combo_left = 0.0
	score_changed.emit(score, combo)


func commit_best(stage_id: String) -> int:
	var prev := int(best.get(stage_id, 0))
	if score > prev:
		best[stage_id] = score
		_save()
		return score
	return prev


func nearest_enemy(from: Vector2) -> Node2D:
	var best_node: Node2D = null
	var best_d := 1.0e20
	for n in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(n):
			continue
		if n.get("dead") == true:
			continue
		if n.has_method("is_targetable") and not bool(n.is_targetable()):
			continue
		var d := from.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best_node = n
	return best_node


func _bind_keys() -> void:
	_keys("move_left", [KEY_A, KEY_LEFT])
	_keys("move_right", [KEY_D, KEY_RIGHT])
	_keys("move_up", [KEY_W, KEY_UP])
	_keys("move_down", [KEY_S, KEY_DOWN])
	_keys("bomb", [KEY_SPACE, KEY_Z, KEY_J])
	_keys("pause", [KEY_ESCAPE, KEY_P])


func _keys(action: String, codes: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for code in codes:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		var exists := false
		for old in InputMap.action_get_events(action):
			if old is InputEventKey and old.physical_keycode == code:
				exists = true
		if not exists:
			InputMap.action_add_event(action, ev)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://profile.cfg") != OK:
		return
	best["cloud"] = int(cfg.get_value("best", "cloud", 0))
	best["debris"] = int(cfg.get_value("best", "debris", 0))
	music_on = bool(cfg.get_value("opt", "music", true))
	sfx_on = bool(cfg.get_value("opt", "sfx", true))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("best", "cloud", int(best["cloud"]))
	cfg.set_value("best", "debris", int(best["debris"]))
	cfg.set_value("opt", "music", music_on)
	cfg.set_value("opt", "sfx", sfx_on)
	cfg.save("user://profile.cfg")
