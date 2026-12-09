extends TextureRect

@export_multiline var text: String

@onready var panel_container : PanelContainer = $PanelContainer
@onready var label : RichTextLabel = $PanelContainer/MarginContainer/RichTextLabel

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	label.text = text
	panel_container.visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel_container.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_mouse_entered() -> void:
	panel_container.visible = true

func _on_mouse_exited() -> void:
	panel_container.visible = false
