extends RigidBody2D

@onready var player: PlayerController = %Player
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_body: CollisionShape2D = $CollisionShape2D
@onready var collision_area: CollisionShape2D = $Area2D/CollisionShape2D
@onready var timer: Timer = $Timer
@onready var dip_timer: Timer = $DipTimer

@export var normal_texture: Texture2D
@export var damaged_texture: Texture2D

var floating_vel := 0.0
var is_floating := false
var is_pod_damaged := false
var on_floor := false
var fixed_x := 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	fixed_x = global_position.x
	contact_monitor = true
	max_contacts_reported = 4
	timer.one_shot = true
	timer.wait_time = 1.0

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var transform = state.transform
	transform.origin.x = fixed_x	
	state.transform = transform
	var velocity = state.linear_velocity
	velocity.x = 0.0
	state.linear_velocity = velocity
	
	on_floor = false
	for i in range(state.get_contact_count()):
		var normal = state.get_contact_local_normal(i)
		if normal.dot(Vector2.UP) > 0.7:
			on_floor = true
			break

# Called every frame. 'delta' is the elapsed time since the previous frame.
func  _physics_process(delta: float) -> void:
	if is_floating and not is_pod_damaged:
		linear_velocity.y = floating_vel
	else:
		linear_velocity.y = move_toward(linear_velocity.y, 98.0, 98.0* delta)
	
	if is_pod_damaged and on_floor and timer.is_stopped():
		timer.start()


func _on_area_2d_body_entered(body: Node) -> void:
	if body == player:
		player.death()

func set_damaged(is_damaged: bool) -> void:
	if is_damaged:
		sprite.texture = damaged_texture
		is_floating = false
		is_pod_damaged = true
		collision_area.set_deferred("disabled", true)
	else:
		sprite.texture = normal_texture
		is_floating = true
		is_pod_damaged = false
		collision_area.set_deferred("disabled", false)
		

func _on_timer_timeout() -> void:
	set_damaged(false)
