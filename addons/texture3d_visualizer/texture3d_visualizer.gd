# SPDX-FileCopyrightText: 2025, 2026 1hue
# SPDX-License-Identifier: MIT

@tool
extends MeshInstance3D
class_name Texture3DVisualizer
## Basic helper for [code]visualizer.gdshader[/code]
##
## Use as a starting point for lots of nodes with different variations of noise.

const DefaultMaterial: ShaderMaterial = preload("res://addons/texture3d_visualizer/resources/default_material.tres")

const DEFAULTS: Dictionary[StringName, Variant] = {
	&"mesh": preload("res://addons/texture3d_visualizer/resources/box_mesh.tres"),
	&"material_overlay": preload("res://addons/texture3d_visualizer/resources/wireframe_material.tres"),
	&"cast_shadow": GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
	# Scale to 5m³
	&"transform": Transform3D(Vector3(5, 0, 0), Vector3(0, 5, 0), Vector3(0, 0, 5), Vector3.ZERO),
}


func _init() -> void:
	for property in DEFAULTS:
		set(property, DEFAULTS[property])


func _ready() -> void:
	if material_override:
		return

	# `instance uniform` in the shader wouldn't support texture samplers,
	# so just duplicate the material to allow each node to be unique
	material_override = DefaultMaterial.duplicate()


func _property_can_revert(property: StringName) -> bool:
	return property in DEFAULTS


func _property_get_revert(property: StringName) -> Variant:
	return DEFAULTS.get(property)
