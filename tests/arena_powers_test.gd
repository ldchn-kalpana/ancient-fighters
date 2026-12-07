extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Fighter = preload("res://scripts/fighter.gd")
const STEP := 1.0 / 60.0
const SPECIAL_PRESS := {"move": 0.0, "block": false, "crouch": false, "jump": false, "dodge": false, "special": true, "heavy": false, "light": false}

func _initialize() -> void:
	check_elements()
	check_animals()
	print("Arena power checks passed.")
	quit()

func check_elements() -> void:
	var classes := {"Samurai": "Fire", "Ronin": "Frost", "Ninja": "Lightning"}
	for style in classes:
		var duel := Battle.new()
		duel.setup(Campaign.fresh(style), 0)
		assert(duel.player.element == classes[style])
		assert(duel.player.element != duel.enemy.element)
		duel.enemy.x = duel.player.x + 200
		duel.round_start = 0
		duel.step(STEP, SPECIAL_PRESS)
		assert(duel.player.attack.is_empty())
		assert(duel.effects.back().text == "NEED %d MORE KI" % Fighter.SPECIAL_COST)
		duel.player.ki = Fighter.SPECIAL_COST
		duel.step(STEP, SPECIAL_PRESS)
		assert(duel.player.attack == "special")
		assert(duel.player.ki == 0)
		duel.player.clock = duel.player.startup
		duel.resolve_attack(duel.player, duel.enemy)
		duel.resolve_attack(duel.player, duel.enemy)
		assert(duel.projectiles.size() == 1)
		var old_hp := duel.enemy.hp
		duel.update_projectiles(STEP)
		assert(duel.enemy.hp == old_hp)
		for frame in range(38):
			duel.update_projectiles(STEP)
		assert(duel.enemy.hp < old_hp)
		assert((duel.enemy.freeze > 0) == (style == "Ronin"))
		duel.enemy.freeze = 0
		duel.enemy.stun = 0
		duel.enemy.ki = Fighter.SPECIAL_COST
		duel.decision = 0
		duel.ai(STEP, 200, 3)
		assert(duel.enemy.attack == "special" and duel.enemy.ki == 0)

func check_animals() -> void:
	var duel := Battle.new()
	duel.setup(Campaign.fresh("Samurai"), 0)
	duel.rng.seed = 42
	var targets := {}
	for attempt in range(24):
		duel.reset_round()
		duel.powers.next_animal = 0
		step_animal(duel)
		var animal := duel.powers.animal
		var target: Fighter = animal.target
		var other := duel.enemy if target == duel.player else duel.player
		targets[target] = true
		var source: Fighter = animal.source
		source.x = target.x - source.facing * 10
		step_animal(duel)
		assert(target.hp == target.max_hp)
		animal.warning = 0
		target.height = 80
		step_animal(duel)
		assert(target.hp == target.max_hp)
		target.height = 0
		source.x = target.x - source.facing * 10
		step_animal(duel)
		assert(target.hp < target.max_hp and other.hp == other.max_hp)
		assert(duel.powers.animal.is_empty())
	assert(targets.size() == 2)

func step_animal(duel: Battle) -> void:
	duel.powers.step(STEP, duel.rng, duel.player, duel.enemy, duel.hit, duel.effects)
