# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

@tool
class_name NumberField
extends Range

@export var label: String:
	set(value):
		label = value
		if is_node_ready():
			update_accessibility_names()

@onready var layout: Container = $Layout
@onready var spin_box: SpinBox = %SpinBox
@onready var slider: HSlider = %HSlider


func _ready() -> void:
	share(spin_box)
	share(slider)
	layout.minimum_size_changed.connect(update_minimum_size)
	update_minimum_size()
	update_accessibility_names()


func _get_minimum_size() -> Vector2:
	return layout.get_combined_minimum_size() if is_node_ready() else Vector2.ZERO


func update_accessibility_names() -> void:
	spin_box.accessibility_name = label
	slider.accessibility_name = label + " slider"
