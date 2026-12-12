# SPDX-FileCopyrightText: 2025, 2026 1hue
# SPDX-License-Identifier: MIT

extends Node3D

const PRESETS: Array[String] = [
	"res://addons/texture3d_visualizer/resources/perlin_noise_3d.tres",
	"res://addons/texture3d_visualizer/resources/simplex_noise_3d.tres",
	"res://addons/texture3d_visualizer/resources/cellular_noise_3d.tres",
]

const COLOUR_RAMPS: Array[Gradient] = [
	preload("res://demo/resources/gradient_02.tres"),
	preload("res://demo/resources/gradient_03.tres"),
	preload("res://demo/resources/gradient_01.tres"),
]

const DRIFT_SPEED := 0.1
const TURN_JITTER := 0.2
const TURN_DAMPING := 0.5
const MAX_TURN_RATE := 0.5
const PlayIcon: Texture2D = preload("res://demo/icons/play.svg")
const PauseIcon: Texture2D = preload("res://demo/icons/pause.svg")
const BOX_SCALES: Array[Vector3] = [Vector3(5, 5, 5), Vector3(5, 0.5, 5)]

@onready var box: MeshInstance3D = %Box
@onready var camera_pivot: CameraOrbit = %CameraPivot
@onready var lod_bias_field: NumberField = %SceneSettings/%LodBiasField
@onready var alpha_thickness_field: NumberField = %SceneSettings/%AlphaThicknessField
@onready var axis_order_option: OptionButton = %SceneSettings/%AxisOrderOption
@onready var noise_presets: Container = %NoisePresets
@onready var texture_properties: Container = %NoiseTexture3DSettings/%TextureProperties
@onready var noise_properties: Container = %NoiseProperties
@onready var resolution_option: OptionButton = %NoiseTexture3DSettings/%ResolutionOption
@onready var colour_ramp_option: OptionButton = %NoiseTexture3DSettings/%ColourRampOption
@onready var play_pause: Button = %PlayPause
@onready var animate: CheckBox = %Animate
@onready var offset_values: Container = %SceneSettings/%OffsetValues
@onready var generating_bar: ProgressBar = %Generating
@onready var generation_inputs: Array[Control] = [%SceneSettings/%Shape, %NoiseTexture3D, %FastNoiseLite, noise_presets]
@onready var debounce: Timer = %Debounce
@onready var fps_counter: FpsCounter = %FpsCounter

var drift_direction := Vector3.RIGHT
var turn_rate := Vector3.ZERO
var pending_edits: Dictionary[Array, Variant] = {}

var material: ShaderMaterial:
	get:
		# In this case our material is the Material Override
		var _material: ShaderMaterial = box.material_override
		#var _material: ShaderMaterial = box.mesh.surface_get_material(0)
		#var _material: ShaderMaterial = box.get_surface_override_material(0)
		return _material

var texture: NoiseTexture3D:
	get: return material.get_shader_parameter(&"tex")


func _ready() -> void:
	for row in texture_properties.get_children() + noise_properties.get_children():
		if row is PropertyRow:
			row.edited.connect(set_property)

	animate.toggled.connect(update_offset_editable.unbind(1))
	for spin_box: SpinBox in offset_values.get_children():
		spin_box.value_changed.connect(_on_offset_value_changed.unbind(1))

	lod_bias_field.set_value_no_signal(get_uniform(&"lod_bias"))
	alpha_thickness_field.set_value_no_signal(get_uniform(&"alpha_thickness"))
	axis_order_option.select(get_uniform(&"translation"))
	show_offset(get_uniform(&"offset"))
	update_offset_editable()

	_on_play_pause_toggled(play_pause.button_pressed)
	apply_preset(noise_presets.get_children().find_custom(func(button: Button) -> bool: return button.button_pressed))


func _process(delta: float) -> void:
	if not animate.button_pressed:
		return

	_steer(delta)

	var offset: Vector3 = (get_uniform(&"offset") + drift_direction * DRIFT_SPEED * delta).posmod(1.0)
	material.set_shader_parameter(&"offset", offset)
	show_offset(offset)


func _steer(delta: float) -> void:
	# Random walk based on square root of time
	var jitter := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)) * TURN_JITTER * sqrt(delta)
	turn_rate = (turn_rate * (1.0 - TURN_DAMPING * delta) + jitter).limit_length(MAX_TURN_RATE)
	drift_direction = (drift_direction + turn_rate.cross(drift_direction) * delta).normalized()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_hide"):
		get_tree().set_group(&"hideable", "visible", not play_pause.visible)


func update_offset_editable() -> void:
	for spin_box: SpinBox in offset_values.get_children():
		spin_box.editable = not animate.button_pressed


func show_offset(offset: Vector3) -> void:
	for axis in 3:
		var spin_box: SpinBox = offset_values.get_child(axis)
		spin_box.set_value_no_signal(offset[axis])


# Materials return null for parameters left at the shader default
func get_uniform(uniform: StringName) -> Variant:
	var value: Variant = material.get_shader_parameter(uniform)
	if value == null:
		value = RenderingServer.shader_get_parameter_default(material.shader.get_rid(), uniform)
	return value


func sync_controls() -> void:
	resolution_option.select(resolution_option.get_item_index(texture.width))
	colour_ramp_option.select(COLOUR_RAMPS.find(texture.color_ramp))

	for row: PropertyRow in texture_properties.get_children():
		row.resource = texture
	for row in noise_properties.get_children():
		if row is PropertyRow:
			row.resource = texture.noise
	set_generating(generating_bar.visible)


func set_property(resource: Resource, property: String, value: Variant) -> void:
	pending_edits[[resource, property]] = value
	debounce.start()


func apply_pending_edits() -> void:
	debounce.stop()
	var changed := false

	for edit: Array in pending_edits:
		var resource: Resource = edit[0]
		var property: String = edit[1]
		var before: Variant = resource.get(property)
		resource.set(property, pending_edits[edit])
		# Setters clamp values and skip regeneration when nothing changed
		changed = changed or resource.get(property) != before
	pending_edits.clear()

	if changed:
		set_generating(true)


# During regeneration any edits would queue a second regen and fire `changed` too early
func set_generating(generating: bool) -> void:
	generating_bar.visible = generating
	fps_counter.paused = generating
	for container in generation_inputs:
		for button: BaseButton in container.find_children("*", "BaseButton", true, false):
			button.disabled = generating
		for spin_box: SpinBox in container.find_children("*", "SpinBox", true, false):
			spin_box.editable = not generating
		for slider: Slider in container.find_children("*", "Slider", true, false):
			slider.editable = not generating


func apply_preset(index: int) -> void:
	pending_edits.clear()
	debounce.stop()
	set_generating(true)
	# Regeneration of noise texture blocks main thread - allow progress bar to render beforehand
	await RenderingServer.frame_post_draw

	var preset: NoiseTexture3D = ResourceLoader.load(PRESETS[index], "", ResourceLoader.CACHE_MODE_IGNORE)
	preset.changed.connect(set_generating.bind(false))
	material.set_shader_parameter(&"tex", preset)
	fit_texture_to_box()

	sync_controls()


func fit_texture_to_box() -> void:
	var height := maxi(1, roundi(texture.width * box.scale.y / box.scale.x))
	var depth := maxi(1, roundi(texture.width * box.scale.z / box.scale.x))
	if height == texture.height and depth == texture.depth:
		return

	set_generating(true)
	texture.height = height
	texture.depth = depth


func _on_play_pause_toggled(toggled_on: bool) -> void:
	camera_pivot.is_paused = toggled_on
	play_pause.icon = PlayIcon if toggled_on else PauseIcon


func _on_shape_item_selected(index: int) -> void:
	apply_pending_edits()
	box.scale = BOX_SCALES[index]
	fit_texture_to_box()


func _on_lod_bias_value_changed(value: float) -> void:
	material.set_shader_parameter(&"lod_bias", value)


func _on_alpha_thickness_value_changed(value: float) -> void:
	material.set_shader_parameter(&"alpha_thickness", value)


func _on_axis_order_item_selected(index: int) -> void:
	material.set_shader_parameter(&"translation", index)


func _on_resolution_item_selected(index: int) -> void:
	apply_pending_edits()
	set_generating(true)

	var width: int = resolution_option.get_item_id(index)
	var factor := float(width) / texture.width
	var noise: FastNoiseLite = texture.noise
	texture.width = width
	fit_texture_to_box()
	noise.frequency /= factor

	sync_controls()


func _on_colour_ramp_item_selected(index: int) -> void:
	apply_pending_edits()
	set_generating(true)
	texture.color_ramp = COLOUR_RAMPS[index]


func _on_offset_value_changed() -> void:
	var offset := Vector3.ZERO
	for axis in 3:
		var spin_box: SpinBox = offset_values.get_child(axis)
		offset[axis] = spin_box.value
	material.set_shader_parameter(&"offset", offset)


func _on_wireframe_toggled(toggled_on: bool) -> void:
	box.material_overlay.set_shader_parameter(&"wireframe", toggled_on)
