extends RefCounted

const Fighter = preload("res://scripts/fighter.gd")
const ArenaPowers = preload("res://scripts/arena_powers.gd")
const RANGED = ["lightning", "fire", "wave", "arrow", "freeze", "wall", "trap", "chi", "emperor"]

var player := Fighter.new()
var enemy := Fighter.new()
var index := 0
var difficulty := 1
var phase := 1
var timer := 99.0
var elapsed := 0.0
var round_start := 0.0
var fight_call := 0.0
var between := 0.0
var rounds := [0, 0]
var best_combo := 0
var hurt := false
var finished := false
var won := false
var banner := ""
var decision := 0.0
var signature := 0.0
var intent := 0.0
var guarding := false
var ducking := false
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var sounds: Array[String] = []
var rng := RandomNumberGenerator.new()

var powers := ArenaPowers.new()

func resolve_attack(source: Fighter, target: Fighter) -> void:
	if source.attack.is_empty() or source.clock < source.startup or source.clock > source.startup + source.active or source.struck:
		return
	if source.attack == "special":
		projectiles.append(powers.cast(source, target))
		source.struck = true
		sounds.append("special")
		return
	var signature_move := source.attack == "signature"
	var heavy := source.attack == "heavy"
	var reach := 115.0 if heavy else 101.0
	var damage := 21.0 if heavy else 11.0
	var trait_name := source.trait_id
	if source == enemy and index % 5 == 4 and phase == 1 and index != 24:
		trait_name = "opening"
	if source == enemy and trait_name in ["reach", "shield", "sweep", "slam"]:
		reach += 50
	if signature_move:
		damage = 23.0 + phase * 3
		if trait_name == "opening":
			damage -= 4
		reach += 69
	var ranged := (signature_move and trait_name in RANGED and (trait_name != "emperor" or phase >= 2))
	if ranged:
		var velocity := 455.0 * source.facing
		var y := 65.0 + source.height
		var life := 2.2
		if trait_name in ["wall", "trap"]:
			velocity = 0
			life = 1.45
		if trait_name == "wave":
			y = 23.0
		var origin := source.x + source.facing * 54
		if trait_name in ["lightning", "wall", "trap"]:
			origin = target.x
		if trait_name == "lightning":
			velocity = 0
			life = 0.6
		projectiles.append({"source": source, "x": origin, "y": y, "vx": velocity, "life": life, "delay": 0.27 if velocity == 0 else 0.0, "damage": damage, "trait": trait_name})
		if trait_name == "trap":
			projectiles.append({"source": source, "x": clampf(origin + source.facing * 110, 80, 1200), "y": 25.0, "vx": 0.0, "life": 1.4, "delay": 0.45, "damage": damage * 0.72, "trait": "trap"})
		if trait_name == "emperor" and phase == 3:
			projectiles.append({"source": source, "x": target.x, "y": 25.0, "vx": 0.0, "life": 1.1, "delay": 0.55, "damage": damage * 0.7, "trait": "lightning"})
		source.struck = true
		sounds.append("special")
		return
	var ahead := (target.x - source.x) * source.facing
	var vertical := absf(target.height - source.height)
	if ahead >= -15 and ahead <= reach and vertical <= (76 if heavy or signature_move else 51):
		source.struck = true
		hit(source, target, damage, heavy, trait_name if signature_move else "")

func update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var shot := projectiles[i]
		shot.x += shot.vx * dt
		shot.life -= dt
		shot.delay -= dt
		var target := enemy if shot.source == player else player
		var hit_height := target.height + (31 if target.crouch else 67)
		var width := 52.0 if shot.vx == 0 else 32.0
		if not shot.get("spent", false) and shot.delay <= 0 and target.dash <= 0 and absf(target.x - shot.x) < width and absf(hit_height - shot.y) < 52:
			hit(shot.source, target, shot.damage, shot.trait == "wall", shot.trait)
			if shot.trait == "lightning" and shot.has("color"):
				shot.spent = true
			else:
				projectiles.remove_at(i)
		elif shot.life <= 0 or shot.x < 0 or shot.x > 1280:
			projectiles.remove_at(i)

func hit(source: Fighter, target: Fighter, base: float, heavy: bool, trait_name: String) -> void:
	if target.dash > 0 or target.knockdown > 0.18:
		return
	var blocking := target.block and (source.x - target.x) * target.facing >= -10
	var amount := base * source.power
	if source.counter > 0:
		amount *= 1.48
		source.counter = 0
	if target == enemy and target.trait_id == "armor":
		amount *= 0.79
	if blocking:
		if (target == player and target.style == "Ronin" or target.trait_id == "counter") and target.guard_time < 0.15:
			effects.append({"x": target.x, "y": 485.0, "life": 0.5, "color": Color("efd6a0"), "text": "PARRY"})
			source.attack = ""
			source.queued = ""
			source.stun = 0.47
			target.counter = 0.65
			sounds.append("parry")
			return
		if heavy and target.stamina < 45:
			target.stamina = 0
			target.guard_lock = 0.8
			blocking = false
		else:
			target.stamina = maxf(0, target.stamina - (20 if heavy else 9))
			amount *= 1 - target.guard
	target.hp = maxf(0, target.hp - amount)
	target.ki = minf(target.max_ki, target.ki + 13 * target.ki_gain)
	source.ki = minf(source.max_ki, source.ki + 10 * source.ki_gain)
	if target == player:
		hurt = true
	if not blocking:
		target.attack = ""
		target.queued = ""
		target.stun = 0.31 if heavy else 0.15
		target.stagger = source.facing * (430 if heavy else 180)
		if trait_name == "poison":
			target.poison = 3.5
		if trait_name == "counter":
			target.guard_lock = 0.35
		if trait_name == "freeze":
			target.freeze = 0.65
		if trait_name in ["slam", "sweep", "wall", "emperor"]:
			target.stun = 0.37
			target.stagger = source.facing * 540
			target.knockdown = 0.52
		source.combo += 1
		source.combo_time = 0.85
		if source == player:
			best_combo = maxi(best_combo, source.combo)
			if source.combo == 3 or source.combo == 5:
				sounds.append("combo")
	effects.append({"x": target.x, "y": 541.0 - target.height, "life": 0.33, "color": Color("91c3c7") if blocking else Color("ffe1a1"), "text": "GUARD" if blocking else ""})
	sounds.append("block" if blocking else "heavy" if heavy else "hit")
