class_name PlayerSounds extends SoundPlayer

enum Sound {
	GRASS,
	WOOD,
	ROCKS,
	JUMP_MALE,
	JUMP_FEMALE,
	LANDED,
	GRAPPLING,
	GRAPPLE_HIT,
	REELING,
	UMBRELLA_DASH,
	UMBRELLA_DASH_UP,
	DEATH
}

@export var sounds: Dictionary[Sound, AudioStream]

func _play_sound(key: Sound, has_random_start := false, keep_playing := false, priority := 0, restart := false) -> void:
	play_sound(sounds.get(key), has_random_start, keep_playing, priority, restart)

# func _play_sound(key: Sound, has_random_start := false, keep_playing := false, priority := 0) -> void:
# 	play_sound(sounds.get(key), has_random_start, keep_playing, priority)

func _stop_sound(max_priority := 0):
	stop_sound(max_priority)
