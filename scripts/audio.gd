extends Node
## Tiny sound manager: a pool of players so overlapping hits never cut each
## other off, and one volume control for the pause menu. Clips are generated
## WAVs in assets/audio, loaded once at startup.

const CLIPS := {
	"swing": "res://assets/audio/swing.wav",
	"hit": "res://assets/audio/hit.wav",
	"hit_heavy": "res://assets/audio/hit_heavy.wav",
	"bow": "res://assets/audio/bow.wav",
	"pistol": "res://assets/audio/pistol.wav",
	"magic": "res://assets/audio/magic.wav",
	"step": "res://assets/audio/step.wav",
	"death": "res://assets/audio/death.wav",
	"drink": "res://assets/audio/drink.wav",
}

var volume := 0.8
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for key in CLIPS:
		var s = load(CLIPS[key])
		if s != null:
			_streams[key] = s
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func play(key: String, pitch: float = 1.0, gain: float = 1.0) -> void:
	if not _streams.has(key) or _players.is_empty() or volume <= 0.01:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[key]
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = linear_to_db(clampf(volume * gain, 0.0, 1.0))
	p.play()
