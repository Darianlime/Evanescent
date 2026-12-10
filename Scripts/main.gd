extends Node2D

@onready var main_camera: Camera2D = $Player/Camera2D
@onready var sub_viewport: SubViewport = $CanvasLayer/SubViewportContainer/SubViewport
@onready var sub_camera: Camera2D = $CanvasLayer/SubViewportContainer/SubViewport/Camera2D
@onready var sub_container: SubViewportContainer = $CanvasLayer/SubViewportContainer
@onready var target_marker: Marker2D = $CameraTargetMarker

func _ready() -> void:
	sub_viewport.world_2d = get_viewport().world_2d
	sub_camera.anchor_mode = main_camera.anchor_mode
	sub_camera.zoom = main_camera.zoom
	sub_camera.global_position = target_marker.global_position

	var vp_tex: ViewportTexture = sub_viewport.get_texture()
	sub_container.material.set_shader_parameter("camera_pixels", vp_tex)

func _on_player_s_death() -> void:
	var tween := create_tween()
	tween.tween_property(sub_container.material, "shader_parameter/integrity", 1.0, 2.0).from(0.0)

func _on_player_e_death() -> void:
	print("set to zerp")
	sub_container.material.set_shader_parameter("integrity", 0.0)
