extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Fighter = preload("res://scripts/fighter.gd")
const STEP := 1.0 / 60.0
const IDLE := {"move": 0.0, "block": false, "crouch": false, "jump": false, "dodge": false, "special": false, "heavy": false, "light": false}

var failures := 0

func _initialize() -> void:
	check_attack_inputs()
	check_tied_timeout()
	check_campaign_progression()
	check_elements()
	check_freeze_immunity()
	check_elemental_warnings()
	check_special_cooldowns()
	check_animals()
	check_animal_limits()
	check_animal_damage()
	if failures > 0:
		printerr("%d arena check(s) failed." % failures)
		quit(1)
	else:
		print("Arena power checks passed.")
		quit(0)

func check_elements() -> void:
	var special_press := IDLE.merged({"special": true}, true)
	var classes := {"Samurai": "Fire", "Ronin": "Frost", "Ninja": "Lightning"}
	for style in classes:
		var duel := Battle.new()
		duel.setup(Campaign.fresh(style), 0)
		expect(duel.player.element == classes[style], "Correct player element" + " (%s)" % style)
		expect(duel.player.element != duel.enemy.element, "Boss uses a different element" + " (%s)" % style)
		duel.enemy.x = duel.player.x + 200
		duel.round_start = 0
		duel.step(STEP, special_press)
		expect(duel.player.attack.is_empty(), "Low Ki prevents a special" + " (%s)" % style)
		expect(not duel.effects.is_empty() and duel.effects.back().text == "NEED %d MORE KI" % Fighter.SPECIAL_COST, "Low Ki displays the warning")
		duel.player.ki = Fighter.SPECIAL_COST
		duel.step(STEP, special_press)
		expect(duel.player.attack == "special", "Enough Ki allows the special" + " (%s)" % style)
		expect(duel.player.ki == 0, "Player special spends 40 Ki" + " (%s)" % style)
		duel.player.clock = duel.player.startup
		duel.resolve_attack(duel.player, duel.enemy)
		duel.resolve_attack(duel.player, duel.enemy)
		expect(duel.projectiles.size() == 1, "Special creates one projectile" + " (%s)" % style)
		var old_hp := duel.enemy.hp
		duel.update_projectiles(STEP)
		expect(duel.enemy.hp == old_hp, "Special does not damage the boss immediately" + " (%s)" % style)
		for frame in range(60):
			duel.update_projectiles(STEP)
		expect(duel.enemy.hp < old_hp, "Special damages the boss" + " (%s)" % style)
		expect((duel.enemy.freeze > 0) == (style == "Ronin"), "Only Frost freezes the boss" + " (%s)" % style)
		duel.enemy.freeze = 0
		duel.enemy.stun = 0
		duel.enemy.ki = Fighter.SPECIAL_COST
		duel.decision = 0
		duel.ai(STEP, 200, 3)
		expect(duel.enemy.attack == "special" and duel.enemy.ki == 0, "Boss can cast a special for 40 Ki" + " (%s)" % style)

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
		expect(not animal.is_empty(), "Animal encounter starts when its timer elapses")
		if animal.is_empty():
			continue
		var target: Fighter = animal.target
		var other := duel.enemy if target == duel.player else duel.player
		targets[target] = true
		var source: Fighter = animal.source
		source.x = target.x - source.facing * 10
		step_animal(duel)
		expect(target.hp == target.max_hp, "Animal warning deals no damage")
		animal.warning = 0
		target.height = 80
		step_animal(duel)
		expect(target.hp == target.max_hp, "Jumping avoids animal damage")
		target.height = 0
		target.dash = 0.2
		source.x = target.x - source.facing * 10
		step_animal(duel)
		expect(target.hp == target.max_hp, "Dodging avoids animal damage")
		target.dash = 0
		source.x = target.x - source.facing * 10
		step_animal(duel)
		expect(target.hp < target.max_hp and other.hp == other.max_hp, "Charge damages only the targeted fighter")
		expect(duel.powers.animal.is_empty(), "Animal leaves after hitting")
	expect(targets.size() == 2, "Either fighter can be targeted")

func step_animal(duel: Battle) -> void:
	duel.powers.step(STEP, duel.rng, duel.player, duel.enemy, duel.hit, duel.timer, duel.sounds)

func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func check_animal_limits() -> void:
	var duel := Battle.new()
	duel.rng.seed = 42
	for match_index in [0, 9, 10, 24]:
		duel.setup(Campaign.fresh("Samurai"), match_index)
		for round_number in range(2):
			duel.reset_round()
			var cap := 2 if match_index <= 9 else 3
			for encounter in range(cap):
				duel.powers.next_animal = 0
				step_animal(duel)
				var animal := duel.powers.animal
				expect(not animal.is_empty(), "Round %d allows encounter %d at match %d" % [round_number, encounter + 1, match_index])
				if animal.is_empty():
					break
				if match_index <= 9:
					expect(animal.species.name == "Ghost Fox", "Early arenas only spawn Ghost Foxes")
				animal.warning = 0
				animal.life = 0
				step_animal(duel)
				expect(duel.powers.next_animal >= 9, "At least nine seconds between encounters")
			duel.powers.next_animal = 0
			step_animal(duel)
			expect(duel.powers.animal.is_empty(), "Encounter cap holds after a charge expires")
	duel.reset_round()
	duel.powers.next_animal = 0
	duel.timer = 10.0
	step_animal(duel)
	expect(duel.powers.animal.is_empty(), "No encounter starts with ten seconds remaining")
	duel.timer = 10.1
	step_animal(duel)
	expect(not duel.powers.animal.is_empty(), "Encounters can start before the cutoff")

func check_animal_damage() -> void:
	var duel := Battle.new()
	duel.setup(Campaign.fresh("Samurai"), 0)
	var target := duel.player
	target.max_hp = 200.0
	target.hp = target.max_hp
	charge_from_behind(duel)
	var unguarded_damage := target.max_hp - target.hp
	expect(is_equal_approx(unguarded_damage, 16.0), "Fox deals 8% of target max HP")
	expect(duel.hurt, "Animal damage marks the player as hurt")
	target.hp = target.max_hp
	target.block = true
	charge_from_behind(duel)
	expect(is_equal_approx(target.max_hp - target.hp, unguarded_damage * (1 - target.guard)), "Rear animal charge respects guard")
	duel.reset_round()
	target.hp = 3.0
	charge_from_behind(duel)
	expect(target.hp == 1.0, "Animal damage cannot kill")
	charge_from_behind(duel)
	expect(target.hp == 1.0, "A charge at one HP leaves the fighter alive")
	expect(duel.animal_hits == 4, "Animal hits include guarded hits and accumulate across rounds")

func charge_from_behind(duel: Battle) -> void:
	var target := duel.player
	duel.powers.spawn(duel.rng, target)
	var source: Fighter = duel.powers.animal.source
	source.facing = target.facing
	source.x = target.x - target.facing * 20
	duel.powers.animal.warning = 0
	step_animal(duel)

func check_freeze_immunity() -> void:
	var duel := Battle.new()
	duel.setup(Campaign.fresh("Samurai"), 0)
	var target := duel.player
	duel.hit(duel.enemy, target, 1, false, "freeze")
	expect(target.freeze > 0, "Frost freezes a vulnerable fighter")
	for frame in range(60):
		if target.freeze <= STEP:
			break
		target.tick(STEP, 0, false, false, false, 3)
	var remaining := target.freeze
	duel.hit(duel.enemy, target, 1, false, "freeze")
	expect(target.freeze == remaining, "Frost does not extend an active freeze")
	target.tick(STEP, 0, true, false, false, 3)
	expect(target.block and target.freeze == 0, "Guard works on the frame freeze ends")
	expect(is_equal_approx(target.freeze_immunity, 2.0), "Thaw starts two seconds of freeze immunity")
	target.block = false
	target.dodge()
	expect(target.dash > 0, "Dodge works as soon as freeze ends")
	target.tick(0.5, 0, false, false, false, 3)
	duel.hit(duel.enemy, target, 1, false, "freeze")
	expect(target.freeze == 0 and target.freeze_immunity > 0, "Frost cannot re-freeze an immune fighter")
	target.tick(1.5, 0, false, false, false, 3)
	duel.hit(duel.enemy, target, 1, false, "freeze")
	expect(target.freeze > 0, "Frost can freeze again after immunity expires")

func check_elemental_warnings() -> void:
	for match_index in [0, 5, 10, 15, 20]:
		var duel := Battle.new()
		duel.setup(Campaign.fresh("Ninja"), match_index)
		var warning := 0.9 if match_index < 10 else 0.6
		duel.player.move_set("special")
		check_warning(duel, duel.player, duel.enemy, warning)
		# Ninja forces a non-Lightning boss special.
		duel.enemy.move_set("special")
		check_warning(duel, duel.enemy, duel.player, warning)
		duel.enemy.trait_id = "lightning"
		duel.enemy.move_set("signature")
		check_warning(duel, duel.enemy, duel.player, warning)
	var final_duel := Battle.new()
	final_duel.setup(Campaign.fresh("Ninja"), 24)
	final_duel.phase = 3
	final_duel.enemy.move_set("signature")
	final_duel.enemy.clock = final_duel.enemy.startup
	final_duel.resolve_attack(final_duel.enemy, final_duel.player)
	expect(final_duel.projectiles.size() == 2 and is_equal_approx(final_duel.projectiles.back().delay, 0.6), "Final boss bonus lightning uses the arena warning")

func check_warning(duel: Battle, source: Fighter, target: Fighter, warning: float) -> void:
	source.clock = source.startup
	duel.resolve_attack(source, target)
	expect(duel.projectiles.size() == 1, "Attack creates one warned projectile")
	if duel.projectiles.size() != 1:
		duel.projectiles.clear()
		return
	var shot := duel.projectiles[0]
	target.x = shot.x
	var old_hp := target.hp
	expect(is_equal_approx(shot.delay, warning), "Projectile has the arena warning duration")
	expect(shot.life > warning, "Projectile can outlive its warning")
	duel.update_projectiles(STEP)
	duel.update_projectiles(warning - STEP)
	expect(target.hp == old_hp, "Warning prevents point-blank damage")
	duel.update_projectiles(STEP * 2)
	expect(target.hp < old_hp, "Projectile can hit after its warning")
	duel.projectiles.clear()

func check_special_cooldowns() -> void:
	for match_index in [0, 5, 10, 15, 20]:
		var duel := Battle.new()
		duel.setup(Campaign.fresh("Samurai"), match_index)
		check_cooldown(duel.player, 4.0)
		check_cooldown(duel.enemy, 8.0 - int(match_index / 5.0))

func check_cooldown(fighter: Fighter, interval: float) -> void:
	fighter.ki = 2 * Fighter.SPECIAL_COST
	fighter.request("special", 3)
	expect(fighter.attack == "special" and is_equal_approx(fighter.special_cooldown, interval), "Special starts its cooldown")
	fighter.tick(interval - STEP, 0, false, false, false, 3)
	fighter.request("special", 3)
	expect(fighter.attack.is_empty() and fighter.ki == Fighter.SPECIAL_COST, "Cooldown rejects a second special without spending Ki")
	fighter.tick(STEP * 2, 0, false, false, false, 3)
	fighter.request("special", 3)
	expect(fighter.attack == "special" and fighter.ki == 0, "Special can be used again after cooldown")

func check_attack_inputs() -> void:
	var duel := Battle.new()
	duel.setup(Campaign.fresh("Samurai"), 0)
	for kind in ["heavy", "light"]:
		duel.reset_round()
		duel.round_start = 0
		duel.sounds.clear()
		duel.step(STEP, IDLE.merged({"special": true, kind: true}, true))
		expect(duel.player.attack == kind, "Low-Ki special falls through to %s" % kind)
		expect(duel.sounds.count("swing") == 1, "%s plays one swing when it starts" % kind)
		duel.sounds.clear()
		duel.step(STEP, IDLE)
		expect(not duel.sounds.has("swing"), "An ongoing attack plays no additional swing")
	for state in ["stun", "freeze", "knockdown"]:
		duel.reset_round()
		duel.round_start = 0
		duel.player.set(state, 0.5)
		duel.sounds.clear()
		duel.step(STEP, IDLE.merged({"light": true, "heavy": true}, true))
		expect(duel.player.attack.is_empty() and not duel.sounds.has("swing"), "%s prevents both the attack and its swing" % state)
	duel.reset_round()
	duel.round_start = 0
	duel.player.ki = Fighter.SPECIAL_COST
	duel.sounds.clear()
	duel.step(STEP, IDLE.merged({"special": true, "light": true, "heavy": true}, true))
	expect(duel.player.attack == "special" and not duel.sounds.has("swing"), "An accepted special takes priority without a melee swing")
	duel.player.attack = ""
	duel.player.ki = Fighter.SPECIAL_COST
	duel.step(STEP, IDLE.merged({"special": true, "heavy": true}, true))
	expect(duel.player.attack == "heavy", "A special on cooldown falls through to heavy")
	duel.player.move_set("light")
	duel.player.clock = duel.player.startup
	duel.sounds.clear()
	duel.step(STEP, IDLE.merged({"heavy": true}, true))
	expect(duel.player.queued == "heavy" and not duel.sounds.has("swing"), "Queueing a combo plays no swing yet")
	duel.player.clock = duel.player.duration - STEP * 0.5
	duel.step(STEP, IDLE)
	expect(duel.player.attack == "heavy" and duel.sounds.count("swing") == 1, "Queued attack plays one swing when it starts")

func check_tied_timeout() -> void:
	var duel := Battle.new()
	duel.setup(Campaign.fresh("Samurai"), 0)
	duel.rounds = [1, 1]
	duel.round_start = 0
	duel.timer = STEP
	duel.player.hp = duel.player.max_hp * 0.5
	duel.enemy.hp = duel.enemy.max_hp * 0.5
	duel.step(STEP, IDLE)
	expect(duel.rounds == [1, 1] and duel.banner == "DRAW · ROUND REPLAY", "Equal health percentages award no round win")
	duel.step(2.0, IDLE)
	expect(not duel.finished and duel.rounds == [1, 1], "Tied timeout replays the same round")
	expect(duel.timer == 99 and duel.player.hp == duel.player.max_hp and duel.enemy.hp == duel.enemy.max_hp, "Replay resets the timer and health")

func check_campaign_progression() -> void:
	var a := Campaign.score(0.9805, 60.0, 30, false, 1, true)
	var s := Campaign.score(0.9815, 60.0, 30, false, 1, true)
	expect(a.total == 2499 and a.grade == "A", "2,499 points earns A")
	expect(s.total == 2500 and s.grade == "S", "Exactly 2,500 points earns S")
	var loss := Campaign.score(1.0, 0.0, 30, false, 25, false)
	expect(loss.base == 75 and loss.total == 75 and loss.grade == "C", "A defeat earns 75 points and grade C")
	var profile := Campaign.fresh("Samurai")
	Campaign.earn(profile, 4250)
	expect(profile.level == 4 and profile.points == 9 and profile.xp == 50, "One large award can grant multiple levels and keep excess XP")
	Campaign.earn(profile, 1_000_000)
	expect(profile.level == 30 and profile.points == 87 and profile.xp == 0, "Overflow stops at level 30 and grants only earned skill points")
	Campaign.earn(profile, 1_000_000)
	expect(profile.level == 30 and profile.points == 87 and profile.xp == 0, "Awards at level 30 grant no more levels or skill points")
