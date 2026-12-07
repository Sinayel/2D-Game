extends Node

var day_time := 300.0
var night_time := 100.0
var speed_time := 1.0
var accel_time := 15.0

var time := 0.0          # temps actuel dans le cycle [0, day_time + night_time[
var day_progress := 0.0  # 0 -> 1 pendant la journée (reste figé la nuit)

func total_time() -> float:
	return day_time + night_time

func is_day() -> bool:
	return time < day_time

func _process(delta: float) -> void:
	if Input.is_action_pressed("t_pressed"):
		time += delta * accel_time
	time += delta * speed_time
	time = fmod(time, total_time())

	if is_day():
		day_progress = time / day_time
