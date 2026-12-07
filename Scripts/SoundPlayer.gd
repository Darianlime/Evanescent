class_name SoundPlayer extends AudioStreamPlayer2D

var current_priority := 0
var keep_going := false

func play_sound(new_stream: AudioStream, has_random_start := false, keep_playing := false, priority := 0, restart := false) -> void:
	if new_stream == null:
		push_warning("%s: no sound assigned for that key" % name)
		return
	if playing and priority < current_priority:
		return       
	if stream == new_stream and playing and not restart:
		return                     
	keep_going = keep_playing
	current_priority = priority 
	stream = new_stream
	play(randf_range(0.0, new_stream.get_length()) if has_random_start else 0.0)

func stop_sound(max_priority := 0):
	if keep_going or current_priority > max_priority:
		return
	stop()

