class_name ChainGun
extends Node2D

var player: CharacterBody2D
var player_pin_joint: PinJoint2D

var chain_gun_pos_offset: Vector2
var chain_tip: RigidBody2D
var chains: Array[RigidBody2D] = []
var chain_direction: Vector2
var chain_start: Vector2
var chain_end: Vector2
var perpendicular : Vector2
var chain_distance := 0.0
var shoot_progress := 0.0
var grapple_point := Vector2.ZERO
var rope_length := 0.0
var reel_remaining_segments := 0

var hit_joint : PinJoint2D
var grapple_anchor : StaticBody2D

var is_shooting = false
var is_retracting = false
var is_chain_retracted_out = false
var is_physics_chain = false
var is_chain_tip_hit = false
var is_grappling = false
var is_reeling = false
@export var shoot_speed = 1000.0
@export var reel_speed := 400.0
@export var min_segments := 1       
@export var chain_segments := 16
@export_range(0.0, 1.0) var straighten := 0.7
@export var link_linear_damp := 3.0
@export var link_angular_damp := 8.0
@export var link_gravity_scale := 0.6
var link_spacing := 8.0                
var min_length: float:                
	get:
		return min_segments * link_spacing
@export var wobble_amplitude := 20.0
@export var wobble_frequency := 6.0

var segment_length = 8.0
var delay: float:
	get:
		return segment_length / shoot_speed
var target_distance: float:
	get:
		return chain_segments * segment_length
var actual_target_distance: float = 0

const chain_tip_init = preload("res://Scenes/Player/chain_tip.tscn")
const chain_init = preload("res://Scenes/Player/chain.tscn")

var chain_gun : Node2D
var chain_line: Line2D

var ray_exclude: Array[RID] = []
var sweep_from := Vector2.ZERO

const CHAIN_GUN_NAME = "ChainGun"

func initialize(player_ref: CharacterBody2D, pin_joint_ref: PinJoint2D):
	player = player_ref
	player_pin_joint = pin_joint_ref

func sweep(from: Vector2, to: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.exclude = ray_exclude         
	return get_world_2d().direct_space_state.intersect_ray(query)

func on_chain_hit(body: Node, is_wood: bool) -> void:
	if is_chain_tip_hit:
		return
	if not is_wood:
		retract_chain()
		return

	is_chain_tip_hit = true

	var spawn = player.chain_spawn.global_position
	var tip_pos = chain_tip.global_position
	var hit_distance = spawn.distance_to(tip_pos)

	# keep enough links to span the distance, never fewer than min_segments
	var keep := mini(maxi(ceili(hit_distance / segment_length), min_segments), chains.size())
	for i in range(chains.size() - 1, keep - 1, -1):
		if is_instance_valid(chains[i]):
			chains[i].queue_free()
		chains.remove_at(i)

	link_spacing = hit_distance / maxi(chains.size(), 1)

	shoot_progress = 1.0 
	for i in chains.size():
		chains[i].global_position = spawn.lerp(tip_pos, (i + 0.5) / chains.size())

	grapple_anchor = StaticBody2D.new()
	get_tree().current_scene.add_child(grapple_anchor)
	grapple_anchor.global_position = tip_pos

	hit_joint = PinJoint2D.new()
	get_tree().current_scene.add_child(hit_joint)
	hit_joint.node_a = grapple_anchor.get_path()
	hit_joint.node_b = chain_tip.get_path()

	is_grappling = true
	grapple_point = tip_pos
	rope_length = player.global_position.distance_to(grapple_point)
	reel_remaining_segments = chains.size()

func reel_chain(delta):
	if !is_grappling:
		return
	is_reeling = true
	rope_length = maxf(min_length, rope_length - reel_speed * delta)

	var wanted := maxi(ceili(rope_length / link_spacing), min_segments)
	while chains.size() > wanted:
		var front = chains.pop_front()
		if is_instance_valid(front):
			front.queue_free()
	reel_remaining_segments = wanted

	if not chains.is_empty():
		player_pin_joint.node_b = chains[0].get_path()
	

func retract_chain():
	if is_retracting:
		return
	is_retracting = true 
	is_chain_tip_hit = true
	is_shooting = false
	is_physics_chain = false
	is_grappling = false
	is_reeling = false
	retract.call_deferred()

func retract():
	if hit_joint:
		hit_joint.queue_free()
		hit_joint = null

	if grapple_anchor:
		grapple_anchor.queue_free()
		grapple_anchor = null

	# Disconnect player
	player_pin_joint.node_b = NodePath()

	# Disable chain physics while retracting
	for chain in chains:
		var joint: PinJoint2D = chain.get_node("PinJoint2D")
		joint.node_a = NodePath()
		joint.node_b = NodePath()

		chain.freeze = true
	
	if chain_tip:
		chain_tip.freeze = true

	while chains.size() > 0:
		var first_chain = chains.pop_front()
		first_chain.queue_free()

		if chains.size() > 0:
			var direction = (player.chain_spawn.global_position - chains[0].global_position).normalized()

			chains[0].global_position = (player.chain_spawn.global_position - direction * segment_length)

		for i in range(1, chains.size()):
			var direction = (chains[i - 1].global_position - chains[i].global_position).normalized()
			chains[i].global_position = (chains[i - 1].global_position - direction * segment_length)

		if chain_tip and chains.size() > 0:
			var direction = (chains.back().global_position - chain_tip.global_position).normalized()
			chain_tip.global_position = (chains.back().global_position - direction * segment_length)
			chain_tip.rotation = direction.angle() + PI / 2

		update_physics_chain()

		await get_tree().create_timer(delay).timeout

	# Remove hook
	if chain_tip:
		chain_tip.queue_free()
		chain_tip = null

	player_pin_joint.node_b = NodePath()

	chains.clear()
	chain_line.clear_points()

	chain_line.queue_free()
	queue_free()
	chain_line = null
	chain_gun = null

	is_retracting = false
	is_chain_retracted_out = false

func shoot_chain(_player: PlayerController, _input: PlayerInput):
	if is_retracting or is_shooting or is_chain_retracted_out:
		return

	chain_line.top_level = true                      
	chain_line.global_transform = Transform2D.IDENTITY
	chain_line.joint_mode = Line2D.LINE_JOINT_ROUND  
	chain_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	chain_line.end_cap_mode = Line2D.LINE_CAP_ROUND

	is_chain_tip_hit = false
	shoot_progress = 0
	actual_target_distance = target_distance

	chain_start = player.chain_spawn.global_position
	if _input.is_input_controller():
		chain_direction = Vector2(_input.direction, -_input.direction_v).normalized()
	else:
		chain_direction = (get_global_mouse_position() - chain_start).normalized()
	chain_end = chain_start + chain_direction * target_distance
	var angle = chain_direction.angle() + PI / 2

	chain_tip = chain_tip_init.instantiate()
	add_child(chain_tip)
	chain_tip.hit_object.connect(on_chain_hit)
	chain_tip.global_position = chain_start
	chain_tip.global_rotation = angle
	chain_tip.lock_rotation = true
	chain_tip.freeze = true

	for i in range(chain_segments):
		var chain : RigidBody2D = chain_init.instantiate()
		add_child(chain)

		chain.global_rotation = angle
		chain.lock_rotation = true
		chain.freeze = true
		chain.visible = false

		chains.append(chain)

	ray_exclude = [player.get_rid(), chain_tip.get_rid()]
	for c in chains:
		ray_exclude.append(c.get_rid())
	sweep_from = player.global_position

	perpendicular = Vector2(-chain_direction.y, chain_direction.x)

	is_shooting = true
	is_chain_retracted_out = true

func update_chain(delta):
	if !is_shooting:
		return

	chain_start = player.chain_spawn.global_position
	shoot_progress = move_toward(shoot_progress, 1.0, shoot_speed * delta / actual_target_distance)
	if shoot_progress >= 1.0:
		shoot_progress = 1.0
		activate_chain_physics()
		return

	var current_distance = actual_target_distance * shoot_progress

	var wanted_tip = chain_start + chain_direction * current_distance
	var hit := sweep(sweep_from, wanted_tip)
	if hit:
		current_distance = clampf((hit.position - chain_start).dot(chain_direction), 0.0, current_distance)

	var points := PackedVector2Array()
	var resolution := 40

	# Wobble gets weaker as the shot progresses
	var wave_strength = 1.0 - shoot_progress

	for i in range(resolution + 1):
		var t := float(i) / resolution
		var distance = current_distance * t
		var envelope := sin(t * PI)

		var wave = (
			sin(t * PI * 2.0 * wobble_frequency)
			* wobble_amplitude
			* envelope
			* wave_strength
		)

		var base_position = chain_start + chain_direction * distance
		var position = base_position + perpendicular * wave
		points.append(to_local(position))

	chain_line.points = points

	for i in range(chains.size()):
		var t := float(i + 0.5) / chains.size()
		var distance = current_distance * t

		var position = chain_start + chain_direction * distance
		chains[i].global_position = position

	var hook_position = chain_start + chain_direction * current_distance
	if hit:
		hook_position = hit.position
	chain_tip.global_position = hook_position
	sweep_from = hook_position

	if hit:
		var body: Node = hit.collider
		on_chain_hit(body, body.is_in_group("wood"))

func activate_chain_physics():
	is_shooting = false
	is_physics_chain = true
	var previous: RigidBody2D = chain_tip
	chain_tip.lock_rotation = false
	chain_tip.freeze = false
	for i in range(chains.size() - 1, -1, -1):
		var joint: PinJoint2D = chains[i].get_node("PinJoint2D")
		joint.node_a = previous.get_path()
		joint.node_b = chains[i].get_path()

		var link := chains[i]
		link.freeze = false
		link.lock_rotation = false
		link.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
		link.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
		link.linear_damp = link_linear_damp
		link.angular_damp = link_angular_damp
		link.gravity_scale = link_gravity_scale

		previous = link

	player_pin_joint.node_a = player.get_path()
	player_pin_joint.node_b = previous.get_path()

func update_physics_chain():
	var a = player.chain_spawn.global_position
	var b = chain_tip.global_position
	var points := PackedVector2Array()
	points.append(a)
	for i in chains.size():
		var p := chains[i].global_position
		if is_grappling: 
			p = p.lerp(a.lerp(b, (i + 0.5) / chains.size()), straighten)
		points.append(p)
	points.append(b)
	chain_line.points = points
