extends Camera2D

var target: Node2D
var locked_pos: Variant = null
var lock_owner: Object = null

func _ready() -> void:
	top_level = true
	position_smoothing_enabled = true
	drag_horizontal_enabled = false
	drag_vertical_enabled = false

func focus_on(object: Node2D) -> void:
	lock_owner = null
	locked_pos = null
	target = object

func lock_to_position(pos: Vector2, locker: Object = null) -> void:
	lock_owner = locker
	locked_pos = pos

func snap_to(object: Node2D) -> void:
	focus_on(object)
	global_position = object.global_position
	reset_smoothing()
	force_update_scroll()
	
func copy_view_from(src: Camera2D, follow: Node2D) -> void:
	locked_pos = null
	lock_owner = null
	target = follow
	zoom = src.zoom
	global_position = src.get_screen_center_position() - offset 
	reset_smoothing()
	force_update_scroll()

func _process(_delta: float) -> void:
	if locked_pos != null:
		global_position = locked_pos
	elif is_instance_valid(target):
		global_position = target.global_position
