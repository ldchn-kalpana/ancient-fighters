extends "res://scripts/battle_combat.gd"

const Campaign = preload("res://scripts/campaign.gd")

func setup(profile: Dictionary, number: int) -> void:
	index = number
	animal_hits = 0
	difficulty = number + 1
	enemy.special_interval = powers.boss_special_interval(index)
	var stats: Array = Campaign.CLASSES[profile.fighter]
	var skills: Array = profile.skills
	player.style = profile.fighter
	player.max_hp = stats[0] + skills[0] * 8
	player.speed = stats[1] * (1 + skills[2] * 0.03)
	player.power = stats[2] * (1 + skills[1] * 0.04)
	player.guard = minf(0.97, stats[3] + skills[4] * 0.03)
	player.recovery = maxf(0.24, (0.58 if player.style == "Ninja" else 0.80) - skills[2] * 0.028)
	player.max_ki = 100 + skills[3] * 10
	player.ki_gain = 1 + skills[3] * 0.07
	player.tint = Color("ba583f") if player.style == "Samurai" else Color("4e8190") if player.style == "Ninja" else Color("bf9a5a")
	enemy.trait_id = Campaign.BOSSES[index][2]
	enemy.style = "Ninja" if enemy.trait_id in ["dash", "blink", "vanish", "fire", "trap", "arrow"] else "Ronin" if index % 3 == 1 else "Samurai"
	enemy.tint = Color.from_hsv(fmod(0.55 + number * 0.111, 1.0), 0.40, 0.76)
	enemy.max_hp = (100 + difficulty * 12) * (1.20 if profile.hard else 1.0)
	enemy.power = (1 + difficulty * 0.04) * (1.16 if profile.hard else 1.0)
	powers.assign_elements(player, enemy, index)
	reset_round()

func reset_round() -> void:
	player.reset(420)
	enemy.reset(860)
	player.facing = 1
	enemy.facing = -1
	enemy.speed = 172 + difficulty * 3
	if enemy.trait_id in ["dash", "blink", "vanish", "chi"]:
		enemy.speed *= 1.25
	if enemy.trait_id in ["armor", "slam", "guard"]:
		enemy.speed *= 0.83
	phase = 1
	timer = 99
	decision = 0.4
	intent = 0
	guarding = false
	ducking = false
	signature = maxf(2.3, 8 - difficulty * 0.20)
	between = 0
	round_start = 1.25
	fight_call = 0
	banner = "ROUND %d" % (rounds[0] + rounds[1] + 1)
	projectiles.clear()
	powers.reset(rng, index)
	sounds.append("gong")

func step(dt: float, controls: Dictionary) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i].life -= dt
		if effects[i].life <= 0:
			effects.remove_at(i)
	if finished:
		return
	if between > 0:
		between -= dt
		if between <= 0:
			if rounds[0] == 2 or rounds[1] == 2:
				finished = true
				won = rounds[0] == 2
			else:
				reset_round()
		return
	if round_start > 0:
		round_start -= dt
		if round_start <= 0:
			banner = "FIGHT!"
			fight_call = 0.32
			sounds.append("fight")
		return
	if fight_call > 0:
		fight_call -= dt
		if fight_call <= 0:
			banner = ""
	elapsed += dt
	timer = maxf(0, timer - dt)
	var gap := enemy.x - player.x
	if player.attack.is_empty() and absf(gap) > 0.5:
		player.facing = signf(gap)
	if enemy.attack.is_empty() and absf(gap) > 0.5:
		enemy.facing = -signf(gap)
	var distance := absf(gap)
	var limit := 1 + int(float(index) / 6)
	limit = mini(5, limit)
	var dodge_was_active := player.dash > 0
	var dodge_on_thaw: bool = controls.dodge and player.freeze > 0
	if controls.dodge and not dodge_on_thaw:
		player.dodge()
	var previous_attack := player.attack
	if controls.special and not controls.block and player.ki < Fighter.SPECIAL_COST:
		var needed := Fighter.SPECIAL_COST - floori(player.ki)
		effects.append({"x": player.x, "y": 465.0 - player.height, "life": 0.65, "color": Color("efd6a0"), "text": "NEED %d MORE KI" % needed})
	for kind in ["special", "heavy", "light"]:
		if controls[kind] and not controls.block:
			if kind == "special" and not player.can_use_special():
				continue
			player.request(kind, 3)
			break
	ai(dt, distance, limit)
	var player_was_frozen := player.freeze > 0
	var enemy_was_frozen := enemy.freeze > 0
	player.tick(dt, controls.move, controls.block, controls.crouch, controls.jump, 3, dodge_on_thaw)
	# An attack started from the combo queue has a freshly reset clock.
	if player.attack in ["light", "heavy"] and (previous_attack.is_empty() or player.clock == 0):
		sounds.append("swing")
	if controls.dodge and not dodge_was_active and player.dash > 0:
		sounds.append("dodge")
	enemy.tick(dt, intent, guarding, ducking, false, limit)
	if (player_was_frozen and player.freeze == 0) or (enemy_was_frozen and enemy.freeze == 0):
		sounds.append("freeze_end")
	if absf(enemy.x - player.x) < 78 and absf(enemy.height - player.height) < 65 and player.dash <= 0 and enemy.dash <= 0:
		var side := signf(gap) if absf(gap) > 0.5 else 1.0
		var middle := clampf((enemy.x + player.x) / 2.0, 117.0, 1163.0)
		player.x = middle - side * 39
		enemy.x = middle + side * 39
	resolve_attack(player, enemy)
	resolve_attack(enemy, player)
	update_projectiles(dt)
	if player.hp > 0 and enemy.hp > 0 and timer > 0:
		powers.step(dt, rng, player, enemy, hit, timer, sounds)
	if player.hp <= 0 or enemy.hp <= 0 or timer <= 0:
		var ratio_p := player.hp / player.max_hp
		var ratio_e := enemy.hp / enemy.max_hp
		if is_equal_approx(ratio_p, ratio_e):
			banner = "DRAW · ROUND REPLAY"
		elif ratio_p > ratio_e:
			rounds[0] += 1
			banner = "ROUND WON"
		else:
			rounds[1] += 1
			banner = "ROUND LOST"
		between = 1.75
		sounds.append("knockout")

func ai(dt: float, distance: float, limit: int) -> void:
	var threshold := 0.66 if index == 24 else 0.50
	var next_phase := 1
	if (index % 5 == 4 or enemy.trait_id == "rage") and enemy.hp / enemy.max_hp <= threshold:
		next_phase = 2
	if index == 24 and enemy.hp / enemy.max_hp <= 0.33:
		next_phase = 3
	if next_phase > phase:
		phase = next_phase
		enemy.speed *= 1.15
		signature = 0
		effects.append({"x": enemy.x, "y": 490.0, "life": 0.65, "color": enemy.tint, "text": "PHASE %d" % phase})
		sounds.append("gong")
	decision -= dt
	signature -= dt
	if decision > 0:
		return
	decision = maxf(0.1, 0.60 - difficulty * 0.02)
	var trait_name := enemy.trait_id
	var ranged := trait_name in RANGED and (index % 5 != 4 or phase > 1)
	var reach := 145.0 if trait_name in ["reach", "shield", "sweep", "slam"] else 97.0
	guarding = false
	ducking = false
	intent = 0
	if enemy.stun > 0 or enemy.freeze > 0 or enemy.knockdown > 0:
		return
	if enemy.attack == "light" and difficulty >= 2 and distance <= reach and rng.randf() < (0.28 + difficulty * 0.02):
		enemy.request("light" if enemy.chain < limit else "heavy", limit)
		return
	if not enemy.attack.is_empty():
		return
	if enemy.counter > 0 and distance <= reach + 35:
		enemy.request("heavy", limit)
		enemy.startup = 0.13
		return
	var threatening := not player.attack.is_empty() and player.clock <= player.startup + player.active and distance < 175
	if threatening and difficulty > 1:
		if rng.randf() < (0.05 + difficulty * 0.02 + (0.22 if trait_name in ["dash", "blink", "vanish"] else 0.0)) and enemy.dodge_cd <= 0:
			intent = -enemy.facing
			enemy.dodge()
			return
		if rng.randf() < (0.10 + difficulty * 0.025 + (0.24 if trait_name in ["guard", "counter", "shield"] else 0.0)):
			guarding = true
			return
	if signature <= 0 and index > 0 and distance <= (750.0 if ranged else reach + 100):
		if trait_name in ["blink", "vanish"] and distance > 100:
			enemy.x = clampf(player.x - enemy.facing * 94, 78, 1202)
		enemy.request("signature", limit)
		if phase > 1:
			enemy.startup *= 0.84
		signature = maxf(2.9, 12 - difficulty * 0.32 - (phase - 1) * 1.3)
	elif distance <= powers.enemy_range() and enemy.can_use_special():
		enemy.request("special", limit)
	elif distance <= reach:
		if index > 5 and (player.stun > 0 or player.clock > player.startup + player.active) and not player.attack.is_empty():
			enemy.request("heavy", limit)
			return
		var heavy := rng.randf() < (0.12 + difficulty * 0.012) or trait_name in ["guard", "armor"]
		enemy.request("heavy" if heavy else "light", limit)
		if trait_name in ["dual", "mixed", "rage"]:
			enemy.startup *= 0.75
	elif ranged and distance < 240 and signature < 2.0:
		intent = -enemy.facing
	else:
		intent = enemy.facing
