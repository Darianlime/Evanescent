extends Node2D
@onready var player: PlayerController = %Player
@onready var music: Area2D = %SwitchMusicArea
@onready var center_cont_star = $CenterContainer
@onready var center_cont_mirror = $CanvasLayer/TextureRect
@onready var key_text = $CanvasLayer/TextureRect/RichTextLabel
@onready var sprite = $Sprite2D
@onready var audio : AudioStreamPlayer = $AudioStreamPlayer
@export var audio_win : AudioStream
@export var audio_lose : AudioStream
@export var is_good_ending := false
@export var open: Texture2D
@export var closed: Texture2D
var scale_star = 0.2
var waiting_to_continue := false
var triggered := false

signal ending(from_position)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	center_cont_star.scale = Vector2.ZERO
	center_cont_star.rotation = 0.0
	center_cont_mirror.scale = Vector2.ZERO
	center_cont_mirror.rotation = 0.0

func _input(event: InputEvent) -> void:
	if not waiting_to_continue:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		waiting_to_continue = false
		get_viewport().set_input_as_handled()
		continue_action()

func continue_action() -> void:
	get_tree().change_scene_to_file('res://Scenes/credits.tscn')
	pass

func _on_area_2d_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if triggered:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		player.camera.lock_to_position(global_position)
		player.input.locked = true
		if is_good_ending or player.key_count == player.all_keys_in_scene:
			music.audio_stream_main.stop()
			music.audio_stream_cave.stop()
			audio.stream = audio_win
			audio.play()
			sprite.texture = open
			await get_tree().create_timer(1.0).timeout
			var tween = create_tween().set_parallel(true)
			tween.tween_property(center_cont_star, "position:y", -18.0, 1.0)
			tween.tween_property(center_cont_star, "scale", Vector2(scale_star,scale_star), 1.0)
			tween.tween_property(center_cont_star, "rotation", deg_to_rad(360.0 * 3), 1.0)
			await tween.finished
			waiting_to_continue = true
		else:
			music.audio_stream_main.stop()
			music.audio_stream_cave.stop()
			audio.stream = audio_lose
			audio.play()
			sprite.texture = open
			await get_tree().create_timer(audio.stream.get_length()-0.3).timeout
			player.character_state(Character.State.DEATH)
			ending.emit(global_position)

func _on_death_layer_ending_finished() -> void:
	key_text.text = "[font_size=10] [/font_size]\n[img=128x128 valign=center]res://Sprites/Keying.png[/img]: %d/%d" % [player.key_count, player.all_keys_in_scene]
	if center_cont_mirror.texture:
		center_cont_mirror.size = center_cont_mirror.texture.get_size()
	
	center_cont_mirror.pivot_offset = center_cont_mirror.size / 2.0
	
	var screen_center = get_viewport_rect().size / 2.0
	center_cont_mirror.position = screen_center - center_cont_mirror.pivot_offset
	
	var target_y = center_cont_mirror.position.y
	var tween = create_tween().set_parallel(true)
	tween.tween_property(center_cont_mirror, "position:y", target_y, 1.0)
	tween.tween_property(center_cont_mirror, "scale", Vector2(0.4,0.4), 1.0)
	tween.tween_property(center_cont_mirror, "rotation", deg_to_rad(360.0 * 3), 1.0)
	await tween.finished
	waiting_to_continue = true
