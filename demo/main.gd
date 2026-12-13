# SPDX-FileCopyrightText: 2025, 2026 1hue
# SPDX-License-Identifier: MIT

extends Node3D

const PRESETS: Array[String] = [
	"res://addons/texture3d_visualizer/resources/perlin_noise_3d.tres",
	"res://addons/texture3d_visualizer/resources/simplex_noise_3d.tres",
	"res://addons/texture3d_visualizer/resources/cellular_noise_3d.tres",
]

const DRIFT_SPEED := 0.1

@export var mesh_sizes: PackedVector3Array

@onready var mesh: MeshInstance3D = %Texture3DVisualizer
@onready var camera_pivot: CameraOrbit = %CameraPivot
@onready var ui: UI = %UI
@onready var edit_queue: EditQueue = %EditQueue

var drift_time := 0.0

var material: ShaderMaterial:
	get:
		# In this case our material is the Material Override
		var _material: ShaderMaterial = mesh.material_override
		#var _material: ShaderMaterial = mesh.mesh.surface_get_material(0)
		#var _material: ShaderMaterial = mesh.get_surface_override_material(0)
		return _material

var texture: NoiseTexture3D:
	get: return material.get_shader_parameter(&"tex")


func _ready() -> void:
	ui.set_uniforms(get_uniform(&"lod_bias"), get_uniform(&"alpha_thickness"), get_uniform(&"translation"))
	ui.set_texture_offset(get_uniform(&"offset"))

	apply_preset(ui.selected_preset)


func _process(delta: float) -> void:
	if not ui.animating:
		return

	drift_time += delta
	var direction := Vector3(sin(drift_time * 0.31), sin(drift_time * 0.47), cos(drift_time * 0.23)).normalized()

	var offset: Vector3 = (get_uniform(&"offset") + direction * DRIFT_SPEED * delta).posmod(1.0)
	material.set_shader_parameter(&"offset", offset)
	ui.set_texture_offset(offset)


func get_uniform(uniform: StringName) -> Variant:
	var value: Variant = material.get_shader_parameter(uniform)
	if value == null:
		value = RenderingServer.shader_get_parameter_default(material.shader.get_rid(), uniform)
	return value


func set_uniform(uniform: StringName, value: Variant) -> void:
	material.set_shader_parameter(uniform, value)


func apply_preset(index: int) -> void:
	edit_queue.clear()
	ui.set_generating(true)
	# Regeneration of noise texture blocks main thread - allow progress bar to render beforehand
	await RenderingServer.frame_post_draw

	var preset: NoiseTexture3D = ResourceLoader.load(PRESETS[index], "", ResourceLoader.CACHE_MODE_IGNORE)
	preset.changed.connect(ui.set_generating.bind(false))
	preset.color_ramp = ui.gradient
	material.set_shader_parameter(&"tex", preset)
	fit_texture_to_mesh()
	edit_queue.apply()

	ui.edit(texture)


func fit_texture_to_mesh() -> void:
	var width: int = edit_queue.read(texture, "width")
	var height := maxi(1, roundi(width * mesh.scale.y / mesh.scale.x))
	var depth := maxi(1, roundi(width * mesh.scale.z / mesh.scale.x))
	var queued_height: int = edit_queue.read(texture, "height")
	var queued_depth: int = edit_queue.read(texture, "depth")
	var is_height_unchanged := height == queued_height
	var is_depth_unchanged := depth == queued_depth
	if is_height_unchanged and is_depth_unchanged:
		return

	edit_queue.queue(texture, "height", height)
	edit_queue.queue(texture, "depth", depth)


func set_resolution(width: int) -> void:
	var noise: FastNoiseLite = texture.noise
	var queued_width: int = edit_queue.read(texture, "width")
	var queued_frequency: float = edit_queue.read(noise, "frequency")
	var factor := float(width) / queued_width
	edit_queue.queue(texture, "width", width)
	edit_queue.queue(noise, "frequency", queued_frequency / factor)
	fit_texture_to_mesh()


func set_shape(index: int) -> void:
	mesh.scale = mesh_sizes[index]
	fit_texture_to_mesh()


func set_wireframe(enabled: bool) -> void:
	mesh.material_overlay.set_shader_parameter(&"enabled", enabled)


func set_rotation_paused(paused: bool) -> void:
	camera_pivot.is_paused = paused


func _on_edit_queue_applied(changed: bool) -> void:
	if not changed:
		return

	ui.set_generating(true)
	ui.edit(texture)
