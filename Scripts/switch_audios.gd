extends Area2D

@onready var audio_stream_main : AudioStreamPlayer2D = $"../Player/AudioStreamPlayerMain"
@onready var audio_stream_cave : AudioStreamPlayer2D = $"../Player/AudioStreamPlayerCave"
@onready var gap_timer : Timer = $"Timer"
var is_switched := false
var fade_time := 2.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	audio_stream_cave.stop()
	audio_stream_main.play()
	audio_stream_main.finished.connect(audio_finished)
	audio_stream_cave.finished.connect(audio_finished)
	pass # Replace with function body.

func audio_finished():
	gap_timer.start()

func fade_to_cave() -> void:
	audio_stream_cave.volume_db = -80.0               
	var t := create_tween()
	t.tween_property(audio_stream_main, "volume_db", -80.0, fade_time)
	t.tween_callback(audio_stream_main.stop)           
	t.tween_callback(audio_stream_cave.play)
	t.tween_property(audio_stream_cave, "volume_db", 0.0, fade_time)

func _on_body_entered(body: Node2D) -> void:
	if is_switched or not body is PlayerController:
		return
	is_switched = true
	fade_to_cave()

func _on_timer_timeout() -> void:
	if is_switched:
		audio_stream_cave.play()
	else:
		audio_stream_main.play()
