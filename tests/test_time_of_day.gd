extends RefCounted
## WB-039: the island can be lit as day, golden hour or dusk (Settings -> World).

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main() -> Main:
	var main: Main = Helpers.spawn_main(runner)
	await _frames(6)
	return main


func test_setting_defaults_to_day_and_bad_values_are_cleaned() -> void:
	var settings := SettingsService.new()
	runner.check(settings.get_value(&"time_of_day") == "day", "starts as day")
	settings.set_value(&"time_of_day", "midnight", false)
	runner.check(settings.get_value(&"time_of_day") == "day", "unknown names fall back to day")
	settings.set_value(&"time_of_day", 7, false)
	runner.check(settings.get_value(&"time_of_day") == "day", "wrong types fall back to day")
	settings.set_value(&"time_of_day", "golden", false)
	runner.check(settings.get_value(&"time_of_day") == "golden", "golden is accepted")
	settings.free()


func test_step_goes_round_the_day() -> void:
	var settings := SettingsService.new()
	var seen: Array[String] = []
	for i: int in 4:
		settings.step_time_of_day(1)
		seen.append(str(settings.get_value(&"time_of_day")))
	runner.check(",".join(seen) == "golden,dusk,day,golden", "cycles day, golden, dusk: %s" % str(seen))
	settings.step_time_of_day(-1)
	runner.check(settings.get_value(&"time_of_day") == "day", "can step back")
	settings.free()


func test_changing_it_relights_the_island() -> void:
	var main: Main = await _main()
	var world: WorldLook = main.get_node(^"World")
	var sun: DirectionalLight3D = world.sun
	var env: Environment = world.environment.environment
	var day_sun: Color = sun.light_color
	var day_top: Color = (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color
	var day_elevation: float = asin(-(-sun.global_transform.basis.z).y)
	main.settings.set_value(&"time_of_day", "golden")
	await _frames(2)
	var golden_elevation: float = asin(-(-sun.global_transform.basis.z).y)
	runner.check(world.get_time_of_day() == "golden", "world follows the setting")
	runner.check(sun.light_color.r > sun.light_color.b + 0.3 and sun.light_color != day_sun, "golden light is warm")
	runner.check(golden_elevation < day_elevation - 0.4, "the sun is lower (%.2f vs %.2f rad)" % [golden_elevation, day_elevation])
	runner.check(is_equal_approx((-sun.global_transform.basis.z).y, -sin(deg_to_rad(17.0))), "sun is exactly 17 degrees up")
	runner.check((env.sky.sky_material as ProceduralSkyMaterial).sky_top_color != day_top, "the sky changed")
	main.settings.set_value(&"time_of_day", "dusk")
	runner.check(sun.light_energy > 0.6, "dusk is still bright enough to build (%.2f)" % sun.light_energy)
	main.settings.set_value(&"time_of_day", "day")
	runner.check(sun.light_color.is_equal_approx(day_sun) and (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color.is_equal_approx(day_top), "day is back exactly")
	main.free()


func test_scene_resources_are_not_edited() -> void:
	var main: Main = await _main()
	main.settings.set_value(&"time_of_day", "dusk")
	await _frames(2)
	var fresh: Node = (load("res://scenes/world/world_test_island.tscn") as PackedScene).instantiate()
	var env: Environment = (fresh.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	runner.check((env.sky.sky_material as ProceduralSkyMaterial).sky_top_color.is_equal_approx(Color(0.22, 0.48, 0.86)),
		"a new island still starts as day, so tests and other scenes aren't affected")
	fresh.free()
	main.free()


func test_menu_button_cycles_and_saves() -> void:
	var main: Main = await _main()
	var button: Button = main.settings_menu.find_child("TimeOfDayButton", true, false)
	runner.check(button != null and button.text == "Time of day: Day", "button shows the current time")
	button.pressed.emit()
	await _frames(2)
	runner.check(button.text == "Time of day: Golden hour", "button text follows: %s" % button.text)
	var file := ConfigFile.new()
	file.load(Helpers.TEST_SETTINGS)
	runner.check(file.get_value("settings", "time_of_day", "") == "golden", "choice is saved")
	main.settings.reset_to_defaults()
	await _frames(2)
	runner.check((main.get_node(^"World") as WorldLook).get_time_of_day() == "day", "Reset all settings brings back the day")
	main.free()
