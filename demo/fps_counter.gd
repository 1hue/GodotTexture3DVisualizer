# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name FpsCounter
extends Label

const WINDOW_SECONDS := 10

var paused := false:
	set(value):
		paused = value
		restart_second()
var averages: Array[float] = []
var frames := 0
var second_start_usec := Time.get_ticks_usec()


func _process(_delta: float) -> void:
	if paused:
		return

	frames += 1
	var elapsed := (Time.get_ticks_usec() - second_start_usec) / 1e6
	if elapsed < 1.0:
		return

	averages.append(frames / elapsed)
	if averages.size() > WINDOW_SECONDS:
		averages.pop_front()
	restart_second()

	text = "%d FPS\n%d low" % [averages.back(), averages.min()]


func restart_second() -> void:
	frames = 0
	second_start_usec = Time.get_ticks_usec()
