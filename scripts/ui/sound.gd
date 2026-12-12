extends Node

const CUES := {
	"page": "res://assets/audio/sfx/page.wav",
	"right": "res://assets/audio/sfx/right.wav",
	"gate": "res://assets/audio/sfx/gate.wav",
	"cabin": "res://assets/audio/sfx/cabin.wav",
	"pour": "res://assets/audio/sfx/pour.wav",
	"pass": "res://assets/audio/sfx/pass.wav"
}
const PATH := "user://sound.cfg"
var settings := ConfigFile.new()

func _ready() -> void:
	settings.load(PATH)
	AudioServer.set_bus_mute(0, settings.get_value("audio","mute",false))

func toggle() -> void:
	var mute := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,mute)
	settings.set_value("audio","mute",mute)
	settings.save(PATH)
	play("page")

func play(cue: String) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = load(CUES[cue])
	voice.volume_db = -10 if cue != "page" else -17
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
