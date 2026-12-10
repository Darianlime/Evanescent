extends CanvasLayer

@export var vine_scene : PackedScene
@export var number_of_vines : int = 64
@export var sprite_scale : int = 3

var vine_tween: Tween
var vines : Array[Line2D] = []

signal ending_finished()

func _on_player_s_death() -> void:
	clear_vines()
	grow_vines(0.25, 0.5, 1.0)

func _on_player_e_death() -> void:
	clear_vines()

func _on_node_2d_2_ending(from_position: Vector2) -> void:
	grow_vines_ending(from_position)
	
func grow_vines_ending(from_position: Vector2) -> void:
	print("is_ending")
	var screen_size := get_viewport().get_visible_rect().size

	var vine_tween_end = create_tween()
	vine_tween_end.set_parallel(true)

	for i in range(number_of_vines):
		var vine: Line2D = vine_scene.instantiate()
		
		var layer_scale: float = float(sprite_scale)
		var duration: float = 1.5
		var delay: float = 0.0

		vine.z_index = -1
		vine.modulate = Color(0.20, 0.3, 0.25) 
		layer_scale = sprite_scale * 0.35
		duration = 2.0
		delay = 0.0
			
		vine.position = Vector2.ZERO
		vine.scale = Vector2(layer_scale, layer_scale)
		vines.append(vine)
		add_child(vine)

		var screen_pos: Vector2 = get_viewport().get_canvas_transform() * from_position
		var local_start: Vector2 = vine.to_local(screen_pos)
		var layer_local_size: Vector2 = screen_size / layer_scale
		var layer_radius: float = (layer_local_size.length() * 0.5) + 16.0

		var min_angle: float = deg_to_rad(30.0)
		var max_angle: float = deg_to_rad(150.0)
		var step: float = (max_angle - min_angle) / max(1, number_of_vines - 1)

		var angle: float = min_angle + (step * i) + randf_range(-0.08, 0.08)
		var start_pos: Vector2 = local_start
		var end_pos: Vector2 = local_start + Vector2.from_angle(angle + PI + randf_range(-0.15, 0.15)) * (layer_radius * 1.5)

		var amplitude: float = randf_range(4.0, 12.0)
		var frequency: float = randf_range(0.03, 0.08)
		var phase: float = randf_range(0.0, TAU)

		vine_tween_end.tween_method(
			func(progress: float): update_wave_vine(vine, start_pos, end_pos, progress, amplitude, frequency, phase),
			0.0,
			1.0,
			duration
		).set_delay(delay)

	await vine_tween_end.finished
	grow_vines(2.0, 3.0, 5.0)
	await vine_tween.finished
	print("vines finished")
	ending_finished.emit()


func grow_vines(vine_d_1, vine_d_2, vine_d_3) -> void:
	var screen_size := get_viewport().get_visible_rect().size

	vine_tween = create_tween()
	vine_tween.set_parallel(true)

	for i in range(number_of_vines):
		var vine: Line2D = vine_scene.instantiate()
		
		var depth_layer: int = i % 3
		var layer_scale: float = float(sprite_scale)
		var duration: float = 1.5
		var delay: float = 0.0

		match depth_layer:
			0:
				vine.z_index = -1
				vine.modulate = Color(0.35, 0.45, 0.40) 
				layer_scale = sprite_scale * 0.85
				duration = vine_d_1
				delay = 0.0
			1: 
				vine.z_index = 0
				vine.modulate = Color(0.55, 0.65, 0.55)
				layer_scale = float(sprite_scale)
				duration = vine_d_2
				delay = 0.08
			2: 
				vine.z_index = 1
				vine.modulate = Color(1.0, 1.0, 1.0)    
				layer_scale = sprite_scale * 1.15
				duration = vine_d_3
				delay = 0.16

		vine.scale = Vector2(layer_scale, layer_scale)
		vines.append(vine)
		add_child(vine)

		var layer_local_size: Vector2 = screen_size / layer_scale
		var layer_center: Vector2 = layer_local_size * 0.5
		var layer_radius: float = (layer_local_size.length() * 0.5) + 16.0

		var angle: float = ((TAU / float(number_of_vines)) * i) + randf_range(-0.08, 0.08)
		var start_pos: Vector2 = layer_center + Vector2.from_angle(angle) * layer_radius
		var end_pos: Vector2 = layer_center + Vector2.from_angle(angle + PI + randf_range(-0.15, 0.15)) * layer_radius

		var amplitude: float = randf_range(4.0, 12.0)
		var frequency: float = randf_range(0.03, 0.08)
		var phase: float = randf_range(0.0, TAU)

		vine_tween.tween_method(
			func(progress: float): update_wave_vine(vine, start_pos, end_pos, progress, amplitude, frequency, phase),
			0.0,
			1.0,
			duration
		).set_delay(delay)

func update_wave_vine(vine: Line2D, start_pos: Vector2, end_pos: Vector2, progress: float, amplitude: float, frequency: float, phase: float) -> void:
	vine.clear_points()
	
	var total_vec: Vector2 = end_pos - start_pos
	var current_length: float = total_vec.length() * progress
	var dir: Vector2 = total_vec.normalized()
	var perp: Vector2 = dir.orthogonal()

	var step_size: float = 4.0
	var steps: int = int(current_length / step_size)

	for s in range(steps + 1):
		var dist: float = s * step_size
		var wave_offset: float = sin((dist * frequency) + phase) * amplitude
		vine.add_point(start_pos + (dir * dist) + (perp * wave_offset))

func clear_vines():
	if vine_tween and vine_tween.is_valid():
		vine_tween.kill()
	vine_tween = null
	for vine in vines:
		if is_instance_valid(vine):
			vine.queue_free()
	vines.clear()
