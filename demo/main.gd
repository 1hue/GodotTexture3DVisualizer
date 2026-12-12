# Copyright (c) 2025 1hue - MIT License
extends Node3D

const PerlinNoise: NoiseTexture3D = preload("res://demo/resources/perlin_noise_texture_3d.tres")
const SimplexNoise: NoiseTexture3D = preload("res://demo/resources/simplex_noise_texture_3d.tres")
const CellularNoise: NoiseTexture3D = preload("res://demo/resources/cellular_noise_texture_3d.tres")
const PRESETS: Array[NoiseTexture3D] = [PerlinNoise, SimplexNoise, CellularNoise]
const DRIFT_SPEED := 0.1
const TURN_SPEED := 0.5
const PlayIcon: Texture2D = preload("res://demo/icons/play.svg")
const PauseIcon: Texture2D = preload("res://demo/icons/pause.svg")
const HelpButtonScene: PackedScene = preload("res://demo/help_button.tscn")

@onready var cube: MeshInstance3D = %Cube
@onready var cuboid: MeshInstance3D = %Cuboid
@onready var camera_pivot: CameraOrbit = %CameraPivot
@onready var panels: Array[FoldableContainer] = [%Scene, %NoiseTexture3D, %FastNoiseLite]
@onready var lod_bias_slider: HSlider = %LodBiasSlider
@onready var alpha_thickness_slider: HSlider = %AlphaThicknessSlider
@onready var axis_order_option: OptionButton = %AxisOrderOption
@onready var noise_presets: Container = %NoisePresets
@onready var texture_properties: Container = %TextureProperties
@onready var noise_properties: Container = %NoiseProperties
@onready var resolution_option: OptionButton = %ResolutionOption
@onready var colour_ramp_option: OptionButton = %ColourRampOption
@onready var play_pause: Button = %PlayPause
@onready var animate: CheckBox = %Animate
@onready var offset_values: Container = %OffsetValues
@onready var generating_label: Label = %Generating
@onready var generation_inputs: Array[Control] = [%NoiseTexture3D, %FastNoiseLite, noise_presets]
@onready var edit_debounce: Timer = %EditDebounce

var drift_direction := Vector3.RIGHT
var pending_edits := {}

var colour_ramps: Array[Gradient] = [
	PerlinNoise.color_ramp, SimplexNoise.color_ramp, CellularNoise.color_ramp
]

var shape: MeshInstance3D:
	get: return cube if cube.visible else cuboid

var material: ShaderMaterial:
	get:
		var mesh: BoxMesh = shape.mesh
		# In this case our material is directly on the Mesh
		var _material: ShaderMaterial = mesh.material
		#var _material: ShaderMaterial = mesh.surface_get_material(0)
		#var _material: ShaderMaterial = shape.get_surface_override_material(0)
		return _material

var texture: NoiseTexture3D:
	get: return material.get_shader_parameter(&"tex")


func _ready() -> void:
	for panel in panels:
		panel.folding_changed.connect(fit_panels.unbind(1))
		panel.get_node(^"Scroll/MarginContainer").minimum_size_changed.connect(fit_panels)

	for index in colour_ramps.size():
		var preview := GradientTexture2D.new()
		preview.gradient = colour_ramps[index]
		preview.height = 16
		colour_ramp_option.set_item_icon(index, preview)

	animate.toggled.connect(update_offset_editable.unbind(1))
	for spin_box: SpinBox in offset_values.get_children():
		spin_box.value_changed.connect(_on_offset_value_changed.unbind(1))

	_on_play_pause_toggled(play_pause.button_pressed)
	apply_preset(noise_presets.get_children().find_custom(func(button: Button) -> bool: return button.button_pressed))


func _process(delta: float) -> void:
	if not animate.button_pressed:
		return

	var turn := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0))
	# Random walk spreads with the square root of time
	drift_direction = (drift_direction + turn * TURN_SPEED * sqrt(delta)).normalized()

	var offset: Vector3 = (get_uniform(&"offset") + drift_direction * DRIFT_SPEED * delta).posmod(1.0)
	material.set_shader_parameter(&"offset", offset)
	show_offset(offset)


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
	lod_bias_slider.set_value_no_signal(get_uniform(&"lod_bias"))
	alpha_thickness_slider.set_value_no_signal(get_uniform(&"alpha_thickness"))
	axis_order_option.select(get_uniform(&"translation"))
	show_offset(get_uniform(&"offset"))
	update_offset_editable()
	resolution_option.select(resolution_option.get_item_index(texture.width))
	colour_ramp_option.select(colour_ramps.find(texture.color_ramp))

	for child in texture_properties.get_children() + noise_properties.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()

	add_property_controls(texture, texture_properties)
	add_property_controls(texture.noise, noise_properties)
	set_generating(generating_label.visible)


func add_property_controls(resource: Resource, parent: Container) -> void:
	for property in ClassDB.class_get_property_list(resource.get_class(), true):
		if property.usage & PROPERTY_USAGE_GROUP:
			var heading := Label.new()
			heading.text = property.name
			heading.theme_type_variation = &"HeaderSmall"
			parent.add_child(heading)
			continue
		if not property.usage & PROPERTY_USAGE_EDITOR:
			continue

		var control: Control = create_property_control(resource, property)
		if not control:
			continue

		var header := HBoxContainer.new()
		header.custom_minimum_size.x = 200
		if control is CheckBox:
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			header.add_child(control)
		else:
			var label := Label.new()
			label.text = property.name.capitalize()
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			control.accessibility_name = label.text
			header.add_child(label)

		var description: String = ClassDocs.describe(resource.get_class(), property.name)
		if description:
			var help: HelpButton = HelpButtonScene.instantiate()
			help.tooltip_text = description
			header.add_child(help)
		else:
			push_warning("No docs for %s.%s" % [resource.get_class(), property.name])

		if control is CheckBox:
			parent.add_child(header)
			continue

		var row := VBoxContainer.new()
		row.add_child(header)
		row.add_child(control)
		parent.add_child(row)


func create_property_control(resource: Resource, property: Dictionary) -> Control:
	if property.name in ["width", "height", "depth"]:
		return null

	var value: Variant = resource.get(property.name)
	var on_changed: Callable = set_property.bind(resource, property.name)

	match property.type:
		TYPE_BOOL:
			var check_box := CheckBox.new()
			check_box.text = property.name.capitalize()
			check_box.accessibility_name = check_box.text + " toggle"
			check_box.button_pressed = value
			check_box.toggled.connect(on_changed)
			return check_box

		TYPE_INT when property.hint == PROPERTY_HINT_ENUM:
			var option := OptionButton.new()
			for item in property.hint_string.split(","):
				option.add_item(item)
			option.select(value)
			option.item_selected.connect(on_changed)
			return option

		TYPE_INT, TYPE_FLOAT:
			var spin_box := SpinBox.new()
			spin_box.step = 1.0 if property.type == TYPE_INT else 0.01
			spin_box.allow_greater = true
			spin_box.allow_lesser = true
			if property.hint == PROPERTY_HINT_RANGE:
				var hint: PackedStringArray = property.hint_string.split(",")
				spin_box.min_value = float(hint[0])
				spin_box.max_value = float(hint[1])
				spin_box.step = float(hint[2])
				spin_box.allow_greater = "or_greater" in hint
				spin_box.allow_lesser = "or_less" in hint
			if property.type == TYPE_FLOAT:
				spin_box.custom_arrow_step = spin_box.step * 10.0
			spin_box.value = value
			spin_box.value_changed.connect(on_changed)
			return spin_box

	return null


func set_property(value: Variant, resource: Resource, property: String) -> void:
	pending_edits[[resource, property]] = value
	edit_debounce.start()


func apply_pending_edits() -> void:
	edit_debounce.stop()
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


# Edits during generation would queue a second run and fire changed early
func set_generating(generating: bool) -> void:
	generating_label.visible = generating
	for container in generation_inputs:
		for button: BaseButton in container.find_children("*", "BaseButton", true, false):
			button.disabled = generating
		for spin_box: SpinBox in container.find_children("*", "SpinBox", true, false):
			spin_box.editable = not generating


func apply_preset(index: int) -> void:
	pending_edits.clear()
	edit_debounce.stop()
	set_generating(true)
	# First generation of a new texture blocks the main thread, so draw the label beforehand
	await RenderingServer.frame_post_draw

	for target: MeshInstance3D in [cube, cuboid]:
		var preset: NoiseTexture3D = ResourceLoader.load(
			PRESETS[index].resource_path, "", ResourceLoader.CACHE_MODE_IGNORE
		)
		var mesh: BoxMesh = target.mesh
		var target_material: ShaderMaterial = mesh.material
		preset.color_ramp = colour_ramps[index]
		preset.height = maxi(1, roundi(preset.width * mesh.size.y / mesh.size.x))
		preset.depth = maxi(1, roundi(preset.width * mesh.size.z / mesh.size.x))
		preset.changed.connect(set_generating.bind(false))
		target_material.set_shader_parameter(&"tex", preset)

	sync_controls()


func fit_panels() -> void:
	for panel in panels:
		if panel.folded:
			panel.size_flags_vertical = Control.SIZE_FILL
			continue

		var content: Control = panel.get_node(^"Scroll/MarginContainer")
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.custom_maximum_size.y = panel.get_combined_minimum_size().y + content.get_combined_minimum_size().y


func _on_button_pressed(idx: int) -> void:
	apply_preset(idx)


func _on_play_pause_toggled(toggled_on: bool) -> void:
	camera_pivot.is_paused = toggled_on
	play_pause.icon = PlayIcon if toggled_on else PauseIcon


func _on_shape_item_selected(index: int) -> void:
	cube.visible = index == 0
	cuboid.visible = index == 1
	sync_controls()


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
	texture.height = maxi(1, roundi(texture.height * factor))
	texture.depth = maxi(1, roundi(texture.depth * factor))
	noise.frequency /= factor

	sync_controls()


func _on_colour_ramp_item_selected(index: int) -> void:
	apply_pending_edits()
	set_generating(true)
	texture.color_ramp = colour_ramps[index]


func _on_offset_value_changed() -> void:
	var offset := Vector3.ZERO
	for axis in 3:
		var spin_box: SpinBox = offset_values.get_child(axis)
		offset[axis] = spin_box.value
	material.set_shader_parameter(&"offset", offset)


func _on_wireframe_toggled(toggled_on: bool) -> void:
	cube.material_overlay.set_shader_parameter(&"wireframe", toggled_on)
