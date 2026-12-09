extends RefCounted

const Fighter = preload("res://scripts/fighter.gd")
const BALANCE = preload("res://data/arena_powers.json")

var animal: Dictionary = {}
var next_animal := 0.0
var animals_spawned := 0
var early_arena := false

func assign_elements(player: Fighter, enemy: Fighter, index: int) -> void:
	var data: Dictionary = BALANCE.data
	player.element = data.player_elements[player.style]
	var choices: Array = data.elements.keys()
	choices.erase(player.element)
	enemy.element = choices[index % choices.size()]

func enemy_range() -> float:
	return BALANCE.data.enemy_range

func warning_time(match_index: int) -> float:
	return BALANCE.data.special_warning_by_arena[int(match_index / 5.0)]

func boss_special_interval(match_index: int) -> float:
	return BALANCE.data.boss_special_intervals[int(match_index / 5.0)]

func cast(source: Fighter, target: Fighter, warning: float) -> Dictionary:
	var power: Dictionary = BALANCE.data.elements[source.element]
	var origin := source.x + source.facing * 54
	if power.speed == 0:
		origin = target.x
	var delay := maxf(warning, power.delay)
	return {
		"source": source, "x": origin, "y": power.height + (source.height if power.speed > 0 else 0),
		"vx": power.speed * source.facing, "life": power.life + delay, "delay": delay, "new_warning": delay > 0,
		"damage": power.damage, "trait": power.trait, "color": Color(power.color),
	}

func signature_lightning(source: Fighter, target: Fighter, height: float, damage: float, match_index: int, emperor: bool = false) -> Dictionary:
	var timing: Dictionary = BALANCE.data.signature_lightning
	var delay := warning_time(match_index)
	var active_life: float = timing.emperor_life if emperor else timing.life
	return {
		"source": source, "x": target.x, "y": height, "vx": 0.0,
		"life": delay + active_life, "delay": delay, "new_warning": true,
		"damage": damage, "trait": "lightning",
	}

func reset(rng: RandomNumberGenerator, match_index: int) -> void:
	animals_spawned = 0
	early_arena = match_index < int(BALANCE.data.animals.early_match_count)
	clear_animal(rng)

func clear_animal(rng: RandomNumberGenerator) -> void:
	animal.clear()
	var settings: Dictionary = BALANCE.data.animals
	next_animal = rng.randf_range(settings.min_interval, settings.max_interval)

func step(dt: float, rng: RandomNumberGenerator, player: Fighter, enemy: Fighter, hit: Callable, time_left: float, sounds: Array[String]) -> void:
	var settings: Dictionary = BALANCE.data.animals
	if animal.is_empty():
		var cap: int = settings.early_max_per_round if early_arena else settings.max_per_round
		if animals_spawned >= cap or time_left <= settings.spawn_cutoff:
			return
		next_animal -= dt
		if next_animal <= 0:
			spawn(rng, player if rng.randi_range(0, 1) == 0 else enemy)
			sounds.append("animal_appear")
		return
	if animal.warning > 0:
		var growl_time: float = settings.warning * 0.5
		var previous_warning: float = animal.warning
		animal.warning -= dt
		if previous_warning > growl_time and animal.warning <= growl_time:
			sounds.append("animal_warning_growl")
		if animal.warning <= 0:
			sounds.append("animal_charge")
		return
	var source: Fighter = animal.source
	var target: Fighter = animal.target
	source.x += animal.species.speed * source.facing * dt
	animal.life -= dt
	if absf(source.x - target.x) < settings.reach and target.height < settings.height_limit and target.dash <= 0 and target.knockdown <= 0.18:
		hit.call(source, target, target.max_hp * animal.species.damage_fraction, false, "animal")
		sounds.append("animal_leave")
		clear_animal(rng)
	elif animal.life <= 0 or source.x < -32 or source.x > 1312:
		sounds.append("animal_leave")
		clear_animal(rng)

func spawn(rng: RandomNumberGenerator, target: Fighter) -> void:
	var settings: Dictionary = BALANCE.data.animals
	var species_index := 0 if early_arena else rng.randi_range(0, settings.species.size() - 1)
	var species: Dictionary = settings.species[species_index]
	animals_spawned += 1
	var source := Fighter.new()
	source.facing = 1.0 if rng.randi_range(0, 1) == 0 else -1.0
	source.x = 28.0 if source.facing > 0 else 1252.0
	animal = {"species": species, "source": source, "target": target, "warning": settings.warning, "life": settings.charge_time}

func element_color(element: String) -> Color:
	return Color(BALANCE.data.elements[element].color)
