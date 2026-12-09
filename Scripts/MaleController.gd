class_name MaleController extends Character

@onready var chain_gun: ChainGun
@onready var timer: Timer = $DashTimer

@export var swing_speed = 300.0
@export var max_jump_height = 96.0
@export var charge_time := 0.7
@export var release_boost := 140.0 
@export var release_angle := 30.0 
@export var release_control_lock := 0.25
@export var dash_distance := 64.0 	  
@export var dash_time := 0.3 	 
@export var dash_cooldown := 0.6
@export var wall_check_distance := 2.0
@export var wall_bounce_speed := 110.0
@export var wall_bounce_lock := 0.2

const chain_gun_scene = preload("res://Scenes/Player/chain_gun.tscn")
var is_jump_held := false
var new_jump_height : float = 0.0
var cooldown_left := 0.0
var is_dashing = false
var dash_vector = Vector2.ZERO
var launch_time_left := 0.0
var reeling = false
var is_launched = false

func _on_dash_timer_timeout():
	is_dashing = false
	cooldown_left = dash_cooldown

# Called when the node enters the scene tree for the first time.
func init(_player: PlayerController) -> void:
	pass
	#chain_gun.initialize(self, pin_joint)

func process_update(_player: PlayerController, _delta: float) -> void:
	if !chain_gun:
		return
	if chain_gun.is_physics_chain:
		chain_gun.update_physics_chain()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func physics_update(_player: PlayerController, _input: PlayerInput, _delta: float) -> void:
	launch_time_left = maxf(launch_time_left - _delta, 0.0)
	cooldown_left = maxf(cooldown_left - _delta, 0.0)

	var side := wall_side(_player)
	var hugging := side != 0 and signf(_input.direction) == side
	if _player.input.jump_pressed and hugging and not is_dashing and cooldown_left == 0.0 and not _player.is_on_floor():
		timer.start(dash_time)
		is_dashing = true
		_player.velocity.y = _player.get_jump_velocity(_player.jump_height, _player.get_gravity().y)
		_player.velocity.x = -side * wall_bounce_speed
		_player.character_state(Character.State.JUMP)
		return  

	if _player.is_on_floor():
		is_launched = false
		launch_time_left = 0.0 

	if not _player.is_on_floor():
		_player.velocity += _player.get_gravity() * _delta

	if chain_gun && chain_gun.is_grappling && !_player.is_on_floor():
		_player.coyote_timer.stop();
		if _input.direction:
			_player.velocity.x += _input.direction * swing_speed * _player.acceleration 
	elif launch_time_left > 0.0:
		pass  
	else:
		_player.move()

	_player.jump()


func physics_update_after_move_and_slide(_player: PlayerController, _input: PlayerInput, _delta: float) -> void:
	apply_grapple_constraint(_player)

	# shoot chain
	if _input.shoot_pressed:
		chain_gun = chain_gun_scene.instantiate()
		get_tree().current_scene.add_child(chain_gun)
		chain_gun.chain_line = chain_gun.get_node("Line2D")
		chain_gun.initialize(_player, _player.pin_joint)
		_player.character_state(Character.State.GRAPPLE)
		chain_gun.shoot_chain(_player, _input)

	if chain_gun and chain_gun.is_shooting:
		chain_gun.update_chain(_delta)

	if _input.reel_pressed:
		reeling = true

	if reeling and chain_gun:
		chain_gun.reel_chain(_delta)

	_player.wind_active = (is_instance_valid(chain_gun) and chain_gun.is_grappling) or launch_time_left > 0.0 or is_launched

	if not chain_gun:
		reeling = false
		return

	if chain_gun.is_retracting:
		return

	#retract
	if _input.jump_pressed:
		if chain_gun.is_grappling and not abs(wall_side(_player)):         
			launch_from_rope(_player, _input)
			is_launched = true
		chain_gun.retract_chain()
	elif _input.shoot_released:
		chain_gun.retract_chain()

func launch_from_rope(_player: PlayerController, _input: PlayerInput) -> void:
	var dir := signf(_player.velocity.x) 
	if dir == 0.0:
		dir = signf(_input.direction)
	if dir == 0.0:
		return                              

	var old_speed := _player.velocity.length()
	var a := deg_to_rad(release_angle)
	_player.velocity += Vector2(cos(a) * dir, -sin(a)) * release_boost
	#_player.velocity = _player.velocity.limit_length(maxf(release_speed_cap, old_speed))
	launch_time_left = release_control_lock
	
func apply_grapple_constraint(_player: PlayerController):
	if !chain_gun:
		return
	if !chain_gun.is_grappling || chain_gun.is_retracting:
		return

	var anchor: Vector2 = chain_gun.grapple_point
	var offset := _player.global_position - anchor
	var distance := offset.length()
	if distance <= chain_gun.rope_length or distance < 0.001:
		return

	var outward := offset / distance
	var pull := anchor + outward * chain_gun.rope_length - _player.global_position

	var hit := _player.move_and_collide(pull)
	if hit:
		_player.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
		_player.velocity = _player.velocity.slide(hit.get_normal())
		chain_gun.rope_length = maxf(chain_gun.rope_length, _player.global_position.distance_to(anchor))

	var new_outward := (_player.global_position - anchor).normalized()
	var outward_speed := _player.velocity.dot(new_outward)
	if outward_speed > 0.0:
		_player.velocity -= new_outward * outward_speed

func wall_side(player: PlayerController) -> int:  
	for dir in [-1, 1]:
		if player.test_move(player.global_transform, Vector2(dir * wall_check_distance, 0.0)):
			return dir
	return 0

func get_form_name() -> String:
	return "Male"
