extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const Campaign = preload("res://scripts/campaign.gd")
const STEP := 1.0 / 60.0
const FIGHTS_PER_BOSS := 200
const SAMPLE_BOSSES := [0, 7, 10, 14, 16, 24]
const FIRST_SEED := 74100
const FRAME_LIMIT := 60 * 600

func _initialize() -> void:
	print("Ancient Fighters balance simulation | %d fights per boss | first seed %d" % [FIGHTS_PER_BOSS, FIRST_SEED])
	print("Normal Samurai | 2,000 prior XP per earlier boss, skills spread evenly | fight timer excludes round transitions")
	print("Specials count accepted casts by each fighter. Animal hits count both fighters.")
	print("Boss | Win % | Avg fight (s) | Animal hits/fight | Player specials/fight | Boss specials/fight | Unfinished")
	var unfinished := 0
	for match_index in SAMPLE_BOSSES:
		unfinished += run_sample(match_index)
	quit(1 if unfinished > 0 else 0)

func run_sample(match_index: int) -> int:
	var wins := 0
	var elapsed := 0.0
	var animal_hits := 0
	var player_specials := 0
	var boss_specials := 0
	var unfinished := 0
	for fight in range(FIGHTS_PER_BOSS):
		var trial := simulate_fight(match_index, FIRST_SEED + fight)
		if trial.won:
			wins += 1
		if not trial.finished:
			unfinished += 1
		elapsed += trial.elapsed
		animal_hits += trial.animal_hits
		player_specials += trial.player_specials
		boss_specials += trial.boss_specials
	var count := float(FIGHTS_PER_BOSS)
	print("%d-%d %s | %.1f | %.1f | %.2f | %.2f | %.2f | %d" % [
		int(match_index / 5.0) + 1, match_index % 5 + 1, Campaign.BOSSES[match_index][0],
		100 * wins / count, elapsed / count, animal_hits / count, player_specials / count, boss_specials / count, unfinished,
	])
	return unfinished

func simulate_fight(match_index: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var duel := Battle.new()
	duel.rng.seed = seed_value + 10_000
	duel.setup(sample_profile(match_index), match_index)
	var controls := {
		"move": 0.0, "block": false, "crouch": false, "jump": false,
		"dodge": false, "special": false, "heavy": false, "light": false,
	}
	var decision_frames := 0
	var player_specials := 0
	var boss_specials := 0
	for frame in range(FRAME_LIMIT):
		var distance := absf(duel.enemy.x - duel.player.x)
		decision_frames -= 1
		var deciding := decision_frames <= 0
		if deciding:
			decision_frames = rng.randi_range(21, 43)
			controls.block = rng.randf() < 0.5
		controls.move = signf(duel.enemy.x - duel.player.x) if distance > 100 else 0.0
		controls.dodge = should_dodge_animal(duel)
		if controls.dodge:
			controls.move = signf(duel.powers.animal.source.x - duel.player.x)
		controls.special = distance < 250 and duel.player.can_use_special()
		controls.heavy = not controls.special and distance < 111 and frame % 12 == 0 and rng.randf() < 0.45
		controls.light = not controls.special and not controls.heavy and distance < 101 and frame % 6 == 0
		var player_cooldown := duel.player.special_cooldown
		var boss_cooldown := duel.enemy.special_cooldown
		duel.step(STEP, controls)
		if duel.player.special_cooldown > player_cooldown:
			player_specials += 1
		if duel.enemy.special_cooldown > boss_cooldown:
			boss_specials += 1
		duel.sounds.clear()
		if duel.finished:
			break
	return {
		"won": duel.won, "finished": duel.finished, "elapsed": duel.elapsed,
		"animal_hits": duel.animal_hits, "player_specials": player_specials, "boss_specials": boss_specials,
	}

func sample_profile(match_index: int) -> Dictionary:
	var profile := Campaign.fresh("Samurai")
	# Use the same fixed prior score and round-robin skill allocation for every seed.
	Campaign.earn(profile, match_index * 2000)
	for point in range(profile.points):
		profile.skills[point % Campaign.SKILLS.size()] += 1
	profile.points = 0
	return profile

func should_dodge_animal(duel: Battle) -> bool:
	var animal := duel.powers.animal
	if animal.is_empty() or animal.target != duel.player or duel.player.dodge_cd > 0:
		return false
	var offset: float = (duel.player.x - animal.source.x) * animal.source.facing
	# React to the warning at close range, when the dash will overlap the charge.
	return offset >= 0 and offset <= 100 and animal.warning <= STEP
