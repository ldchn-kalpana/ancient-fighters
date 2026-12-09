extends Node2D

const ArenaEffects = preload("res://scripts/arena_effects.gd")

const Campaign = preload("res://scripts/campaign.gd")
const Battle = preload("res://scripts/battle.gd")
const Fighter = preload("res://scripts/fighter.gd")
const STAGES = ["bamboo", "shrine", "village", "castle", "palace"]
const PAPER = Color("f3e6ce")
const GOLD = Color("deba79")
const INK = Color("181613")
const POSES = ["stride", "jump", "guard", "thrust", "windup", "swing"]
var serif: Font
var sans: Font
var region := 0
var mode := "title"
var battle: Battle
var jolt := Vector2.ZERO
var clock := 0.0
var fighters: Array[Texture2D] = []
var backgrounds: Array[Texture2D] = []
var bosses: Array[Texture2D] = []
var poses: Dictionary = {}
var dust: Array[Vector3] = []

func _ready() -> void:
	sans = ThemeDB.fallback_font
	for path in STAGES:
		backgrounds.append(texture("res://assets/%s.webp" % path))
	for path in ["samurai", "ninja", "ronin"]:
		fighters.append(texture("res://assets/%s.png" % path))
		for pose in POSES:
			poses[path + "-" + pose] = texture("res://assets/poses/%s-%s.png" % [path, pose])
	for i in range(Campaign.BOSSES.size()):
		bosses.append(texture("res://assets/bosses/%02d.png" % (i + 1)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 46891
	for i in range(84):
		dust.append(Vector3(rng.randf_range(0, 1280), rng.randf_range(0, 720), rng.randf_range(0.15, 1.0)))

func texture(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func portrait(style: String) -> Texture2D:
	var variants := {"Samurai": 0, "Ninja": 1, "Ronin": 2}
	return fighters[variants.get(style, 0)] if not fighters.is_empty() else null

func boss_portrait(index: int) -> Texture2D:
	return bosses[index]

func _process(dt: float) -> void:
	if mode != "pause":
		clock += dt
	queue_redraw()

func _draw() -> void:
	var active := mode in ["fight", "pause"]
	var accent := Color(Campaign.COLORS[region])
	draw_rect(Rect2(0, 0, 1280, 720), Color("29241e"))
	var backdrop := backgrounds[region] if backgrounds[region] != null else backgrounds[0]
	if backdrop != null:
		cover(backdrop, jolt * 0.4)
	else:
		draw_circle(Vector2(900, 310), 175, accent)
		for i in range(24):
			var x := float(i * 73 % 1300)
			draw_line(Vector2(x, 0), Vector2(x - 85, 705), accent.darkened(0.45), 8)
	for i in range(dust.size()):
		var point := dust[i]
		var speed := 6.0 + point.z * 17.0
		var direction := -1.0 if region == 2 else 1.0
		var at := Vector2(fposmod(point.x + clock * speed, 1280), fposmod(point.y + direction * clock * speed, 720)) + jolt * (0.55 + point.z)
		var color := Color("f5d69b")
		if region == 2:
			color = Color("fb8d47")
		elif region == 3:
			color = Color("e8f0ff")
		color.a = 0.18 + point.z * 0.34
		draw_circle(at, 1 + point.z * (2.8 if region == 3 else 1.4), color, true, -1, true)
	if active and battle != null:
		draw_ground()
		for shot in battle.projectiles:
			ArenaEffects.draw_shot(self, shot)
		if not battle.powers.animal.is_empty():
			ArenaEffects.draw_animal(self, battle.powers.animal)
		draw_fighter(battle.player, true)
		draw_fighter(battle.enemy, false)
		var animal: Dictionary = battle.powers.animal
		if not animal.is_empty() and animal.warning > 0 and battle.between <= 0 and not battle.finished:
			ArenaEffects.draw_animal_target(self, animal)
			var target_name := "YOU" if animal.target == battle.player else "BOSS"
			centered("%s -> %s" % [animal.species.name, target_name], Vector2(640, 225) + jolt, 18, sans, Color(animal.species.color))
		for effect in battle.effects:
			draw_effect(effect)
		draw_hud()
		if mode == "pause":
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.04, 0.03, 0.62))
	else:
		draw_shade()
		if mode == "title":
			draw_rect(Rect2(43, 54, 2, 612), Color(0.9, 0.73, 0.47, 0.65))
			draw_rect(Rect2(1195, 53, 29, 43), Color("a84132"))
			draw_rect(Rect2(1201, 59, 17, 31), Color("d8ad7a"), false, 1)
			draw_line(Vector2(1208, 64), Vector2(1208, 87), Color("d8ad7a"), 1)

func cover(backdrop: Texture2D, offset: Vector2) -> void:
	var size := backdrop.get_size()
	var scale_factor := maxf(1300 / size.x, 740 / size.y)
	var extent := size * scale_factor
	draw_texture_rect(backdrop, Rect2((Vector2(1280, 720) - extent) / 2.0 + offset, extent), false, Color("ded4c7"))

func draw_shade() -> void:
	var colors := PackedColorArray([Color(0.06, 0.05, 0.04, 0.97), Color(0.07, 0.06, 0.05, 0.12), Color(0.07, 0.06, 0.05, 0.12), Color(0.06, 0.05, 0.04, 0.97)])
	if mode != "title":
		colors = PackedColorArray([Color(0.07, 0.06, 0.05, 0.97), Color(0.07, 0.06, 0.05, 0.80), Color(0.07, 0.06, 0.05, 0.34), Color(0.07, 0.06, 0.05, 0.77)])
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), colors)
	draw_rect(Rect2(0, 693, 1280, 27), Color(0.08, 0.06, 0.05, 0.63))

func draw_ground() -> void:
	var at := jolt
	draw_polygon(PackedVector2Array([Vector2(0, 565) + at, Vector2(1280, 565) + at, Vector2(1280, 723), Vector2(0, 723)]), PackedColorArray([Color.TRANSPARENT, Color.TRANSPARENT, Color(0.10, 0.08, 0.065, 0.88), Color(0.10, 0.08, 0.065, 0.88)]))
	for i in range(13):
		var y := 621.0 + i * 7
		var x := float((i * 329 + 59) % 1210)
		draw_line(Vector2(x, y) + at, Vector2(x + 26 + i * 2, y - 2) + at, Color(0.87, 0.73, 0.54, 0.12), 1.0, true)

func player_pose(fighter: Fighter, at: float) -> String:
	if fighter.hp <= 0 or fighter.knockdown > 0:
		return "guard"
	if not fighter.attack.is_empty():
		if fighter.clock < fighter.startup:
			return "windup" if fighter.attack != "light" or fighter.chain == 2 else ""
		if fighter.clock < fighter.startup + fighter.active + 0.11:
			return "thrust" if fighter.attack == "light" and fighter.chain % 2 == 1 else "swing"
		return ""
	if fighter.block or fighter.crouch:
		return "guard"
	if fighter.height > 5:
		return "jump"
	if fighter.dash > 0:
		return "swing"
	if fighter.moving and sin(at * 15.0) > -0.18:
		return "stride"
	if battle.banner == "ROUND WON":
		return "windup"
	return ""

func draw_fighter(fighter: Fighter, human: bool) -> void:
	var ground := Vector2(fighter.x, 622) + jolt
	var feet := ground - Vector2(0, fighter.height)
	var t := floorf(clock * 18) / 18
	var offset := sin(t * (18 if fighter.moving else 4.4)) * (5 if fighter.moving else 2)
	var twist := 0.0
	var height_scale := 1.0
	if fighter.crouch:
		height_scale = 0.79
	if fighter.height > 0:
		twist = 0.10
	if fighter.dash > 0:
		twist = 0.23
	if fighter.stun > 0:
		twist = -0.16
	if fighter.block:
		twist = -0.10
	if fighter.knockdown > 0:
		twist = -minf(1.23, fighter.knockdown * 3.75)
		height_scale = 1.0 - minf(0.2, fighter.knockdown * 0.5)
	if fighter.hp <= 0:
		twist = -1.35
		height_scale = 0.81
	elif battle.between > 0 and ((human and battle.banner == "ROUND WON") or (not human and battle.banner == "ROUND LOST")):
		offset = -5
		height_scale = 1.04
	var pose := 0.0
	if not fighter.attack.is_empty():
		pose = clampf((fighter.clock - fighter.startup) * 14, -1.0, 1.0)
		twist = pose * (0.20 if fighter.attack == "light" else 0.32)
	var shadow := PackedVector2Array()
	for i in range(24):
		var a := float(i) * TAU / 24
		shadow.append(ground + Vector2(cos(a) * (70 - fighter.height * 0.18), sin(a) * 11))
	draw_colored_polygon(shadow, Color(0.10, 0.07, 0.05, 0.52))
	var sprite := portrait(fighter.style) if human else boss_portrait(battle.index)
	var shape := player_pose(fighter, t) if human else ""
	if not shape.is_empty():
		var alternate: Texture2D = poses.get(fighter.style.to_lower() + "-" + shape)
		if alternate != null:
			sprite = alternate
			twist *= 0.42
			if shape == "guard":
				height_scale = 0.71
			elif shape == "jump":
				height_scale = 0.82
			elif shape == "thrust" or shape == "swing":
				height_scale *= 0.82
			elif shape == "windup":
				height_scale *= 1.07
	if fighter.hp <= 0:
		twist = -1.25
	elif fighter.knockdown > 0:
		twist = -minf(1.04, fighter.knockdown * 3.2)
	if sprite != null:
		var size := sprite.get_size()
		var long_side := 189.0 + (31.0 if not human and battle.index % 5 == 4 else 0.0)
		var extent := size * (long_side / size.y)
		var modulate_color := Color.WHITE
		if fighter.freeze > 0:
			modulate_color = Color("b0dcff")
		elif fighter.poison > 0:
			modulate_color = Color("b6da9b")
		if fighter.dash > 0:
			modulate_color.a = 0.28 if fighter.trait_id == "vanish" else 0.58
		draw_set_transform(feet + Vector2(pose * 17 * fighter.facing, offset), twist * fighter.facing, Vector2(fighter.facing, height_scale))
		var anchor := 0.42
		if shape in ["thrust", "swing"]:
			anchor = 0.38
		draw_texture_rect(sprite, Rect2(-extent.x * anchor, -extent.y, extent.x, extent.y), false, modulate_color)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_set_transform(feet + Vector2(0, offset), twist * fighter.facing, Vector2(fighter.facing, height_scale))
		draw_line(Vector2(-18, -58), Vector2(-42, -3), INK, 23, true)
		draw_line(Vector2(12, -60), Vector2(38, -3), INK, 23, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-40, -143), Vector2(33, -151), Vector2(30, -72), Vector2(-29, -57)]), fighter.tint)
		draw_circle(Vector2(2, -169), 25, INK, true, -1, true)
		draw_line(Vector2(21, -122), Vector2(64 + pose * 25, -108), fighter.tint.darkened(0.25), 16, true)
		draw_line(Vector2(60, -108), Vector2(118, -145 - pose * 49), PAPER, 4, true)
		draw_set_transform(Vector2.ZERO)
	if fighter.counter > 0:
		draw_arc(feet + Vector2(0, -151), 32, 0, TAU, 24, Color(0.99, 0.79, 0.35, 0.68), 2, true)
	if fighter.block:
		draw_arc(feet + Vector2(0, -90), 70, -1.1 if fighter.facing > 0 else 2.05, 1.1 if fighter.facing > 0 else 4.24, 24, Color(0.72, 0.93, 0.86, 0.77), 3, true)
	if not fighter.attack.is_empty() and fighter.clock >= fighter.startup and fighter.clock <= fighter.startup + fighter.active:
		var alpha := clampf(1 - (fighter.clock - fighter.startup) / fighter.active, 0.0, 1.0)
		var slash := Color(1, 0.91, 0.65, alpha * 0.92)
		var center := feet + Vector2(28 * fighter.facing, -108)
		var radius := 88.0 if fighter.attack == "light" else 133.0
		var direction := 0.0 if fighter.facing > 0 else PI
		draw_arc(center, radius, direction - 0.73, direction + 0.57, 28, slash, 6 if fighter.attack == "light" else 11, true)

func draw_effect(effect: Dictionary) -> void:
	var color: Color = effect.color
	var life: float = effect.life
	var at := Vector2(effect.x, effect.y) + jolt
	color.a = clampf(life * 5, 0, 1)
	if not effect.text.is_empty():
		centered(effect.text, at + Vector2(0, -34 - (0.42 - life) * 32), 15, sans, color)
	for i in range(9):
		var angle := float(i) * TAU / 9
		var ray := Vector2.from_angle(angle)
		draw_line(at + ray * (15 + (0.4 - life) * 45), at + ray * (25 + (0.4 - life) * 85), color, 2.5, true)

func bar(at: Vector2, width: float, value: float, color: Color, flip: bool, h: float) -> void:
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(width + 4, h + 4)), Color("30251e"))
	draw_rect(Rect2(at, Vector2(width, h)), Color("514039"))
	var filled := width * clampf(value, 0, 1)
	if filled > 0:
		draw_rect(Rect2(at + Vector2(width - filled if flip else 0.0, 0), Vector2(filled, h)), color)
		draw_line(at + Vector2(width - filled if flip else 0.0, 2), at + Vector2(width if flip else filled, 2), color.lightened(0.32), 1, true)

func centered(value: String, at: Vector2, size: int, font: Font, color: Color) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, at - Vector2(width / 2.0, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func draw_hud() -> void:
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 155), Vector2(0, 155)]), PackedColorArray([Color(0.09, 0.07, 0.05, 0.95), Color(0.09, 0.07, 0.05, 0.95), Color.TRANSPARENT, Color.TRANSPARENT]))
	var boss_name: String = Campaign.BOSSES[battle.index][0]
	draw_string(serif, Vector2(52, 43), battle.player.style, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, PAPER)
	var name_width := serif.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(serif, Vector2(1228 - name_width, 43), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, PAPER)
	bar(Vector2(52, 56), 491, battle.player.hp / battle.player.max_hp, Color("ab543a"), false, 18)
	bar(Vector2(737, 56), 491, battle.enemy.hp / battle.enemy.max_hp, Color("ab543a"), true, 18)
	bar(Vector2(52, 83), 294, battle.player.ki / battle.player.max_ki, Color("71aeb1"), false, 7)
	bar(Vector2(934, 83), 294, battle.enemy.ki / battle.enemy.max_ki, Color("71aeb1"), true, 7)
	bar(Vector2(52, 99), 171, battle.player.stamina / 100.0, Color("c7a371"), false, 3)
	bar(Vector2(1057, 99), 171, battle.enemy.stamina / 100.0, Color("c7a371"), true, 3)
	var ki := floori(battle.player.ki)
	var ki_ready := battle.player.can_use_special()
	var special_status := "%d Ki · Special ready" % ki if ki_ready else "%d / %d Ki for special" % [ki, Fighter.SPECIAL_COST]
	if battle.player.special_cooldown > 0 and not ki_ready:
		special_status = "%d Ki · Special in %.1f s" % [ki, battle.player.special_cooldown]
	var ki_marker := 52 + 294 * Fighter.SPECIAL_COST / battle.player.max_ki
	draw_line(Vector2(ki_marker, 81), Vector2(ki_marker, 92), PAPER, 2)
	draw_string(sans, Vector2(52, 142), special_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GOLD if ki_ready else PAPER)
	var left: String = battle.player.element
	var right: String = battle.enemy.element
	draw_string(sans, Vector2(52, 121), left, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, battle.powers.element_color(left))
	var right_width := sans.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(sans, Vector2(1228 - right_width, 121), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, battle.powers.element_color(right))
	centered("%02d" % ceili(battle.timer), Vector2(640, 72), 48, serif, PAPER)
	for i in range(2):
		draw_circle(Vector2(530 - 18 * i, 90), 5, GOLD if battle.rounds[0] > i else Color("66574c"))
		draw_circle(Vector2(750 + 18 * i, 90), 5, GOLD if battle.rounds[1] > i else Color("66574c"))
	if battle.player.combo > 1:
		draw_string(serif, Vector2(54, 190), "%d HIT COMBO" % battle.player.combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, GOLD)
	if battle.phase > 1:
		centered("PHASE %d" % battle.phase, Vector2(640, 106), 15, sans, GOLD)
	if not battle.banner.is_empty():
		draw_rect(Rect2(0, 295, 1280, 113), Color(0.09, 0.07, 0.05, 0.80))
		centered(battle.banner, Vector2(641, 365), 49, serif, PAPER)
