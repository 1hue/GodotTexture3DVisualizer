# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name NoiseTexture3DSettings
extends SettingsPanel

signal resolution_selected(width: int)

@onready var resolution_option: OptionButton = %ResolutionOption
@onready var color_ramp: ColorRampEditor = %ColorRamp

var gradient: Gradient:
	get: return color_ramp.gradient


func edit(resource: Resource) -> void:
	super(resource)

	var texture: NoiseTexture3D = resource
	resolution_option.select(resolution_option.get_item_index(texture.width))
	color_ramp.load_stops(gradient)


func _on_resolution_item_selected(index: int) -> void:
	resolution_selected.emit(resolution_option.get_item_id(index))
