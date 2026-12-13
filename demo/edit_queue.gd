# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name EditQueue
extends Node

signal applied(changed: bool)
signal pending_changed(pending: bool)

@export_range(0.05, 2.0, 0.05, "suffix:s") var delay := 0.3
@export var auto_apply := true

@onready var debounce: Timer = %Debounce

var pending: Dictionary[Array, Variant] = {}


func queue(resource: Resource, property: String, value: Variant, extra_delay := 0.0) -> void:
	pending[[resource, property]] = value
	pending_changed.emit(true)

	if auto_apply:
		debounce.start(delay + extra_delay)


func read(resource: Resource, property: String) -> Variant:
	return pending.get([resource, property], resource.get(property))


func apply() -> void:
	debounce.stop()
	var changed := false

	for edit: Array in pending:
		var resource: Resource = edit[0]
		var property: String = edit[1]
		var before: Variant = resource.get(property)
		resource.set(property, pending[edit])
		var is_changed: bool = resource.get(property) != before
		changed = changed or is_changed
	pending.clear()
	pending_changed.emit(false)

	applied.emit(changed)


func clear() -> void:
	debounce.stop()
	pending.clear()
	pending_changed.emit(false)


func set_delay(seconds: float) -> void:
	delay = seconds


func set_auto_apply(enabled: bool) -> void:
	auto_apply = enabled

	if enabled:
		apply()
