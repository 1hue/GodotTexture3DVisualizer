# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

@tool
extends FoldableContainer

@export var content: Control


func _ready() -> void:
	minimum_size_changed.connect(update_maximum_size)
	if content:
		content.minimum_size_changed.connect(update_maximum_size)

	update_maximum_size()


func _get_maximum_size() -> Vector2:
	var height := get_combined_minimum_size().y
	if content and not folded:
		height += content.get_combined_minimum_size().y
	return Vector2(-1, height)
