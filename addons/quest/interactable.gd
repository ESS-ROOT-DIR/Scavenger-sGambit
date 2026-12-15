extends Node3D
## Something the player can use: a chest, a sign, a door.
## The game connects `interacted` to whatever it should do.
## one_shot only removes it from the interactables group; calling
## interact() directly still emits every time.

signal interacted(by: Node3D)

@export var prompt := "Use"
@export var range := 2.5
@export var one_shot := false

func _ready() -> void:
	add_to_group("interactables")

func interact(by: Node3D) -> void:
	interacted.emit(by)
	if one_shot:
		remove_from_group("interactables")
