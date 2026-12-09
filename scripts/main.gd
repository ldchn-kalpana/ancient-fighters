extends Node2D

const Campaign = preload("res://scripts/campaign.gd")
const Battle = preload("res://scripts/battle.gd")
const Stage = preload("res://scripts/stage.gd")
const Sound = preload("res://scripts/sound.gd")
const INK = Color("191817")
const PAPER = Color("f3e6ce")
const MUTED = Color("c0ad94")
const RED = Color("ac432e")
const GOLD = Color("deba79")
const SAVE = "user://campaign.json"
const OPTIONS = "user://settings.json"
const DEFAULT_KEYS = {"left": KEY_A, "right": KEY_D, "jump": KEY_W, "crouch": KEY_S, "light": KEY_J, "heavy": KEY_K, "special": KEY_L, "block": KEY_SPACE, "dodge": KEY_SHIFT, "pause": KEY_ESCAPE}
const PAD = {"jump": JOY_BUTTON_A, "light": JOY_BUTTON_X, "heavy": JOY_BUTTON_Y, "special": JOY_BUTTON_B, "block": JOY_BUTTON_RIGHT_SHOULDER, "dodge": JOY_BUTTON_LEFT_SHOULDER, "pause": JOY_BUTTON_START, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "crouch": JOY_BUTTON_DPAD_DOWN}

var profile: Dictionary = {}
var settings := {"music": 0.68, "sfx": 0.76, "voice": 0.72, "fullscreen": false, "shake": true, "resolution": 1, "keys": DEFAULT_KEYS.duplicate()}
var screen := "title"
var match_number := 0
var selected_region := 0
var battle: Battle
var result: Dictionary = {}
var stage: Stage
var sound: Sound
var overlay: Control
var settings_back := "title"
var bind_action := ""
var pending_class := ""
var first_focus: Control
var shake := 0.0
var serif: SystemFont
var status: Label
var save_error := ""
var returning_to_results := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Engine.max_fps = 60
	if "--smoke-test" in OS.get_cmdline_user_args():
		# Exercise the native screen flow without reading or writing a real player save.
		_run_smoke.call_deferred()
	Input.set_use_accumulated_input(false)
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "Times New Roman"])
	stage = Stage.new()
	stage.serif = serif
	add_child(stage)
	sound = Sound.new()
	add_child(sound)
	if not testing():
		profile = read_json(SAVE)
		var loaded := read_json(OPTIONS)
		settings.merge(loaded, true)
	apply_inputs()
	apply_settings()
	show_screen("title")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_cleanly()

func quit_cleanly() -> void:
	sound.stop_all()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()

func testing() -> bool:
	return "--smoke-test" in OS.get_cmdline_user_args()

func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var value: Variant = JSON.parse_string(file.get_as_text())
	return value if value is Dictionary else {}

func persist(path: String, data: Dictionary) -> void:
	if testing() and path in [SAVE, OPTIONS]:
		return
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()
		if DirAccess.rename_absolute(path + ".tmp", path) == OK:
			save_error = ""
			return
	save_error = "Couldn’t save. Check that the game can write to its save directory."

func apply_inputs() -> void:
	for action: String in DEFAULT_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.28)
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = int(settings.keys.get(action, DEFAULT_KEYS[action]))
		InputMap.action_add_event(action, key)
		if PAD.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[action]
			InputMap.action_add_event(action, button)
		if action in ["left", "right", "crouch"]:
			var axis := InputEventJoypadMotion.new()
			axis.axis = JOY_AXIS_LEFT_Y if action == "crouch" else JOY_AXIS_LEFT_X
			axis.axis_value = -1 if action == "left" else 1
			InputMap.action_add_event(action, axis)

func apply_settings() -> void:
	for bus in ["Music", "SFX", "Voice"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(0.0001, settings[bus.to_lower()])))
	if not DisplayServer.get_name() == "headless":
		var window := get_window()
		window.mode = Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED
		if not settings.fullscreen:
			window.size = [Vector2i(960, 540), Vector2i(1152, 648), Vector2i(1600, 900), Vector2i(1920, 1080)][int(settings.resolution)]

func _input(event: InputEvent) -> void:
	if not bind_action.is_empty() and event is InputEventKey and event.pressed and not event.echo:
		var previous := int(settings.keys[bind_action])
		for action: String in DEFAULT_KEYS:
			if action != bind_action and int(settings.keys[action]) == event.physical_keycode:
				settings.keys[action] = previous
		settings.keys[bind_action] = event.physical_keycode
		bind_action = ""
		apply_inputs()
		persist(OPTIONS, settings)
		show_screen("settings")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if screen == "fight":
			show_screen("pause")
			get_viewport().set_input_as_handled()
		elif screen == "pause":
			show_screen("fight")
			get_viewport().set_input_as_handled()
		elif screen == "settings":
			show_screen(settings_back)
			get_viewport().set_input_as_handled()

func _physics_process(dt: float) -> void:
	if screen != "fight" or battle == null:
		return
	var input := {"move": Input.get_axis("left", "right"), "block": Input.is_action_pressed("block"), "crouch": Input.is_action_pressed("crouch")}
	for action in ["jump", "dodge", "light", "heavy", "special"]:
		input[action] = Input.is_action_just_pressed(action)
	battle.step(dt, input)
	for sound_id in battle.sounds:
		sound.effect(sound_id)
		if sound_id in ["heavy", "knockout"]:
			shake = 0.17
	battle.sounds.clear()
	shake = maxf(0, shake - dt)
	stage.jolt = Vector2(sin(shake * 173) * shake * 44, cos(shake * 128) * shake * 24) if settings.shake else Vector2.ZERO
	sound.intense = minf(battle.player.hp / battle.player.max_hp, battle.enemy.hp / battle.enemy.max_hp) < 0.3
	sound.phase = battle.phase
	if battle.finished:
		finish_match()

func start_match() -> void:
	battle = Battle.new()
	battle.setup(profile, match_number)
	stage.battle = battle
	show_screen("fight")

func finish_match() -> void:
	result = Campaign.score(battle.player.hp / battle.player.max_hp, battle.elapsed, battle.best_combo, battle.hurt, match_number + 1, battle.won)
	var old_level: int = profile.level
	Campaign.earn(profile, result.total)
	if profile.level > old_level:
		sound.effect("level")
	if battle.won:
		profile.open = maxi(profile.open, match_number + 1)
		var key := "%d/%s" % [match_number, str(profile.hard)]
		if result.total > int(profile.best.get(key, {}).get("total", 0)):
			profile.best[key] = result
		if match_number == 24:
			profile.ended = true
	persist(SAVE, profile)
	sound.effect("victory" if battle.won else "defeat")
	show_screen("results")

func choose_fighter(fighter: String) -> void:
	pending_class = fighter
	if not profile.is_empty() and (int(profile.open) > 0 or int(profile.xp) > 0 or bool(profile.ended)):
		show_screen("confirm")
	else:
		new_campaign(fighter)

func new_campaign(fighter: String) -> void:
	var unlocks := bool(profile.get("ended", false))
	profile = Campaign.fresh(fighter)
	profile.ended = unlocks
	selected_region = 0
	persist(SAVE, profile)
	show_screen("map")

func navigate(name: String) -> Callable:
	return func(): show_screen(name)

func show_screen(name: String) -> void:
	screen = name
	stage.mode = name
	stage.region = int(match_number / 5.0) if name in ["brief", "fight", "pause", "results", "ending"] else selected_region if name == "map" else 0
	stage.jolt = Vector2.ZERO
	sound.region = stage.region
	sound.scene = name
	if name != "fight":
		sound.intense = false
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	first_focus = null
	if name == "fight":
		return
	match name:
		"title": title_screen()
		"select": select_screen()
		"confirm": confirm_screen()
		"map": map_screen()
		"brief": brief_screen()
		"results": results_screen()
		"skills": skills_screen()
		"pause": pause_screen()
		"settings": settings_screen()
		"ending": ending_screen()
	if is_instance_valid(first_focus) and (name in ["pause", "confirm"] or not Input.get_connected_joypads().is_empty()):
		first_focus.grab_focus()
	if not save_error.is_empty():
		label(save_error, Vector2(54, 684), 15, Color("ff9e82"))

func box(rect: Rect2, fill: Color, stroke := Color.TRANSPARENT) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(panel)
	return panel

func label(value: String, at: Vector2, pixels: int, color := PAPER, display := false) -> Label:
	var node := Label.new()
	node.text = value
	node.position = at
	node.add_theme_font_size_override("font_size", pixels)
	node.add_theme_color_override("font_color", color)
	if display:
		node.add_theme_font_override("font", serif)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(node)
	return node

func action(value: String, at: Vector2, extent: Vector2, callback: Callable, primary := false, disabled := false) -> Button:
	var node := Button.new()
	node.text = value
	node.position = at
	node.size = extent
	node.disabled = disabled
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 18)
	node.add_theme_color_override("font_color", PAPER)
	node.add_theme_color_override("font_hover_color", Color.WHITE)
	node.add_theme_color_override("font_disabled_color", Color("8f8172"))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = RED if primary else Color("292521")
		style.border_color = Color("75533a") if primary else Color("5b4b3c")
		style.set_border_width_all(1)
		style.content_margin_left = 17
		style.content_margin_right = 17
		if state == "hover" or state == "pressed":
			style.bg_color = Color("c1533a") if primary else Color("463629")
			style.border_color = GOLD
		elif state == "disabled":
			style.bg_color = Color("24201d")
		elif state == "focus":
			style.draw_center = false
			style.border_color = GOLD
			style.set_border_width_all(2)
		node.add_theme_stylebox_override(state, style)
	node.pressed.connect(func(): sound.effect("menu"); callback.call())
	overlay.add_child(node)
	if first_focus == null and not disabled:
		first_focus = node
	return node

func heading(tag: String, title: String, sub: String = "") -> void:
	label(tag, Vector2(58, 44), 16, GOLD)
	label(title, Vector2(54, 73), 48, PAPER, true)
	if not sub.is_empty():
		label(sub, Vector2(58, 141), 18, MUTED)

func title_screen() -> void:
	label("SINGLE-PLAYER DUELS  /  FIVE ARENAS", Vector2(73, 116), 15, GOLD)
	label("Ancient", Vector2(63, 148), 101, PAPER, true)
	label("Fighters", Vector2(65, 245), 101, PAPER, true)
	box(Rect2(73, 369, 112, 3), RED)
	var has_save := not profile.is_empty()
	if has_save:
		action("Continue", Vector2(73, 402), Vector2(245, 49), continue_campaign, true)
	action("Start campaign", Vector2(73, 460 if has_save else 402), Vector2(245, 49), navigate("select"), not has_save)
	action("Settings", Vector2(73, 518 if has_save else 460), Vector2(245, 49), func(): settings_back = "title"; show_screen("settings"))
	action("Quit", Vector2(73, 576 if has_save else 518), Vector2(245, 49), quit_cleanly)
	label("KEYBOARD  /  CONTROLLER", Vector2(74, 668), 13, MUTED)

func continue_campaign() -> void:
	selected_region = mini(4, int(float(profile.open) / 5.0))
	show_screen("map")

func select_screen() -> void:
	heading("CAMPAIGN", "Choose your fighter", "Choose a fighting style for this campaign.")
	var names := ["Samurai", "Ninja", "Ronin"]
	for i in range(3):
		var fighter: String = names[i]
		var x := 57.0 + i * 396
		var unlocked := fighter != "Ronin" or bool(profile.get("ended", false))
		box(Rect2(x, 205, 374, 382), Color("24201d"), Color("6a5340"))
		var portrait := TextureRect.new()
		portrait.texture = stage.portrait(fighter)
		portrait.position = Vector2(x + 78, 218)
		portrait.size = Vector2(218, 182)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(portrait)
		label(fighter, Vector2(x + 23, 409), 33, PAPER, true)
		var stats: Array = Campaign.CLASSES[fighter]
		var summary: String = ["High damage · strong guard", "Fast footwork · quick dodge", "Timed parries · counter attacks"][i]
		label(summary, Vector2(x + 24, 457), 17, MUTED)
		label("%d HP     %d SPEED" % [stats[0], stats[1]], Vector2(x + 24, 485), 15, GOLD)
		action("Select " + fighter if unlocked else "Unlock by clearing the campaign", Vector2(x + 23, 525), Vector2(324, 44), choose_fighter.bind(fighter), true, not unlocked)
	action("Back", Vector2(57, 627), Vector2(155, 44), navigate("title"))

func confirm_screen() -> void:
	heading("CAMPAIGN", "Start a new campaign?", "Starting as %s replaces your current fight progress and upgrades." % pending_class)
	action("Start campaign", Vector2(58, 218), Vector2(250, 49), new_campaign.bind(pending_class), true)
	action("Keep current campaign", Vector2(58, 280), Vector2(250, 49), navigate("select"))

func select_region(region: int) -> void:
	selected_region = region
	show_screen("map")

func select_match(number: int) -> void:
	match_number = number
	show_screen("brief")

func map_screen() -> void:
	heading("CAMPAIGN  /  " + ("HARD" if profile.hard else "STANDARD"), "The road to the Shogun", "%s   ·   Level %d   ·   %d / 25 fights cleared" % [profile.fighter, profile.level, profile.open])
	for i in range(5):
		action(Campaign.ARENAS[i], Vector2(57 + 234 * i, 202), Vector2(218, 45), select_region.bind(i), i == selected_region)
	box(Rect2(57, 266, 1154, 318), Color(0.10, 0.09, 0.08, 0.93), Color("66503d"))
	for row in range(5):
		var number := selected_region * 5 + row
		var y := 280.0 + 59 * row
		var record: Dictionary = profile.best.get("%d/%s" % [number, str(profile.hard)], {})
		var unlocked := number <= int(profile.open)
		label("%02d / %02d" % [selected_region + 1, row + 1], Vector2(79, y + 9), 15, GOLD)
		label(Campaign.BOSSES[number][0], Vector2(171, y + 4), 24, PAPER if unlocked else MUTED, true)
		label(Campaign.BOSSES[number][1], Vector2(600, y + 10), 16, MUTED)
		action("Locked" if not unlocked else "Duel" if record.is_empty() else "Replay   ·   " + record.grade, Vector2(1027, y + 1), Vector2(156, 43), select_match.bind(number), unlocked and number == int(profile.open), not unlocked)
	action("Title", Vector2(57, 622), Vector2(135, 44), navigate("title"))
	action("Skills   ·   %d points" % profile.points, Vector2(206, 622), Vector2(209, 44), func(): returning_to_results = false; show_screen("skills"))
	if profile.ended:
		action("Standard campaign" if profile.hard else "Hard campaign", Vector2(972, 622), Vector2(238, 44), toggle_hard)

func toggle_hard() -> void:
	var next := not bool(profile.hard)
	profile["other_open"] = int(profile.get("other_open", 0))
	var current := int(profile.open)
	profile.open = profile.other_open
	profile.other_open = current
	profile.hard = next
	selected_region = 0
	persist(SAVE, profile)
	show_screen("map")

func brief_screen() -> void:
	var boss: Array = Campaign.BOSSES[match_number]
	var arena: int = int(match_number / 5.0)
	heading("%s  /  DUEL %d–%d" % [Campaign.ARENAS[arena].to_upper(), arena + 1, match_number % 5 + 1], boss[0], boss[1])
	var stories := ["The bamboo falls still as a challenger bars the mountain road.", "The shrine bells fall quiet. Your challenger waits at the gate.", "Footsteps approach through the smoke of the abandoned village.", "Across the frozen courtyard, a challenger steps out of the snowfall.", "Beyond the palace gate lies the last road to the throne."]
	label(stories[arena], Vector2(59, 186), 20, PAPER)
	var portrait := TextureRect.new()
	portrait.texture = stage.boss_portrait(match_number)
	portrait.position = Vector2(939, 190)
	portrait.size = Vector2(242, 266)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(portrait)
	action("Begin duel", Vector2(58, 249), Vector2(214, 48), start_match, true)
	action("Back to map", Vector2(287, 249), Vector2(197, 48), navigate("map"))
	box(Rect2(57, 519, 640, 151), Color(0.10, 0.09, 0.08, 0.92), Color("66503d"))
	label("KEYBOARD CONTROLS", Vector2(75, 529), 14, GOLD)
	label("%s / %s Move    %s Jump    %s Crouch    %s Dodge" % [key_name("left"), key_name("right"), key_name("jump"), key_name("crouch"), key_name("dodge")], Vector2(75, 554), 16)
	label("%s Light    %s Heavy    %s Special    %s Guard" % [key_name("light"), key_name("heavy"), key_name("special"), key_name("block")], Vector2(75, 580), 16)

	label("GAMEPAD", Vector2(75, 610), 14, GOLD)
	label("Stick / D-pad Move    A Jump    X Light    Y Heavy    B Special    RB Guard    LB Dodge", Vector2(75, 636), 13, MUTED)

func key_name(id: String) -> String:
	return OS.get_keycode_string(int(settings.keys[id]))

func results_screen() -> void:
	var final_win := battle.won and match_number == 24
	heading("DUEL RESULTS  /  %s" % Campaign.ARENAS[int(match_number / 5.0)].to_upper(), "Victory" if battle.won else "Defeat", Campaign.BOSSES[match_number][0])
	box(Rect2(57, 199, 540, 362), Color("24201d"), Color("6a5340"))
	var names := ["Base points", "Remaining health", "Time bonus", "Combo bonus", "Flawless bonus"]
	var keys := ["base", "health", "speed", "combo", "flawless"]
	for i in range(names.size()):
		label(names[i], Vector2(82, 224 + i * 40), 19, MUTED)
		label(str(result[keys[i]]), Vector2(485, 224 + i * 40), 19)
	box(Rect2(82, 429, 486, 1), Color("75533a"))
	label("TOTAL   ·   GRADE " + result.grade, Vector2(82, 448), 25, GOLD, true)
	label(str(result.total), Vector2(470, 445), 29, PAPER, true)
	var xp_max := Campaign.needed(profile.level)
	label("Level %d   ·   %s" % [profile.level, "Maximum level" if profile.level == 30 else "%d / %d XP" % [profile.xp, xp_max]], Vector2(83, 503), 17, MUTED)
	box(Rect2(83, 539, 488, 5), Color("524135"))
	var fraction := 1.0 if profile.level == 30 else float(profile.xp) / xp_max
	if fraction > 0:
		box(Rect2(83, 539, 488 * fraction, 5), GOLD)
	if battle.animal_hits > 0:
		label("Animal hits: %d" % battle.animal_hits, Vector2(82, 570), 17, MUTED)
	if final_win:
		action("See ending", Vector2(57, 609), Vector2(170, 49), navigate("ending"), true)
	elif not battle.won:
		action("Retry duel", Vector2(57, 609), Vector2(170, 49), start_match, true)
	else:
		action("Next duel", Vector2(57, 609), Vector2(170, 49), func(): match_number += 1; selected_region = int(match_number / 5.0); show_screen("brief"), true)
	action("Level map", Vector2(242, 609), Vector2(155, 49), navigate("map"))
	if profile.points > 0:
		action("Spend %d skill points" % profile.points, Vector2(411, 609), Vector2(227, 49), func(): returning_to_results = true; show_screen("skills"))

func spend(index: int) -> void:
	if profile.points > 0:
		profile.skills[index] += 1
		profile.points -= 1
		persist(SAVE, profile)
		show_screen("skills")

func skills_screen() -> void:
	heading("PROGRESSION", "Train your fighter", "%s   ·   Level %d   ·   %d points available" % [profile.fighter, profile.level, profile.points])
	box(Rect2(57, 198, 875, 346), Color("24201d"), Color("6a5340"))
	for i in range(5):
		var y := 211.0 + i * 64
		label(Campaign.SKILLS[i], Vector2(81, y + 6), 24, PAPER, true)
		label(Campaign.EFFECTS[i], Vector2(283, y + 10), 17, MUTED)
		label(str(int(profile.skills[i])), Vector2(730, y + 9), 20, GOLD)
		action("+", Vector2(817, y + 3), Vector2(77, 42), spend.bind(i), true, profile.points <= 0)
	action("Back", Vector2(57, 604), Vector2(156, 47), navigate("results" if returning_to_results else "map"))

func pause_screen() -> void:
	box(Rect2(411, 172, 458, 374), Color(0.11, 0.10, 0.09, 0.98), Color("926849"))
	label("Duel paused", Vector2(491, 206), 46, PAPER, true)
	action("Resume", Vector2(503, 294), Vector2(274, 48), navigate("fight"), true)
	action("Settings", Vector2(503, 353), Vector2(274, 48), func(): settings_back = "pause"; show_screen("settings"))
	action("Leave duel", Vector2(503, 412), Vector2(274, 48), navigate("map"))

func ending_screen() -> void:
	heading("CAMPAIGN COMPLETE", "The shadow lifts", "The Shadow Emperor has fallen. Ronin and Hard mode are unlocked.")
	action("Return to map", Vector2(58, 235), Vector2(219, 49), navigate("map"), true)
	action("Choose a fighter", Vector2(292, 235), Vector2(227, 49), navigate("select"))

func volume_changed(value: float, key: String) -> void:
	settings[key] = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index({"music": "Music", "sfx": "SFX", "voice": "Voice"}[key]), linear_to_db(maxf(0.0001, value)))
	persist(OPTIONS, settings)

func change_option(key: String) -> void:
	if key == "resolution":
		settings[key] = (int(settings[key]) + 1) % 4
	else:
		settings[key] = not settings[key]
	apply_settings()
	persist(OPTIONS, settings)
	show_screen("settings")

func capture_key(key: String) -> void:
	bind_action = key
	status.text = "Press a key for %s. An existing binding will swap." % key.capitalize()

func settings_screen() -> void:
	heading("SETTINGS", "Make it yours")
	box(Rect2(58, 163, 538, 410), Color("24201d"), Color("6a5340"))
	box(Rect2(614, 163, 596, 410), Color("24201d"), Color("6a5340"))
	label("Audio and display", Vector2(81, 181), 25, PAPER, true)
	for i in range(3):
		var key: String = ["music", "sfx", "voice"][i]
		label(["Music", "Sound effects", "Voice"][i], Vector2(84, 241 + i * 47), 17)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.01
		slider.value = settings[key]
		slider.position = Vector2(272, 247 + i * 47)
		slider.size = Vector2(285, 26)
		slider.value_changed.connect(volume_changed.bind(key))
		overlay.add_child(slider)
	action("Resolution   " + ["960 × 540", "1152 × 648", "1600 × 900", "1920 × 1080"][int(settings.resolution)], Vector2(84, 397), Vector2(474, 42), change_option.bind("resolution"))
	action("Fullscreen   " + ("On" if settings.fullscreen else "Off"), Vector2(84, 449), Vector2(229, 44), change_option.bind("fullscreen"))
	action("Screen shake   " + ("On" if settings.shake else "Off"), Vector2(327, 449), Vector2(231, 44), change_option.bind("shake"))
	label("Keyboard bindings", Vector2(640, 181), 25, PAPER, true)
	var i := 0
	for key: String in DEFAULT_KEYS:
		action("%s   ·   %s" % [key.capitalize(), key_name(key)], Vector2(640 + (i % 2) * 273, 232 + int(i / 2.0) * 53), Vector2(253, 43), capture_key.bind(key))
		i += 1
	status = label("Select an action to rebind its key.", Vector2(641, 511), 16, MUTED)
	action("Back", Vector2(58, 622), Vector2(155, 46), func(): bind_action = ""; show_screen(settings_back))

func _run_smoke() -> void:
	await get_tree().process_frame
	assert(screen == "title")
	for background in stage.backgrounds:
		assert(background != null)
	for fighter in stage.fighters:
		assert(fighter != null)
	for sprite in stage.poses.values():
		assert(sprite != null)
	for boss in stage.bosses:
		assert(boss != null)
	await capture_smoke("title")
	show_screen("select")
	new_campaign("Samurai")
	await capture_smoke("map")
	select_match(0)
	start_match()
	assert(battle.enemy.hp == 112 and battle.player.hp == 120)
	assert(InputMap.action_get_events("light").size() == 2)
	show_screen("pause")
	assert(screen == "pause")
	show_screen("fight")
	battle.player.x = 600
	battle.enemy.x = 688
	battle.player.request("light", 3)
	var original := battle.enemy.hp
	for i in range(10):
		battle.player.tick(1.0 / 60, 0, false, false, false, 3)
		battle.resolve_attack(battle.player, battle.enemy)
	assert(battle.enemy.hp < original and battle.best_combo == 1)
	battle.player.x = 490
	battle.enemy.x = 803
	battle.round_start = 0
	battle.banner = ""
	await capture_smoke("fight")
	battle.won = true
	finish_match()
	assert(profile.open == 1 and result.total > 300 and screen == "results")
	show_screen("skills")
	var available: int = profile.points
	if available > 0:
		spend(0)
		assert(profile.points == available - 1 and profile.skills[0] == 1)
	show_screen("settings")
	assert(is_instance_valid(status))
	for i in range(25):
		var duel := Battle.new()
		duel.setup(profile, i)
		assert(duel.difficulty == i + 1)
		duel.round_start = 0
		var controls := {"move": 0.0, "block": false, "crouch": false, "jump": false, "dodge": false, "special": false, "heavy": false, "light": false}
		for frame in range(1100):
			duel.step(1.0 / 60, controls)
			duel.sounds.clear()
	var timeout := Battle.new()
	timeout.setup(profile, 0)
	var idle := {"move": 0.0, "block": false, "crouch": false, "jump": false, "dodge": false, "special": false, "heavy": false, "light": false}
	for round_number in range(2):
		timeout.round_start = 0
		timeout.timer = 0.01
		timeout.enemy.hp = 1
		timeout.step(1.0 / 60, idle)
		assert(timeout.rounds[0] == round_number + 1)
		timeout.step(2, idle)
	assert(timeout.finished and timeout.won)
	var opening := Battle.new()
	opening.setup(Campaign.fresh("Samurai"), 0)
	for frame in range(4000):
		var distance := opening.enemy.x - opening.player.x
		idle.move = signf(distance) if absf(distance) > 93 else 0.0
		idle.light = frame % 4 == 0 and absf(distance) <= 103
		opening.step(1.0 / 60.0, idle)
		opening.sounds.clear()
		if opening.finished:
			break
	assert(opening.finished and opening.won and opening.rounds[0] == 2)
	assert(Campaign.BOSSES.size() == 25)
	assert(Campaign.needed(30) == 12600)
	match_number = 24
	start_match()
	battle.enemy.hp = battle.enemy.max_hp * 0.25
	battle.decision = 0
	battle.ai(1.0 / 60, 150, 5)
	assert(battle.phase == 3)
	battle.won = true
	finish_match()
	assert(profile.ended and profile.open == 25)
	show_screen("ending")
	toggle_hard()
	assert(profile.hard and profile.open == 0)
	toggle_hard()
	assert(not profile.hard and profile.open == 25)
	var path := "user://smoke-campaign.json"
	persist(path, profile)
	var restored := read_json(path)
	assert(restored.fighter == "Samurai" and restored.open == 25)
	DirAccess.remove_absolute(path)
	print("Smoke checks passed: screens, native input map, hit detection, a complete opening duel, scores and upgrades, campaign unlocks, save round-trip, all 25 AI profiles, and final-boss phases.")
	await quit_cleanly()

func capture_smoke(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if "--capture-smoke" not in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/ancient-%s.png" % name)
