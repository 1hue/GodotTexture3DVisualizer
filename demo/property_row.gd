# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

@tool
class_name PropertyRow
extends VBoxContainer

signal edited(resource: Resource, property: String, value: Variant)

@export var resource: Resource:
	set(value):
		resource = value
		build()
		notify_property_list_changed()

@export var property: String:
	set(value):
		property = value
		build()

@onready var label: Label = %Label
@onready var check_box: CheckBox = %CheckBox
@onready var help: HelpButton = %Help
@onready var number_field: NumberField = %NumberField
@onready var option: OptionButton = %OptionButton


func _ready() -> void:
	build()


func _validate_property(info: Dictionary) -> void:
	if info.name != "property" or not resource:
		return

	var names: PackedStringArray = []
	for item in ClassDB.class_get_property_list(resource.get_class(), true):
		if item.usage & PROPERTY_USAGE_EDITOR:
			names.append(item.name)
	info.hint = PROPERTY_HINT_ENUM
	info.hint_string = ",".join(names)


func build() -> void:
	if not is_node_ready():
		return

	for control: Control in [label, check_box, help, number_field, option]:
		control.hide()
	if not resource or property.is_empty():
		return

	var resource_class: String = resource.get_class()
	var properties := ClassDB.class_get_property_list(resource_class, true)
	var index: int = properties.find_custom(func(item: Dictionary) -> bool: return item.name == property)
	if index == -1:
		push_warning("%s has no property %s" % [resource_class, property])
		return

	var info: Dictionary = properties[index]
	var value: Variant = resource.get(property)
	label.text = property.capitalize()

	help.tooltip_text = ClassDocs.describe(resource_class, property)
	help.visible = not help.tooltip_text.is_empty()
	if not help.visible:
		push_warning("No docs for %s.%s" % [resource_class, property])

	match info.type:
		TYPE_BOOL:
			check_box.text = label.text
			check_box.accessibility_name = label.text + " toggle"
			check_box.set_pressed_no_signal(value)
			check_box.show()

		TYPE_INT when info.hint == PROPERTY_HINT_ENUM:
			option.clear()
			for item in info.hint_string.split(","):
				option.add_item(item)
			option.select(value)
			option.accessibility_name = label.text
			option.show()
			label.show()

		TYPE_INT, TYPE_FLOAT:
			var hint_type: PropertyHint = info.hint
			var has_range := hint_type == PROPERTY_HINT_RANGE
			number_field.set_block_signals(true)
			number_field.step = 1.0 if info.type == TYPE_INT else 0.01
			number_field.allow_greater = true
			number_field.allow_lesser = true
			number_field.exp_edit = false
			number_field.slider.visible = has_range

			if has_range:
				var hint: PackedStringArray = info.hint_string.split(",")
				number_field.min_value = float(hint[0])
				number_field.max_value = float(hint[1])
				number_field.step = float(hint[2])
				number_field.allow_greater = "or_greater" in hint
				number_field.allow_lesser = "or_less" in hint
				number_field.exp_edit = "exp" in hint

			number_field.value = value
			number_field.set_block_signals(false)
			number_field.label = label.text
			number_field.show()
			label.show()

		_:
			push_warning("No control for %s.%s" % [resource_class, property])


func edit(value: Variant) -> void:
	edited.emit(resource, property, value)
