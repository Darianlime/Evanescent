class_name PlayerInput extends Node

enum InputDevice {
    KEYBOARD,
    CONTROLLER
}

var direction := 0.0
var direction_v := 0.0
var jump_pressed := false
var dash_pressed := false
var charge_jump_pressed := false
var charge_jump_released := false
var jump_released := false
var shoot_pressed := false
var shoot_released := false
var reel_pressed := false
var reel_released := false

var current_input_device = InputDevice.KEYBOARD

# func _input(event: InputEvent) -> void:
# 	if event is InputEventKey or event is InputEventMouse:
# 		current_input_device = InputDevice.KEYBOARD
# 	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
# 		current_input_device = InputDevice.CONTROLLER

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(_delta: float) -> void:	
	direction = signf(Input.get_axis("left", "right"))
	direction_v = Input.get_axis("down", "up")
	jump_pressed = Input.is_action_just_pressed("jump")
	jump_released = Input.is_action_just_released("jump")
	charge_jump_pressed = Input.is_action_just_pressed("charge_jump")
	charge_jump_released = Input.is_action_just_released("charge_jump")
	shoot_pressed = Input.is_action_just_pressed("shoot")
	shoot_released = Input.is_action_just_released("shoot")
	dash_pressed = Input.is_action_just_pressed("dash")
	reel_pressed = Input.is_action_just_pressed("reel")
	reel_released = Input.is_action_just_released("reel")
	if Input.is_action_just_released("change_input"):
		if current_input_device == InputDevice.KEYBOARD:
			current_input_device = InputDevice.CONTROLLER
		else:
			current_input_device = InputDevice.KEYBOARD

func is_input_controller():
	return current_input_device == InputDevice.CONTROLLER
