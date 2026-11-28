extends Node

var streams := {}
var sfx: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var ui_player: AudioStreamPlayer
var current_music := ""

const GAIN := {
	"shoot": -16.0,
	"missile": -8.0,
	"laser": -10.0,
	"explosion": -6.0,
	"explosion_big": -3.0,
	"hit": -8.0,
	"pickup": -6.0,
	"bomb": -4.0,
	"warning": -8.0,
	"ui": -8.0,
	"die": -4.0,
	"bgm_cloud": -12.0,
	"bgm_space": -12.0,
	"bgm_title": -14.0,
}


func _ready() -> void:
	_buses()
	for id in [
		"shoot", "missile", "laser", "explosion", "explosion_big", "hit",
		"pickup", "bomb", "warning", "ui", "die",
		"bgm_cloud", "bgm_space", "bgm_title",
	]:
		var path := "res://assets/audio/%s.ogg" % id
		if ResourceLoader.exists(path):
			var stream = load(path)
			if id.begins_with("bgm") and stream is AudioStreamOggVorbis:
				stream.loop = true
			streams[id] = stream
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	ui_player = AudioStreamPlayer.new()
	ui_player.bus = "UI"
	ui_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_player)
	apply_mix()


func play(id: String, pitch: float = 1.0) -> void:
	if not Game.sfx_on or not streams.has(id):
		return
	var p := _idle()
	p.stream = streams[id]
	p.pitch_scale = pitch
	p.volume_db = float(GAIN.get(id, -8.0))
	p.play()


func ui() -> void:
	if not streams.has("ui"):
		return
	ui_player.stream = streams["ui"]
	ui_player.pitch_scale = randf_range(0.96, 1.04)
	ui_player.volume_db = float(GAIN["ui"])
	ui_player.play()


func music(id: String) -> void:
	if not streams.has(id):
		return
	if current_music == id and music_player.playing:
		return
	current_music = id
	music_player.stream = streams[id]
	music_player.volume_db = float(GAIN.get(id, -12.0))
	music_player.play()


func apply_mix() -> void:
	var m := AudioServer.get_bus_index("Music")
	var s := AudioServer.get_bus_index("SFX")
	var u := AudioServer.get_bus_index("UI")
	if m >= 0:
		AudioServer.set_bus_mute(m, not Game.music_on)
	if s >= 0:
		AudioServer.set_bus_mute(s, not Game.sfx_on)
	if u >= 0:
		AudioServer.set_bus_mute(u, not Game.sfx_on)


func _idle() -> AudioStreamPlayer:
	for p in sfx:
		if not p.playing:
			return p
	return sfx[randi() % sfx.size()]


func _buses() -> void:
	_bus("Music")
	_bus("SFX")
	_bus("UI")


func _bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")
