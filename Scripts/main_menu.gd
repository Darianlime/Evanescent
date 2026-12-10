extends Control

@onready var play_button = $CenterContainer/VBoxContainer/StartButton
@onready var quit_button = $CenterContainer/VBoxContainer/QuitButton

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	play_button.pressed.connect(play)
	quit_button.pressed.connect(quit)
	pass # Replace with function body.


func play():
	get_tree().change_scene_to_file('res://Scenes/Evanescent.tscn')

func quit():
	get_tree().quit()
