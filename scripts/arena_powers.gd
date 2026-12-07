extends RefCounted

const Fighter = preload("res://scripts/fighter.gd")
const BALANCE = preload("res://data/arena_powers.json")

var animal: Dictionary = {}
var next_animal := 0.0

func assign_elements(player: Fighter, enemy: Fighter, index: int) -> void:
	var data: Dictionary = BALANCE.data
	player.element = data.player_elements[player.style]
	var choices: Array = data.elements.keys()
	choices.erase(player.element)
	enemy.element = choices[index % choices.size()]

func enemy_range() -> float:
	return BALANCE.data.enemy_range

func cast(source: Fighter, target: Fighter) -> Dictionary:
	var power: Dictionary = BALANCE.data.elements[source.element]
	var origin := source.x + source.facing * 54
	if power.speed == 0:
		origin = target.x
	return {
		"source": source, "x": origin, "y": power.height + (source.height if power.speed > 0 else 0),
		"vx": power.speed * source.facing, "life": power.life, "delay": power.delay,
		"damage": power.damage, "trait": power.trait, "color": Color(power.color),
	}

func reset(rng: RandomNumberGenerator) -> void:
	animal.clear()
	var settings: Dictionary = BALANCE.data.animals
	next_animal = rng.randf_range(settings.min_interval, settings.max_interval)

func step(dt: float, rng: RandomNumberGenerator, player: Fighter, enemy: Fighter, hit: Callable, effects: Array[Dictionary]) -> void:
	var settings: Dictionary = BALANCE.data.animals
	if animal.is_empty():
		next_animal -= dt
		if next_animal <= 0:
			spawn(rng, player if rng.randi_range(0, 1) == 0 else enemy, effects)
		return
	if animal.warning > 0:
		animal.warning -= dt
		return
	var source: Fighter = animal.source
	var target: Fighter = animal.target
	source.x += animal.species.speed * source.facing * dt
	animal.life -= dt
	if absf(source.x - target.x) < settings.reach and target.height < settings.height_limit and target.dash <= 0 and target.knockdown <= 0.18:
		hit.call(source, target, animal.species.damage, false, "")
		reset(rng)
	elif animal.life <= 0 or source.x < -32 or source.x > 1312:
		reset(rng)

func spawn(rng: RandomNumberGenerator, target: Fighter, effects: Array[Dictionary]) -> void:
	var settings: Dictionary = BALANCE.data.animals
	var species: Dictionary = settings.species[rng.randi_range(0, settings.species.size() - 1)]
	var source := Fighter.new()
	source.facing = 1.0 if rng.randi_range(0, 1) == 0 else -1.0
	source.x = 28.0 if source.facing > 0 else 1252.0
	animal = {"species": species, "source": source, "target": target, "warning": settings.warning, "life": settings.charge_time}
	effects.append({"x": 640.0, "y": 225.0, "life": settings.warning, "color": Color(species.color), "text": "%s incoming!" % species.name})

func element_color(element: String) -> Color:
	return Color(BALANCE.data.elements[element].color)
