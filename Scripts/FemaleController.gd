class_name FemaleController extends Character

@onready var umbrella_sprite : Sprite2D = $UmbrellaSprite
@onready var umbrella_collision : CollisionShape2D = $UmbrellaSprite/UmbrellaArea2D/CollisionShape2D
@onready var timer: Timer = $DashTimer
@export var umbrella_open_texture : Texture2D
@export var umbrella_closed_texture : Texture2D  
@export var pogo_distance := 300.0
@export var glide_fall_speed := 50.0   # px/s, the slowest you'll sink while gliding
@export var glide_brake := 1000.0      # px/s², how fast you slow down
@export var dash_distance := 80.0 	   # px
@export var dash_distance_up := 300.0   # px
@export var dash_time := 0.3 	     
@export var dash_cooldown := 0.75
@export var dash_up_cooldown := 1.25
@export var cancel_lockout := 0.06
var cooldown_left := 0.0
var is_dashing_on_cooldown = false
var is_dashing = false
var is_dashing_up = false
var dash_direction : Vector2 = Vector2.ZERO
var umbrella_mat : ShaderMaterial = material as ShaderMaterial
var pod_hit := false
var is_button_held := false
var controller_angle_zones = [-110,110,80,-80]
var mouse_angle_zones = [-134,135,45,-46]

# func init(_player: PlayerController) -> void:

func _on_dash_timer_timeout():
	is_dashing = false
	is_dashing_up = false
	is_dashing_on_cooldown = true
	cooldown_left = dash_cooldown

func dashing(direction : Vector2, _player : PlayerController, _input: PlayerInput, _delta: float):
	cooldown_left = maxf(cooldown_left - _delta, 0.0)

	if (_input.dash_pressed or _input.shoot_pressed) and not is_dashing and not is_dashing_up and cooldown_left <= 0.0:
		is_dashing_on_cooldown = false
		dash_direction = direction
		set_alt_sprite(true)
		if direction == Vector2.UP:
			_player.velocity.y = -dash_distance_up
			cooldown_left = dash_up_cooldown
			_player.character_state(Character.State.DASH_UP)
			is_dashing_up = true
			return
		else:
			timer.start(dash_time)
			_player.character_state(Character.State.DASH)
			is_dashing = true

	if is_dashing:
		var elapsed = dash_time - timer.time_left
		var opposite = dash_direction != Vector2.ZERO and signf(_input.direction) == -signf(dash_direction.x)

		if opposite and elapsed >= cancel_lockout:
			timer.stop()               
			is_dashing = false
			cooldown_left = dash_cooldown
			_player.velocity.x *= 0.25
		elif direction != Vector2.UP: 
			_player.velocity.x = dash_direction.x * (dash_distance / dash_time)
			_player.velocity.y = 0.0
			return

func umbrella_up(_player: PlayerController, _input: PlayerInput, _delta: float):
	umbrella_sprite.rotation = deg_to_rad(0)
	_player.is_floating = true
	dashing(Vector2.UP, _player, _input, _delta)
	if is_dashing_up and cooldown_left <= 0.0:
		is_dashing_up = false
	if not _player.is_on_floor() and not is_dashing_up:
		set_alt_sprite(false)
		cooldown_left = 0.0
		is_dashing = false	


func physics_update(_player: PlayerController, _input: PlayerInput, _delta: float) -> void:
	_player.move()

	var is_gliding := false
	var angle_zones = mouse_angle_zones
	var _mouse_direction = (get_global_mouse_position() - global_position).normalized()
	if _input.is_input_controller():
		_mouse_direction = Vector2(_input.direction, -_input.direction_v).normalized()
		angle_zones = controller_angle_zones
	var angle = _mouse_direction.angle() + PI / 2
	var angle_deg = wrapf(rad_to_deg(angle), -180.0, 180.0)

	if _input.reel_pressed:
		is_button_held = true
	
	if _input.reel_released:
		is_button_held = false

	if (is_button_held || _mouse_direction.length_squared() < 0.01) and _input.is_input_controller():
		umbrella_up(_player, _input, _delta)
		is_gliding = true
	elif !_player.is_on_floor() && (angle_deg < angle_zones[0] || angle_deg > angle_zones[1]):
		umbrella_sprite.rotation = deg_to_rad(180)
		_player.is_floating = false
		if pod_hit:
			_player.velocity.y = -pogo_distance
	elif angle_deg > angle_zones[2]:
		umbrella_sprite.rotation = deg_to_rad(90)
		umbrella_sprite.flip_h = false
		_player.is_floating = false
		dashing(Vector2.RIGHT, _player, _input, _delta)
	elif angle_deg < angle_zones[3]:
		umbrella_sprite.rotation = deg_to_rad(-90)
		umbrella_sprite.flip_h = true
		_player.is_floating = false
		dashing(Vector2.LEFT, _player, _input, _delta)
	else:
		umbrella_up(_player, _input, _delta)
		is_gliding = true
	
	if cooldown_left <= 0.0:
		is_dashing_on_cooldown = false

	if _player.is_on_floor() and not is_dashing_on_cooldown and not is_dashing:
		set_alt_sprite(false)
		is_dashing_up = false
		cooldown_left = 0.0

	if not _player.is_on_floor() and not is_dashing:
		_player.velocity += _player.get_gravity() * _delta
		if is_gliding and _player.velocity.y > glide_fall_speed and not is_dashing_up:
			_player.velocity.y = move_toward(_player.velocity.y, glide_fall_speed, glide_brake * _delta)

	_player.jump()

func get_form_name() -> String:
	return "Female"

func set_alt_sprite(enabled: bool) -> void:
	umbrella_sprite.texture = umbrella_closed_texture if enabled else umbrella_open_texture

func _on_umbrella_area_2d_body_entered(body: Node2D) -> void:
	# if body.is_in_group("seed_pod"):
	# 	pod_hit = true
	# 	body.set_damaged(pod_hit)
	pass


func _on_umbrella_area_2d_body_exited(body: Node2D) -> void:
	# pod_hit = false
	pass


func _on_umbrella_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("seed_pod"):
		pod_hit = true
		area.get_parent().set_damaged(pod_hit)


func _on_umbrella_area_2d_area_exited(area: Area2D) -> void:
	pod_hit = false
