# Copyright (c) 2025 1hue - MIT License
class_name HelpButton
extends Button

@export var tooltip_scene: PackedScene


func _make_custom_tooltip(for_text: String) -> Object:
	var label: RichTextLabel = tooltip_scene.instantiate()
	label.text = for_text
	return label
