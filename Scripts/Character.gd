class_name Character extends Node2D

enum State {
    IDLE,
    RUNNING,
    JUMP,
    FLOATING,
    GRAPPLE,
    GRAPPLE_HIT,
    RETRACT,
    REELING,
    DASH,
    DASH_UP,
    DEATH
}

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_tree: AnimationTree = $AnimationTree

func enter(_player: PlayerController) -> void: pass   
func exit(_player: PlayerController) -> void: pass
func init(_player: PlayerController) -> void: pass
func process_update(_player: PlayerController, _delta: float) -> void: pass
func physics_update(_player: PlayerController, _input: PlayerInput, _delta: float) -> void: pass
func physics_update_after_move_and_slide(_player: PlayerController, _input: PlayerInput, _delta: float) -> void: pass
func get_form_name() -> String: return ""
