# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name UI
extends CanvasLayer

signal preset_selected(index: int)
signal edited(resource: Resource, property: String, value: Variant, extra_delay: float)
signal resolution_selected(width: int)
signal update_requested
signal auto_update_toggled(toggled_on: bool)
signal debounce_changed(seconds: float)
signal shape_selected(index: int)
signal uniform_changed(uniform: StringName, value: Variant)
signal fov_changed(fov: float)
signal wireframe_toggled(toggled_on: bool)
signal rotation_paused(paused: bool)
signal zoom_reset

const PlayIcon: Texture2D = preload("res://demo/icons/play.svg")
const PauseIcon: Texture2D = preload("res://demo/icons/pause.svg")

@export var preset_group: ButtonGroup

@onready var noise_presets: Container = %NoisePresets
@onready var noise_texture_settings: NoiseTexture3DSettings = %NoiseTexture3DSettings
@onready var noise_settings: SettingsPanel = %FastNoiseLiteSettings
@onready var scene_settings: SceneSettings = %SceneSettings
@onready var fps_counter: FpsCounter = %FpsCounter
@onready var generating_bar: ProgressBar = %Generating
@onready var update_button: Button = %Update
@onready var play_pause: Button = %PlayPause
@onready var generation_inputs: Array[Control] = [noise_presets, %NoiseTexture3D, %FastNoiseLite]

var animating: bool:
	get: return scene_settings.animating
var gradient: Gradient:
	get: return noise_texture_settings.gradient
var selected_preset: int:
	get: return preset_group.get_pressed_button().get_index()


func _ready() -> void:
	noise_texture_settings.edited.connect(edited.emit)
	noise_texture_settings.resolution_selected.connect(resolution_selected.emit)
	noise_settings.edited.connect(edited.emit)
	scene_settings.debounce_changed.connect(debounce_changed.emit)
	scene_settings.shape_selected.connect(shape_selected.emit)
	scene_settings.uniform_changed.connect(uniform_changed.emit)
	scene_settings.fov_changed.connect(fov_changed.emit)
	scene_settings.wireframe_toggled.connect(wireframe_toggled.emit)


func _input(event: InputEvent) -> void:
	var is_submit := event.is_action_pressed(&"ui_text_submit")
	var is_text_focused := get_viewport().gui_get_focus_owner() is LineEdit
	var is_update := event.is_action_pressed(&"update")
	if is_update or is_submit and is_text_focused:
		update_requested.emit.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_hide"):
		get_tree().set_group(&"hideable", "visible", not play_pause.visible)

	if event.is_action_pressed(&"pause"):
		play_pause.button_pressed = not play_pause.button_pressed


func edit(texture: NoiseTexture3D) -> void:
	noise_texture_settings.edit(texture)
	noise_settings.edit(texture.noise)
	set_generating(generating_bar.visible)


func set_uniforms(lod_bias: float, alpha_thickness: float, translation: int) -> void:
	scene_settings.set_uniforms(lod_bias, alpha_thickness, translation)


func set_texture_offset(p_offset: Vector3) -> void:
	scene_settings.set_texture_offset(p_offset)


func set_edits_pending(pending: bool) -> void:
	update_button.disabled = not pending


# During regeneration any edits would queue a second regen and fire `changed` too early
func set_generating(generating: bool) -> void:
	generating_bar.visible = generating
	fps_counter.paused = generating
	scene_settings.set_generating(generating)

	for container in generation_inputs:
		for button: BaseButton in container.find_children("*", "BaseButton", true, false):
			button.disabled = generating
		for spin_box: SpinBox in container.find_children("*", "SpinBox", true, false):
			spin_box.editable = not generating
		for slider: Slider in container.find_children("*", "Slider", true, false):
			slider.editable = not generating


func _on_preset_pressed(index: int) -> void:
	preset_selected.emit(index)


func _on_update_pressed() -> void:
	update_requested.emit()


func _on_auto_update_toggled(toggled_on: bool) -> void:
	update_button.visible = not toggled_on
	auto_update_toggled.emit(toggled_on)


func _on_play_pause_toggled(toggled_on: bool) -> void:
	play_pause.icon = PlayIcon if toggled_on else PauseIcon
	rotation_paused.emit(toggled_on)


func _on_reset_pressed() -> void:
	zoom_reset.emit()
