class_name Key extends Area2D

@onready var player: PlayerController = %Player
var collected := false

func _ready() -> void:
	player.all_keys_in_scene += 1

func _on_body_entered(body: Node2D) -> void:
	if collected or body != player:
		return
	collected = true
	player.key_count += 1
	player.keys_collected.append(self)
	hide()
	set_deferred("monitoring", false)

func reset_key() -> void:
	player.key_count -= 1
	collected = false
	show()
	monitoring = true