# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name ColorRampEditor
extends VBoxContainer

signal edited(resource: Resource, property: String, value: Variant)

const StopRow: PackedScene = preload("res://demo/stop_row.tscn")

@export var presets: Array[Gradient]

@onready var preview: TextureRect = %Preview
@onready var stops: Container = %Stops
@onready var preset_option: OptionButton = %PresetOption

var gradient: Gradient:
	get: return preview.texture.gradient
var is_last_stop: bool:
	get: return stops.get_child_count() == 1


func _ready() -> void:
	preset_option.clear()

	for preset in presets:
		var icon := GradientTexture2D.new()
		icon.gradient = preset
		icon.height = 16
		preset_option.add_icon_item(icon, preset.resource_path.get_file().get_basename())

	var preset := presets[preset_option.selected]
	gradient.offsets = preset.offsets
	gradient.colors = preset.colors

	load_stops(preset)


func load_stops(preset: Gradient) -> void:
	for row in stops.get_children():
		stops.remove_child(row)
		row.queue_free()

	for index in preset.get_point_count():
		add_stop(preset.get_offset(index), preset.get_color(index))


func add_stop(offset: float, color: Color) -> void:
	var row: HBoxContainer = StopRow.instantiate()

	var color_button: ColorPickerButton = row.get_node(^"Color")
	color_button.color = color
	color_button.color_changed.connect(edit.unbind(1))

	var slider: HSlider = row.get_node(^"Offset")
	slider.value = offset
	slider.value_changed.connect(edit.unbind(1))

	var remove_button: Button = row.get_node(^"Remove")
	remove_button.pressed.connect(remove_stop.bind(row))

	stops.add_child(row, true)


func remove_stop(row: Control) -> void:
	if is_last_stop:
		push_warning("Gradient needs at least one stop")
		return

	stops.remove_child(row)
	row.queue_free()
	edit()


func _on_preset_item_selected(index: int) -> void:
	load_stops(presets[index])
	edit()


func _on_add_stop_pressed() -> void:
	add_stop(0.5, gradient.sample(0.5))
	edit()


func edit() -> void:
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()

	for row in stops.get_children():
		var color_button: ColorPickerButton = row.get_node(^"Color")
		var slider: HSlider = row.get_node(^"Offset")
		offsets.append(slider.value)
		colors.append(color_button.color)

	edited.emit(gradient, "offsets", offsets)
	edited.emit(gradient, "colors", colors)
