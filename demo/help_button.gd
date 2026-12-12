# Copyright (c) 2025 1hue - MIT License
## "?" button showing [member Control.tooltip_text] as BBCode on hover
class_name HelpButton
extends Button


func _make_custom_tooltip(for_text: String) -> Object:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.custom_minimum_size.x = 360
	label.text = for_text
	return label
