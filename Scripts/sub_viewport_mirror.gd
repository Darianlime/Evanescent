extends SubViewportContainer

@onready var sub_camera: Camera2D = $SubViewport/Camera2D
@onready var sub_viewport: SubViewport = $SubViewport

func _ready() -> void:
	sub_viewport.world_2d = get_tree().root.get_viewport().world_2d
	sub_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("camera_pixels", sub_viewport.get_texture())
	print(size, "  ", sub_viewport.size, "  ", sub_viewport.get_texture().get_size())
