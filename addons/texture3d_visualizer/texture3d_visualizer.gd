# SPDX-FileCopyrightText: 2025, 2026 1hue
# SPDX-License-Identifier: MIT

## Box rendering a [Texture3D] with [code]visualizer.gdshader[/code], starting with default noise
## and a wireframe overlay
@tool
extends MeshInstance3D
class_name Texture3DVisualizer

const DefaultMaterial: ShaderMaterial = preload("res://addons/texture3d_visualizer/default_material.tres")
const WireframeMaterial: ShaderMaterial = preload("res://addons/texture3d_visualizer/wireframe_material.tres")


# New nodes only - saved scenes keep material_override, so a cleared overlay stays cleared
func _ready() -> void:
	if material_override:
		return

	if not mesh:
		mesh = BoxMesh.new()
		scale = Vector3(5, 5, 5)

	material_override = DefaultMaterial.duplicate()
	material_overlay = WireframeMaterial
