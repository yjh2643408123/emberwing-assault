extends RefCounted
class_name Waves


static func meta(id: String) -> Dictionary:
	if id == "debris":
		return {
			"id": "debris",
			"name": "星屑带",
			"sub": "轨道坟场 · 第二突击",
			"boss_name": "碎星骸",
			"boss_kind": "wreck",
			"music": "bgm_space",
			"space": 1.0,
		}
	return {
		"id": "cloud",
		"name": "云海航道",
		"sub": "澄湾上空 · 暮蚀封锁",
		"boss_name": "晦明 · 蚀冠",
		"boss_kind": "eclipse",
		"music": "bgm_cloud",
		"space": 0.0,
	}


static func timeline(id: String) -> Array:
	if id == "debris":
		return _debris()
	return _cloud()


static func _cloud() -> Array:
	return [
		{"t": 0.7, "k": "scout", "n": 4, "form": "line"},
		{"t": 3.0, "k": "scout", "n": 5, "form": "v"},
		{"t": 5.4, "k": "dart", "n": 4, "form": "line"},
		{"t": 7.6, "k": "pickup", "pickup": "weapon", "x": 0.5},
		{"t": 8.4, "k": "scout", "n": 6, "form": "line"},
		{"t": 11.0, "k": "gunship", "n": 1, "form": "center"},
		{"t": 13.6, "k": "dart", "n": 5, "form": "v"},
		{"t": 16.2, "k": "flanker", "form": "left"},
		{"t": 16.5, "k": "flanker", "form": "right"},
		{"t": 18.8, "k": "scout", "n": 4, "form": "gap"},
		{"t": 21.2, "k": "turret", "n": 2, "form": "sides"},
		{"t": 22.6, "k": "pickup", "pickup": "shield", "x": 0.32},
		{"t": 24.2, "k": "gunship", "n": 2, "form": "sides"},
		{"t": 27.4, "k": "sting", "n": 5, "form": "line"},
		{"t": 30.2, "k": "dart", "n": 6, "form": "random"},
		{"t": 32.6, "k": "pickup", "pickup": "bomb", "x": 0.68},
		{"t": 33.6, "k": "elite", "form": "center"},
		{"t": 41.5, "k": "scout", "n": 5, "form": "v"},
		{"t": 43.8, "k": "flanker", "form": "left"},
		{"t": 44.2, "k": "flanker", "form": "right"},
		{"t": 46.6, "k": "turret", "n": 3, "form": "line"},
		{"t": 49.2, "k": "pickup", "pickup": "weapon", "x": 0.5},
		{"t": 50.2, "k": "gunship", "n": 1, "form": "center"},
		{"t": 52.8, "k": "dart", "n": 6, "form": "line"},
		{"t": 55.6, "k": "sting", "n": 4, "form": "random"},
		{"t": 58.0, "k": "scout", "n": 7, "form": "gap"},
		{"t": 60.8, "k": "flanker", "form": "left"},
		{"t": 61.4, "k": "gunship", "n": 1, "form": "right"},
		{"t": 64.2, "k": "turret", "n": 2, "form": "sides"},
		{"t": 66.4, "k": "pickup", "pickup": "life", "x": 0.62},
		{"t": 67.4, "k": "elite", "form": "left"},
		{"t": 75.2, "k": "dart", "n": 6, "form": "v"},
		{"t": 78.0, "k": "sting", "n": 5, "form": "line"},
		{"t": 80.6, "k": "gunship", "n": 2, "form": "sides"},
		{"t": 83.8, "k": "turret", "n": 3, "form": "line"},
		{"t": 86.2, "k": "pickup", "pickup": "weapon", "x": 0.4},
		{"t": 87.4, "k": "scout", "n": 6, "form": "line"},
		{"t": 89.8, "k": "flanker", "form": "right"},
		{"t": 90.2, "k": "flanker", "form": "left"},
		{"t": 92.6, "k": "dart", "n": 7, "form": "random"},
		{"t": 95.4, "k": "pickup", "pickup": "shield", "x": 0.7},
		{"t": 96.4, "k": "elite", "form": "right"},
		{"t": 104.0, "k": "pickup", "pickup": "bomb", "x": 0.5},
		{"t": 105.0, "k": "gunship", "n": 2, "form": "line"},
		{"t": 108.0, "k": "turret", "n": 3, "form": "line"},
		{"t": 111.0, "k": "sting", "n": 5, "form": "v"},
		{"t": 114.0, "k": "scout", "n": 5, "form": "gap"},
		{"t": 118.5, "k": "boss"},
	]


static func _debris() -> Array:
	return [
		{"t": 0.6, "k": "dart", "n": 5, "form": "line"},
		{"t": 2.8, "k": "sting", "n": 4, "form": "v"},
		{"t": 5.0, "k": "turret", "n": 2, "form": "sides"},
		{"t": 6.6, "k": "pickup", "pickup": "weapon", "x": 0.5},
		{"t": 7.6, "k": "scout", "n": 6, "form": "gap"},
		{"t": 10.0, "k": "gunship", "n": 2, "form": "sides"},
		{"t": 13.0, "k": "dart", "n": 6, "form": "random"},
		{"t": 15.4, "k": "flanker", "form": "left"},
		{"t": 15.7, "k": "flanker", "form": "right"},
		{"t": 17.8, "k": "turret", "n": 3, "form": "line"},
		{"t": 20.2, "k": "pickup", "pickup": "shield", "x": 0.35},
		{"t": 21.2, "k": "elite", "form": "center"},
		{"t": 28.5, "k": "sting", "n": 6, "form": "line"},
		{"t": 31.0, "k": "dart", "n": 7, "form": "v"},
		{"t": 33.6, "k": "gunship", "n": 1, "form": "center"},
		{"t": 36.0, "k": "turret", "n": 2, "form": "sides"},
		{"t": 38.4, "k": "pickup", "pickup": "weapon", "x": 0.62},
		{"t": 39.4, "k": "flanker", "form": "left"},
		{"t": 39.8, "k": "flanker", "form": "right"},
		{"t": 42.0, "k": "scout", "n": 8, "form": "gap"},
		{"t": 44.8, "k": "sting", "n": 5, "form": "random"},
		{"t": 47.2, "k": "gunship", "n": 2, "form": "line"},
		{"t": 50.0, "k": "pickup", "pickup": "bomb", "x": 0.5},
		{"t": 51.0, "k": "elite", "form": "right"},
		{"t": 58.0, "k": "turret", "n": 4, "form": "line"},
		{"t": 61.0, "k": "dart", "n": 8, "form": "line"},
		{"t": 63.6, "k": "flanker", "form": "left"},
		{"t": 64.0, "k": "gunship", "n": 1, "form": "right"},
		{"t": 66.5, "k": "pickup", "pickup": "life", "x": 0.4},
		{"t": 67.6, "k": "sting", "n": 6, "form": "v"},
		{"t": 70.2, "k": "turret", "n": 3, "form": "sides"},
		{"t": 73.0, "k": "elite", "form": "left"},
		{"t": 80.0, "k": "dart", "n": 6, "form": "random"},
		{"t": 82.4, "k": "gunship", "n": 2, "form": "sides"},
		{"t": 85.0, "k": "pickup", "pickup": "shield", "x": 0.7},
		{"t": 86.2, "k": "scout", "n": 6, "form": "gap"},
		{"t": 88.6, "k": "turret", "n": 3, "form": "line"},
		{"t": 91.2, "k": "pickup", "pickup": "bomb", "x": 0.5},
		{"t": 94.0, "k": "boss"},
	]
