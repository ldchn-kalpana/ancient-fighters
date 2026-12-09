extends RefCounted

static func draw_shot(stage: Node2D, shot: Dictionary) -> void:
	var at: Vector2 = Vector2(shot.x, 622 - shot.y) + stage.jolt
	var color := Color("ecab68")
	if shot.trait in ["freeze", "wall", "lightning"]:
		color = Color("a4e0fa")
	elif shot.trait in ["trap", "emperor"]:
		color = Color("e3a8e5")
	color = shot.get("color", color)
	if shot.delay > 0:
		stage.draw_arc(Vector2(at.x, 617), 34, 0, TAU, 28, color, 2, true)
	elif shot.trait == "lightning":
		stage.draw_polyline(PackedVector2Array([at + Vector2(-31, -290), at + Vector2(11, -179), at + Vector2(-16, -112), at]), color, 8, true)
	elif shot.trait == "trap":
		var clone: Texture2D = stage.boss_portrait(21)
		if clone != null:
			stage.draw_texture_rect(clone, Rect2(at.x - 52, at.y - 95, 104, 132), false, Color(0.72, 0.56, 1.0, 0.46))
		stage.draw_arc(Vector2(at.x, 618), 28, 0, TAU, 22, color, 4, true)
	elif shot.trait == "wall":
		stage.draw_colored_polygon(PackedVector2Array([at + Vector2(-32, 56), at + Vector2(-20, -45), at + Vector2(7, -90), at + Vector2(28, -18), at + Vector2(38, 56)]), color)
	else:
		stage.draw_circle(at, 13 + sin(stage.clock * 30) * 3, color, true, -1, true)
		stage.draw_line(at, at - Vector2(signf(shot.vx) * 38, 0), color, 5, true)

static func draw_animal(stage: Node2D, animal: Dictionary) -> void:
	var at: Vector2 = Vector2(animal.source.x, 605) + stage.jolt
	var face: float = animal.source.facing
	var color := Color(animal.species.color)
	var fox: bool = animal.species.name == "Ghost Fox"
	if animal.warning > 0:
		stage.draw_arc(at, 22 + sin(stage.clock * 25) * 4, 0, TAU, 24, color, 2, true)
	var stride := sin(stage.clock * 26) * 9 if animal.warning <= 0 else 0.0
	for side in [-1.0, 1.0]:
		var leg: Vector2 = at + Vector2(side * 12, 5)
		stage.draw_line(leg, leg + Vector2(side * stride, 13), color.darkened(0.22), 5, true)
	var tail := at - Vector2(face * 15, 0)
	stage.draw_line(tail, tail + Vector2(-face * (23 if fox else 13), -13), color, 8 if fox else 3, true)
	var body := Rect2(at - Vector2(22, 12), Vector2(44, 23))
	stage.draw_rect(body, color.darkened(0.25))
	var head := at + Vector2(face * 21, -7)
	stage.draw_circle(head, 11, color, true, -1, true)
	var ear := head + Vector2(-face * 5, -8)
	stage.draw_colored_polygon(PackedVector2Array([ear + Vector2(-6, 4), ear + Vector2(-face * 4, -13 if fox else -7), ear + Vector2(7, 4)]), color)
	stage.draw_circle(head + Vector2(face * 4, -2), 2, Color("302541"))
	if not fox:
		var tusk := head + Vector2(face * 8, 5)
		stage.draw_line(tusk, tusk + Vector2(face * 8, -6), Color("fff3c7"), 3, true)

static func draw_animal_target(stage: Node2D, animal: Dictionary) -> void:
	var at: Vector2 = Vector2(animal.target.x, 374.0 - animal.target.height) + stage.jolt
	var arrow := PackedVector2Array([at + Vector2(-12, -14), at + Vector2(12, -14), at])
	stage.draw_colored_polygon(arrow, Color(animal.species.color))
	stage.draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), Color("302541"), 2, true)
