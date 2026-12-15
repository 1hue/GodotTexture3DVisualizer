# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name CameraRig
extends Node3D

const SENSITIVITY := 0.01
const SMOOTHING := 12.0
const RETURN_SPEED := 0.7
const ROTATION_SPEED := deg_to_rad(20)
const MAX_PITCH := deg_to_rad(80.0)
const ZOOM_STEP := 0.9
const MAX_ZOOM := 10.0

@export var is_paused := false

@onready var camera: Camera3D = $Camera3D
@onready var camera_offset: Vector3 = camera.position

var is_dragging := false
var yaw := 0.0
var pitch := 0.0
var target_yaw := 0.0
var target_pitch := 0.0
var zoom := 1.0
var target_zoom := 1.0


func _process(delta: float) -> void:
	var smoothing := clampf(SMOOTHING * delta, 0.0, 1.0)

	if is_dragging:
		yaw = lerp_angle(yaw, target_yaw, smoothing)
	elif not is_paused:
		yaw += ROTATION_SPEED * delta
		target_pitch = lerp(target_pitch, 0.0, clamp(RETURN_SPEED * delta, 0.0, 1.0))

	pitch = lerp(pitch, target_pitch, smoothing)
	zoom = lerp(zoom, target_zoom, smoothing)

	rotation = Vector3(pitch, yaw, 0.0)
	camera.position = camera_offset * zoom


func reset_zoom() -> void:
	target_zoom = 1.0


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion

	if button:
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				is_dragging = button.pressed
			MOUSE_BUTTON_WHEEL_UP when button.pressed:
				target_zoom *= ZOOM_STEP
			MOUSE_BUTTON_WHEEL_DOWN when button.pressed:
				target_zoom = min(target_zoom / ZOOM_STEP, MAX_ZOOM)

	elif motion and is_dragging:
		target_yaw -= motion.relative.x * SENSITIVITY
		target_pitch = clamp(target_pitch - motion.relative.y * SENSITIVITY, -MAX_PITCH, MAX_PITCH)
