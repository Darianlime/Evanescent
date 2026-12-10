class_name Mirror extends Node2D

static var objects: Array[Mirror] = []

@export var camera_offset : Vector2 = Vector2(0.0, 0.0)
@export var camera_distance_lock := 50.0
@export var clockwise := false
@export var darkness_start := false
@export var darkness_end := false

@onready var player: PlayerController = %Player
@onready var mirror_collision: CollisionShape2D = $Area2D/CollisionShape2D
@onready var respawn: Node2D = $RespawnPoint
@onready var lock_zone: Area2D = $LockZone
@onready var mirror_middle_tex : TextureRect = $Middle
@export var bottom_padding := 8.0
#@onready var player_sprite: Sprite2D = player.get_node("Sprite2D")

const MAX_CLIP = 1000000.0
var mirror_clip_min_x := 0.0
var mirror_clip_max_x := 0.0
var mirror_clip_max_y := 0.0
var progress_start := 0.0  # world state on the side the player arrives from
var progress_end := 1.0    # world state on the far side

var camera_locked_to_target := false
var is_player_coming_left := true
var entered_from_left := true
var mirror_size := Vector2.ZERO

var sub_camera_locked := false

var spiral_progress := 0.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if value == spiral_progress:
			return
		spiral_progress = value
		RenderingServer.global_shader_parameter_set("spiral_progress", spiral_progress)

var fade_to_darkness := 0.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if value == fade_to_darkness:
			return
		fade_to_darkness = value
		RenderingServer.global_shader_parameter_set("fade_to_darkness", fade_to_darkness)

func is_in_range(p: Node2D) -> bool:
	return lock_zone.overlaps_body(p)

func get_clip_bottom_y() -> float:
	var bottom_left := mirror_middle_tex.get_global_transform() * Vector2(0.0, mirror_middle_tex.size.y)
	return bottom_left.y + bottom_padding
	
func _ready() -> void:
	objects.append(self)
	var rect := mirror_collision.shape as RectangleShape2D
	assert(rect != null, "Mirror collision must be a RectangleShape2D")
	mirror_size = rect.size

	# player_mat = player.current_player_form.get_node("Sprite2D").material as ShaderMaterial
	# mirror_player_mat = player.other_form.get_node("Sprite2D").material as ShaderMaterial
	var mirror_size_half := mirror_size / 2.0
	mirror_clip_max_x = global_position.x + mirror_size_half.x
	mirror_clip_min_x = global_position.x - mirror_size_half.x
	mirror_clip_max_y = global_position.y - mirror_size_half.y

	# player_mat.set_shader_parameter("max_x", mirror_clip_max_x)
	# mirror_player_mat.set_shader_parameter("min_x", mirror_clip_min_x)
	if clockwise:
		progress_start = 1.0
		progress_end = 0.0

func _process(_delta: float) -> void:
	var is_active := player.active_mirror == self
	update_main_camera_lock(is_active and not player.is_dead)
	update_sub_camera_lock(is_active and player.is_dead)
	if not is_active:
		return
	# if player.is_dead:
	# 	if player.active_mirror != self:
		
	# 		if camera_locked_to_target:
	# 			update_sub_camera_lock(false)
	# 		return
	# 	update_sub_camera_lock(true)
	# else:
	# 	if player.active_mirror != self:
	# 		if camera_locked_to_target:     
	# 			update_camera_lock(false)
	# 		return
	# 	update_camera_lock(true)      
	update_spiral_center()    
	var t := clampf(calc_progress(), 0.0, 1.0)
	if darkness_start:
		RenderingServer.global_shader_parameter_set("is_spiral_clockwise_darkness", false)
		fade_to_darkness = lerpf(0.0, 1.0, t)
	if darkness_end:
		RenderingServer.global_shader_parameter_set("is_spiral_clockwise_darkness", true)
		fade_to_darkness = lerpf(1.0, 0.0, t)
	spiral_progress = lerpf(progress_start, progress_end, t)


func _exit_tree() -> void:
	objects.erase(self)

func calc_progress() -> float:
	var player_half = player.get_rectangle_size().x / 2.0
	var mirror_half := mirror_size.x / 2.0
	var travel = mirror_size.x * 0.75 + player_half
	var player_x = player.collision.global_position.x

	if is_player_coming_left:
		var overlap = (player_x + player_half) - (global_position.x - mirror_half)
		return overlap / travel
	else:
		var overlap = (global_position.x + mirror_half) - (player_x - player_half)
		return 1.0 - overlap / travel

func update_main_camera_lock(want_lock: bool) -> void:
	var cam := player.camera
	if want_lock and cam.lock_owner != self:
		cam.lock_to_position(global_position, self)
	elif not want_lock and cam.lock_owner == self:
		cam.focus_on(player.current_player_form)

func update_sub_camera_lock(should_lock: bool) -> void:
	if should_lock == sub_camera_locked:
		return
	sub_camera_locked = should_lock
	var cam = get_tree().current_scene.sub_camera
	if should_lock:
		cam.lock_to_position(global_position)
	else:
		cam.focus_on(player.current_player_form)

func update_spiral_center() -> void:
	var vp := get_viewport()
	var screen_pos := vp.get_canvas_transform() * mirror_collision.global_position
	var uv := screen_pos / vp.get_visible_rect().size
	RenderingServer.global_shader_parameter_set("spiral_center", uv)

# func spawn_mirror_character() -> void:
# 	if current_mirror_character:
# 		return
# 	current_mirror_character = mirror_character.instantiate()
# 	mirror_player_mat = current_mirror_character.get_node("Sprite2D").material as ShaderMaterial
# 	mirror_player_mat.set_shader_parameter("min_x", mirror_clip_min_x)
# 	player.add_child(current_mirror_character)
# 	current_mirror_character.position = Vector3()
# 	#player_remote.remote_path = current_mirror_character.get_path()
	

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body == player:
		entered_from_left = player.global_position.x < global_position.x
		RenderingServer.global_shader_parameter_set("is_spiral_clockwise", clockwise)
		#player_mat.set_shader_parameter("max_y", mirror_clip_max_y)
		print(spiral_progress)
		if player.current_player_form.get_form_name() == player.male_form_string:
			if player.current_player_form.chain_gun:
				player.current_player_form.chain_gun.retract_chain()
		# if is_player_coming_left:
		# 	RenderingServer.global_shader_parameter_set("is_spiral_switching_colors", false)
		# 	spiral_progress = 0.0
		# else:
		# 	RenderingServer.global_shader_parameter_set("is_spiral_switching_colors", false)
		# 	spiral_progress = 1.0

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body != player:
		return
	var x := player.global_position.x
	var crossed = (entered_from_left and x >= mirror_clip_max_x) or (not entered_from_left and x <= mirror_clip_min_x)

	if x <= mirror_clip_min_x:
		is_player_coming_left = true  
	elif x >= mirror_clip_max_x:
		is_player_coming_left = false

	if not crossed:
		return          
	if player.current_player_form.get_form_name() == player.male_form_string:
		if player.current_player_form.chain_gun:
			player.current_player_form.chain_gun.queue_free()              
	player.swap_form()
	player.checkpoint_mirror = self
	get_tree().current_scene.sub_camera.global_position = global_position
		# if is_player_coming_left:
		# 	RenderingServer.global_shader_parameter_set("is_spiral_switching_colors", false)
		# 	spiral_progress = 0.0
		# else:
		# 	RenderingServer.global_shader_parameter_set("is_spiral_switching_colors", true)
		# 	RenderingServer.global_shader_parameter_set("spiral_progress", 0.0)
			#spiral_progress = 0.0
			#RenderingServer.global_shader_parameter_set("spiral_progress", 1.0)
