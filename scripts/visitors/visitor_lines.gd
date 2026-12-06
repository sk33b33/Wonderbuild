class_name VisitorLines
extends Resource
## What visitors say. Kind and encouraging only: visitors never criticise a
## build or a failed test (all-ages, non-punitive). Short enough for a bubble.

@export var arrive_generic: PackedStringArray = []
@export var arrive_vehicle: PackedStringArray = []
@export var arrive_big_build: PackedStringArray = []
@export var arrive_connected: PackedStringArray = []
@export var test_success: PackedStringArray = []
@export var test_try_again: PackedStringArray = []
@export var unlock: PackedStringArray = []


func all_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for list: PackedStringArray in [arrive_generic, arrive_vehicle, arrive_big_build, arrive_connected,
			test_success, test_try_again, unlock]:
		lines.append_array(list)
	return lines
