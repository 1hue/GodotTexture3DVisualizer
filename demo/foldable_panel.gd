# Copyright (c) 2025 1hue - MIT License
@tool
extends FoldableContainer

@onready var content: Control = $Scroll/MarginContainer


func _ready() -> void:
	minimum_size_changed.connect(update_maximum_size)
	content.minimum_size_changed.connect(update_maximum_size)
	update_maximum_size()


func _get_maximum_size() -> Vector2:
	var height := get_combined_minimum_size().y
	if is_node_ready() and not folded:
		height += content.get_combined_minimum_size().y
	return Vector2(-1, height)
