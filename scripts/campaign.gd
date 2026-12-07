extends RefCounted

const ARENAS = ["Bamboo Forest", "Mountain Shrine", "Burning Village", "Frozen Castle", "Shogun’s Palace"]
const KANJI = ["竹", "社", "火", "雪", "影"]
const COLORS = ["74866b", "a4839b", "be6847", "7b9fb7", "986170"]
const BOSSES = [
	["Bandit Chief Kuro", "Basic melee", "blade"],
	["Wandering Ronin Daisuke", "Simple combos", "combo"],
	["Shadow Scout Hanzo", "Fast dodges", "dash"],
	["Monk Warrior Benkei", "Heavy guard", "guard"],
	["Forest Guardian Oni", "Club swings and ground slam", "slam"],
	["Shrine Guard Takeda", "Long-range spear", "reach"],
	["Fox Kunoichi Kitsune", "Teleport dashes", "blink"],
	["Blind Swordsman Zato", "Counter attacks", "counter"],
	["Sohei Fighter Musashi", "Naginata sweeps", "sweep"],
	["Thunder Tengu", "Lightning strikes", "lightning"],
	["Fire Ninja Kagero", "Fire shuriken", "fire"],
	["Ashigaru Captain Ren", "Shield and spear", "shield"],
	["Poison Master Mukade", "Poison over time", "poison"],
	["Dual Blade Jiro", "Rapid dual slashes", "dual"],
	["Flame Samurai Yoshitsune", "Fire waves", "wave"],
	["Ice Archer Yuki", "Ranged arrows", "arrow"],
	["Armored General Kenshin", "Heavy armor", "armor"],
	["Shadow Assassin Kage", "Invisible dashes", "vanish"],
	["Snow Witch Yuki-onna", "Freezing projectiles", "freeze"],
	["Frost Shogun Masamune", "Ice walls and heavy combos", "wall"],
	["Elite Guard Captain Goro", "Fast mixed combos", "mixed"],
	["Master Ninja Fuma", "Clones and traps", "trap"],
	["Demon Samurai Raiden", "Rage below half health", "rage"],
	["Dragon Monk Ryu", "Chi blasts and quick footwork", "chi"],
	["Shadow Emperor Yami no Shogun", "Three phases", "emperor"],
]
const CLASSES = {
	"Samurai": [120.0, 255.0, 1.18, 0.80, "Armored duelist · strong guard and heavy strikes"],
	"Ninja": [90.0, 355.0, 0.96, 0.74, "Swift shinobi · quick movement and dodge recovery"],
	"Ronin": [105.0, 290.0, 1.07, 0.78, "Wandering swordsman · timed guard opens counters"],
}
const SKILLS = ["Vitality", "Strength", "Agility", "Spirit", "Guard"]
const EFFECTS = ["+8 max health", "+4% damage", "+3% speed and faster dodge recovery", "+10 max Ki and faster Ki gain", "+3% guard efficiency"]

static func fresh(fighter: String) -> Dictionary:
	return {"fighter": fighter, "open": 0, "level": 1, "xp": 0, "points": 0, "skills": [0, 0, 0, 0, 0], "best": {}, "ended": false, "hard": false}

static func score(hp: float, elapsed: float, combo: int, damaged: bool, difficulty: int, won: bool) -> Dictionary:
	var health := int(hp * 1000.0) if won else 0
	var speed := int(maxf(0, lerpf(60, 45, float(difficulty - 1) / 24.0) - elapsed) * 15) if won else 0
	var chain := combo * 20 if won else 0
	var flawless := 500 if won and not damaged else 0
	var base := 300 if won else 75
	var total := int((base + health + speed + chain + flawless) * (1 + difficulty * 0.05)) if won else base
	var grade := "C"
	if total >= 2500:
		grade = "S"
	elif total >= 1800:
		grade = "A"
	elif total >= 1200:
		grade = "B"
	return {"base": base, "health": health, "speed": speed, "combo": chain, "flawless": flawless, "total": total, "grade": grade}

static func earn(profile: Dictionary, amount: int) -> void:
	profile.xp += amount
	while profile.level < 30 and profile.xp >= needed(profile.level):
		profile.xp -= needed(profile.level)
		profile.level += 1
		profile.points += 3
	if profile.level == 30:
		profile.xp = 0

static func needed(level: int) -> int:
	return 1000 + (level - 1) * 400
