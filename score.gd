extends Node

const TRACKS := [preload("res://assets/Orbit.ogg"), preload("res://assets/Pulse.ogg"), preload("res://assets/Threshold.ogg")]
var players: Array[AudioStreamPlayer] = []
var intensity := 0.0
var enabled := false

func _ready() -> void:
	for track: AudioStreamOggVorbis in TRACKS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		track.loop = true
		player.stream = track
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_db = -80
		players.append(player)

func enable(value: bool) -> void:
	enabled = value
	if DisplayServer.get_name() == "headless":
		return
	for player in players:
		player.playing = enabled

# All three loops are 48 seconds in the same key and metre.
func mix_to(delta: float, containment: float) -> void:
	intensity = move_toward(intensity,clampf(containment/100.0,0,1),delta*0.25)
	if not enabled:
		return
	players[0].volume_db = -9 - intensity*3
	players[1].volume_db = linear_to_db(maxf(.0001,.37*smoothstep(.04,.65,intensity)))
	players[2].volume_db = linear_to_db(maxf(.0001,.41*smoothstep(.48,.98,intensity)))
