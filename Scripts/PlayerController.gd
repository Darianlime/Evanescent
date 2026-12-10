class_name PlayerController extends CharacterBody2D

signal s_death()
signal e_death()

@onready var coyote_timer : Timer = $CoyoteTimer
@onready var chain_spawn : Marker2D = $ChainSpawnMarker
@onready var pin_joint : PinJoint2D = $PinJoint2D
@onready var camera: Camera2D = $Camera2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var input: PlayerInput = $PlayerInput
@onready var player_sounds : PlayerSounds = $PlayerSounds 
@onready var wind_sound : AudioStreamPlayer = $AudioStreamWind

@export var walk_speed = 120.0
@export var jump_height := 50.0
# @export_range(0, 1) var decelerate_on_jump_release = 0.5
@export var camera_offset : Vector2 = Vector2(0.0, -80.0)
@export var is_starting_form_male = true
@export var player_mirror_offset := Vector2(24.0,0.0)
@export var start_position := Vector2(-270.0, 15.0)

@export_range(0, 1) var acceleration := 0.1
@export_range(0, 1) var deceleration := 0.1

@export var wind_min_speed := 50.0                
@export var wind_max_speed := 300.0                
@export var wind_pitch_range := Vector2(1.0, 1.6)
@export_range(0.0, 1.0) var wind_max_volume := 1.5

var wind_active := false
var wind_gate := 0.0  

var male_form = preload("res://Scenes/Player/male_form.tscn")
var female_form = preload("res://Scenes/Player/female_form.tscn")
var current_player_form: Character 
var other_form: Character 
var starting_form: PackedScene   # the scene the player began as
var partner_form: PackedScene    # the scene the player began paired with
var male_form_string : String = "Male"
var female_form_string : String = "Female"
var player_mat : ShaderMaterial
var mirror_player_mat : ShaderMaterial

var active_mirror : Mirror
var checkpoint_mirror : Mirror

var keys_collected : Array[Key] = []
var key_count : int = 0
var all_keys_in_scene : int = 0

var is_floating := false
var was_on_floor := false

var last_facing_direction: float = 1.0

var is_dead = false
var death_pos : Vector2 = Vector2.ZERO
var death_timer : Timer = Timer.new()


func _ready() -> void:
	starting_form = male_form if is_starting_form_male else female_form
	partner_form = female_form if is_starting_form_male else male_form
	current_player_form = starting_form.instantiate()
	other_form = partner_form.instantiate()
	add_child(current_player_form)
	add_child(other_form)
	other_form.position = player_mirror_offset
	player_mat = current_player_form.material as ShaderMaterial
	mirror_player_mat = other_form.material as ShaderMaterial
	mirror_player_mat.set_shader_parameter("min_x", active_mirror.MAX_CLIP)
	mirror_player_mat.set_shader_parameter("max_x", active_mirror.MAX_CLIP)

	current_player_form.init(self)
	other_form.init(self)

	wind_sound.volume_db = -80.0
	wind_sound.play()

	current_player_form.animation_tree.active = true
	current_player_form.animation_tree["parameters/playback"].start("idle")
	camera.focus_on(current_player_form)

	death_timer.wait_time = 1.0
	death_timer.one_shot = true
	add_child(death_timer)
	death_timer.timeout.connect(_death_timer_timeut)

func _death_timer_timeut():
	print("death_timer_out")
	e_death.emit()
	is_dead = false
	var sub: Camera2D = get_tree().current_scene.sub_camera
	# sub.snap_to(current_player_form)
	camera.copy_view_from(sub, current_player_form)

func _process(delta: float) -> void:
	if is_dead and death_timer.is_stopped():
		death_timer.start()
		input.disable_for(death_timer.wait_time)
		camera.lock_to_position(death_pos)

	if not keys_collected.is_empty() and is_on_floor():
		keys_collected.clear()
	current_player_form.process_update(self, delta)
	update_animation()

func _physics_process(delta: float) -> void:
	wind_active = false

	update_active_mirror()

	current_player_form.physics_update(self, input, delta)

	was_on_floor = is_on_floor();
	move_and_slide()
	if was_on_floor and !is_on_floor() and velocity.y >= 0:
		coyote_timer.start();

	current_player_form.physics_update_after_move_and_slide(self, input, delta)

	update_wind(delta)

	for i in range(get_slide_collision_count()):
		if get_slide_collision(i).get_collider().is_in_group("hazards"):
			if not is_dead:
				death()
				break

func death():
	is_dead = true
	for key in keys_collected:
		key.reset_key()
	keys_collected.clear()
	death_pos = global_position
	s_death.emit()
	character_state(Character.State.DEATH)
	await get_tree().physics_frame
	if checkpoint_mirror == null:       
		global_position = start_position
		return
	global_position = checkpoint_mirror.respawn.global_position
	if not checkpoint_mirror.clockwise:
		if current_player_form.get_form_name() == male_form_string:
			if current_player_form.chain_gun:
				current_player_form.chain_gun.retract_chain()
			swap_form()
			checkpoint_mirror.spiral_progress = 1.0
	else:
		if current_player_form.get_form_name() == female_form_string:
			swap_form()
			checkpoint_mirror.spiral_progress = 0.0
		else:
			if current_player_form.chain_gun:
				current_player_form.chain_gun.retract_chain()

func get_jump_velocity(height: float, gravity: float) -> float:
	var g_dt := gravity / Engine.physics_ticks_per_second
	return -(sqrt(g_dt * g_dt + 8.0 * gravity * height) - g_dt) / 2.0

func get_rectangle_size() -> Vector2:
	var rect_shape = collision.shape as RectangleShape2D
	if rect_shape:
		return rect_shape.extents * 2.0
	return Vector2.ZERO

func update_active_mirror() -> void:
	if active_mirror and active_mirror.is_in_range(self):
		return

	var best: Mirror = null
	var best_d := INF
	for m in Mirror.objects:
		if not m.is_in_range(self):
			continue
		var d := m.global_position.distance_squared_to(global_position)
		if d < best_d:
			best = m
			best_d = d

	if best == active_mirror:
		return
	if active_mirror:
		other_form_postiion_swap()
	active_mirror = best
	print("active mirror")
	if active_mirror:
		other_form_postiion_swap()
		update_forms_mirror_clipping();

func other_form_postiion_swap():
	if active_mirror.global_position.x > current_player_form.global_position.x:
		other_form.position = player_mirror_offset
	else:
		other_form.position = -player_mirror_offset
	if current_player_form.get_form_name() == male_form_string:
		if current_player_form.chain_gun:
			current_player_form.chain_gun.retract_chain()

func update_forms_mirror_clipping():
	player_mat = current_player_form.material as ShaderMaterial
	mirror_player_mat = other_form.material as ShaderMaterial
	if active_mirror.global_position.x > current_player_form.global_position.x:
		player_mat.set_shader_parameter("min_x", -active_mirror.MAX_CLIP)
		player_mat.set_shader_parameter("max_x", active_mirror.mirror_clip_max_x)
		mirror_player_mat.set_shader_parameter("min_x", active_mirror.mirror_clip_min_x)
		mirror_player_mat.set_shader_parameter("max_x", active_mirror.MAX_CLIP)
	else:
		player_mat.set_shader_parameter("min_x", active_mirror.mirror_clip_min_x)
		player_mat.set_shader_parameter("max_x", active_mirror.MAX_CLIP)
		mirror_player_mat.set_shader_parameter("min_x", -active_mirror.MAX_CLIP)
		mirror_player_mat.set_shader_parameter("max_x", active_mirror.mirror_clip_max_x)

	for mat in [player_mat, mirror_player_mat]:
		mat.set_shader_parameter("mirror_left", active_mirror.mirror_clip_min_x)
		mat.set_shader_parameter("mirror_right", active_mirror.mirror_clip_max_x)
		mat.set_shader_parameter("mirror_bottom", active_mirror.get_clip_bottom_y())

func swap_form():
	var new_pos = current_player_form.position - other_form.position
	var current_pos = current_player_form.position
	var tmp := current_player_form
	current_player_form = other_form
	other_form = tmp
	#move_and_collide(new_pos - global_position)
	current_player_form.position = current_pos 
	other_form.position = new_pos 
	global_position -= new_pos
	#other_form.position = Vector2.ZERO

func move(): 
	if input.direction:
		velocity.x = move_toward(velocity.x, walk_speed * input.direction, walk_speed * acceleration)
		if is_on_floor():
			character_state(Character.State.RUNNING)
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed * deceleration)

	if velocity.is_zero_approx():
		character_state(Character.State.IDLE)

func jump():
	if input.jump_pressed and (is_on_floor() or !coyote_timer.is_stopped()):
		velocity.y = get_jump_velocity(jump_height, get_gravity().y)
		coyote_timer.stop();
		character_state(Character.State.JUMP)

func update_wind(delta: float) -> void:
	var open := wind_active and not is_on_floor()
	wind_gate = move_toward(wind_gate, 1.0 if open else 0.0, delta / (0.05 if open else 0.3))
	var t := clampf(inverse_lerp(wind_min_speed, wind_max_speed, velocity.length()), 0.0, 1.0)
	wind_sound.volume_db = linear_to_db(maxf(t * wind_gate * wind_max_volume, 0.0001))
	wind_sound.pitch_scale = lerpf(wind_pitch_range.x, wind_pitch_range.y, t)

func is_current_form_male():
	return current_player_form.get_form_name() == male_form_string

func update_animation():
	current_player_form.animation_tree["parameters/conditions/idle"] = velocity == Vector2.ZERO
	current_player_form.animation_tree["parameters/conditions/is_moving"] = velocity != Vector2.ZERO
	other_form.animation_tree["parameters/conditions/idle"] = velocity == Vector2.ZERO
	other_form.animation_tree["parameters/conditions/is_moving"] = velocity != Vector2.ZERO
	if input.direction != 0:
		last_facing_direction = sign(input.direction)

	if input.direction != 0:
		current_player_form.animation_tree.set("parameters/idle/blend_position", last_facing_direction)
		current_player_form.animation_tree.set("parameters/running/blend_position", last_facing_direction)
		other_form.animation_tree.set("parameters/idle/blend_position", last_facing_direction)
		other_form.animation_tree.set("parameters/running/blend_position", last_facing_direction)

func character_state(current_state: Character.State):
	match current_state:
		Character.State.IDLE:
			player_sounds._stop_sound()
		Character.State.JUMP:
			if is_current_form_male():
				player_sounds._play_sound(PlayerSounds.Sound.JUMP_MALE, false, false, 1, true)
			else:
				player_sounds._play_sound(PlayerSounds.Sound.JUMP_FEMALE, false, false, 1, true)
		Character.State.RUNNING:
			player_sounds._play_sound(PlayerSounds.Sound.GRASS, true)
		Character.State.DASH:
			player_sounds._play_sound(PlayerSounds.Sound.UMBRELLA_DASH, false, false, 2, true)
		Character.State.DASH_UP:
			player_sounds._play_sound(PlayerSounds.Sound.UMBRELLA_DASH_UP, false, false, 2, true)
		Character.State.REELING:
			player_sounds._play_sound(PlayerSounds.Sound.REELING, false, false, 2, true)
		Character.State.GRAPPLE:
			player_sounds._play_sound(PlayerSounds.Sound.GRAPPLING, false, false, 2, true)
		Character.State.GRAPPLE_HIT:
			player_sounds._play_sound(PlayerSounds.Sound.GRAPPLE_HIT, false, false, 2, true)
		Character.State.DEATH:
			player_sounds._play_sound(PlayerSounds.Sound.DEATH, false, true, 10)
