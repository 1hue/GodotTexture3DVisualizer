# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name SettingsPanel
extends VBoxContainer

signal edited(resource: Resource, property: String, value: Variant, extra_delay: float)


func edit(resource: Resource) -> void:
	for node in find_children("*"):
		if node is PropertyRow:
			node.resource = resource


func _on_row_edited(resource: Resource, property: String, value: Variant, extra_delay := 0.0) -> void:
	edited.emit(resource, property, value, extra_delay)
