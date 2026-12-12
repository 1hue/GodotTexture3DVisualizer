# Copyright (c) 2025 1hue - MIT License
class_name CameraOrbit
extends Node3D

const SENSITIVITY := 0.01
const RETURN_SPEED := 0.7
const ROTATION_SPEED := deg_to_rad(20)
const MAX_PITCH := deg_to_rad(80.0)
const ZOOM_STEP := 0.9
const MAX_ZOOM := 10.0

@onready var camera: Camera3D = $Camera3D
@onready var camera_offset: Vector3 = camera.position

var is_dragging := false
var is_paused := false
var last_mouse_pos := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var target_yaw := 0.0
var target_pitch := 0.0
var zoom := 1.0
var target_zoom := 1.0


func _process(delta: float) -> void:
	if is_dragging:
		yaw = lerp_angle(yaw, target_yaw, clamp(12.0 * delta, 0.0, 1.0))
	elif not is_paused:
		yaw += ROTATION_SPEED * delta
		target_pitch = lerp(target_pitch, 0.0, clamp(RETURN_SPEED * delta, 0.0, 1.0))

	pitch = lerp(pitch, target_pitch, clamp(12.0 * delta, 0.0, 1.0))
	zoom = lerp(zoom, target_zoom, clamp(12.0 * delta, 0.0, 1.0))

	rotation = Vector3(pitch, yaw, 0.0)
	camera.position = camera_offset * zoom


func reset_zoom() -> void:
	target_zoom = 1.0


func _unhandled_input(event):
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				is_dragging = event.is_pressed()
				if is_dragging:
					last_mouse_pos = event.position
			MOUSE_BUTTON_WHEEL_UP when event.is_pressed():
				target_zoom *= ZOOM_STEP
			MOUSE_BUTTON_WHEEL_DOWN when event.is_pressed():
				target_zoom = min(target_zoom / ZOOM_STEP, MAX_ZOOM)

	elif event is InputEventMouseMotion and is_dragging:
		var delta: Vector2 = event.position - last_mouse_pos
		last_mouse_pos = event.position
		target_yaw -= delta.x * SENSITIVITY
		target_pitch = clamp(target_pitch - delta.y * SENSITIVITY, -MAX_PITCH, MAX_PITCH)
