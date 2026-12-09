extends RefCounted

const SPECIAL_COST := 40
const BALANCE = preload("res://data/arena_powers.json")

var x := 0.0
var height := 0.0
var velocity := 0.0
var facing := 1.0
var max_hp := 100.0
var hp := 100.0
var max_ki := 100.0
var ki := 0.0
var ki_gain := 1.0
var stamina := 100.0
var speed := 275.0
var power := 1.0
var guard := 0.8
var recovery := 0.77
var dash := 0.0
var dodge_cd := 0.0
var stun := 0.0
var stagger := 0.0
var counter := 0.0
var knockdown := 0.0
var poison := 0.0
var freeze := 0.0
var freeze_immunity := 0.0
var special_cooldown := 0.0
var special_interval := float(BALANCE.data.special_cooldown)
var guard_time := 0.0
var guard_lock := 0.0
var block := false
var crouch := false
var moving := false
var attack := ""
var clock := 0.0
var duration := 0.0
var startup := 0.0
var active := 0.0
var struck := false
var queued := ""
var chain := 0
var combo := 0
var combo_time := 0.0
var tint := Color("d4b27a")
var style := "Samurai"
var element := ""
var trait_id := "blade"

func reset(position: float) -> void:
	x = position
	height = 0
	velocity = 0
	hp = max_hp
	ki = 0
	stamina = 100
	dash = 0
	dodge_cd = 0
	stun = 0
	stagger = 0
	counter = 0
	knockdown = 0
	poison = 0
	freeze = 0
	freeze_immunity = 0
	special_cooldown = 0
	guard_time = 0
	guard_lock = 0
	block = false
	crouch = false
	moving = false
	attack = ""
	queued = ""
	combo = 0
	combo_time = 0
	chain = 0

func move_set(kind: String) -> void:
	attack = kind
	clock = 0
	struck = false
	match kind:
		"light":
			chain += 1
			startup = 0.10
			active = 0.09
			duration = 0.31
		"heavy":
			startup = 0.29
			active = 0.14
			duration = 0.66
		"special":
			ki -= SPECIAL_COST
			special_cooldown = special_interval
			startup = 0.36
			active = 0.18
			duration = 0.86
		"signature":
			startup = 0.47
			active = 0.22
			duration = 1.01

func can_use_special() -> bool:
	return ki >= SPECIAL_COST and special_cooldown <= 0

func apply_freeze() -> void:
	if freeze <= 0 and freeze_immunity <= 0:
		freeze = BALANCE.data.freeze.duration

func request(kind: String, limit: int) -> void:
	if stun > 0 or dash > 0 or freeze > 0 or knockdown > 0 or (kind == "special" and not can_use_special()):
		return
	if attack.is_empty():
		chain = 0
		move_set(kind)
	elif attack == "light" and clock >= startup and (kind != "light" or chain < limit):
		queued = kind

func dodge() -> void:
	if dodge_cd <= 0 and knockdown <= 0 and stun <= 0 and freeze <= 0 and attack.is_empty():
		dash = 0.20
		dodge_cd = recovery

func tick(dt: float, direction: float, holding: bool, down: bool, jump: bool, limit: int, dodge_pressed: bool = false) -> void:
	special_cooldown = maxf(0, special_cooldown - dt)
	if freeze > 0:
		freeze = maxf(0, freeze - dt)
		if freeze == 0:
			freeze_immunity = BALANCE.data.freeze.immunity
	else:
		freeze_immunity = maxf(0, freeze_immunity - dt)
	if dodge_pressed:
		dodge()
	counter = maxf(0, counter - dt)
	knockdown = maxf(0, knockdown - dt)
	guard_lock = maxf(0, guard_lock - dt)
	block = holding and knockdown <= 0 and attack.is_empty() and stun <= 0 and dash <= 0 and freeze <= 0 and guard_lock <= 0 and stamina > 0
	guard_time = guard_time + dt if block else 0.0
	crouch = down and height == 0 and attack.is_empty()
	if block:
		stamina = maxf(0, stamina - dt * 32)
		if stamina <= 0:
			guard_lock = 0.8
	else:
		stamina = minf(100, stamina + dt * 28)
	stun = maxf(0, stun - dt)
	dodge_cd = maxf(0, dodge_cd - dt)
	combo_time = maxf(0, combo_time - dt)
	if combo_time == 0:
		combo = 0
	if poison > 0:
		poison = maxf(0, poison - dt)
		hp = maxf(0, hp - dt * 5)
	if jump and height == 0 and stun == 0 and freeze == 0 and not block and knockdown <= 0 and attack.is_empty():
		velocity = 530
	if height > 0 or velocity > 0:
		height = maxf(0, height + velocity * dt)
		velocity -= 1500 * dt
		if height == 0:
			velocity = 0
	moving = false
	if dash > 0:
		x += (facing if direction == 0 else signf(direction)) * 620 * dt
		dash = maxf(0, dash - dt)
	elif stun > 0:
		x += stagger * dt
		stagger = move_toward(stagger, 0, dt * 1800)
	elif attack.is_empty() and not block and not crouch and freeze <= 0 and knockdown <= 0:
		x += direction * speed * dt
		moving = absf(direction) > 0.1
	x = clampf(x, 78, 1202)
	if not attack.is_empty():
		clock += dt
		if clock >= duration:
			attack = ""
			if not queued.is_empty():
				var next := queued
				queued = ""
				if (next != "light" or chain < limit) and (next != "special" or can_use_special()):
					move_set(next)
