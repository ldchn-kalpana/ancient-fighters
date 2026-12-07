# Ancient Fighters: Game Design and Build Plan

A 2D side-view fighting game for PC with an ancient Japanese theme: ninjas, samurai, and legendary bosses.

---

## 1. Overview

| Item | Details |
|---|---|
| Genre | 2D one-on-one fighting game (single player vs AI) |
| Platform | PC (Windows, macOS, Linux) |
| Theme | Ancient Japan: ninja, samurai, ronin, shrines, bamboo forests, castles |
| Structure | 5 Levels, each with 5 Sub-levels (25 fights), each sub-level ends in a different Boss |
| Progression | Earn points after each win to level up your fighter |
| Camera | Fixed side view, 1920x1080 (scalable), 60 FPS |
| Input | Keyboard and gamepad |

### Core Pillars
1. **Honorable duels:** short, tense fights where every hit matters.
2. **Rising challenge:** each boss is harder and plays differently.
3. **Rewarding skill:** winning fast and with high health gives the most points.
4. **Authentic atmosphere:** hand-painted ink and watercolor visuals with traditional sound.

---

## 2. Recommended Tech Stack

Pick one. Both run on PC and are beginner friendly.

| Option | Language | Why |
|---|---|---|
| **Godot 4 (recommended)** | GDScript | Free, built-in 2D animation, sound bus, and UI; exports to PC easily |
| Pygame | Python | Simple, good for learning, fewer built-in tools |
| Phaser 3 | JavaScript | Runs in a browser, can be wrapped with Electron for PC |

**Art tools:** Aseprite or Krita for sprites, Tiled for backgrounds.
**Audio tools:** Audacity for editing, sfxr/Bfxr for effects, free packs from freesound.org, OpenGameArt, and Kenney.nl (check licenses).

---

## 3. Gameplay

### 3.1 Controls (default)

| Action | Keyboard (Player) | Gamepad |
|---|---|---|
| Move left / right | A / D | Left stick / D-pad |
| Jump | W | A |
| Crouch | S | Down |
| Light attack | J | X |
| Heavy attack | K | Y |
| Special (uses Ki) | L | B |
| Block | Space | RB |
| Dodge / Dash | Left Shift | LB |
| Pause | Esc | Start |

### 3.2 Combat System
- **Health bar:** both fighters start at 100% each round.
- **Ki bar:** fills when you attack or get hit; spend it on special moves.
- **Light attack:** fast, low damage, combo starter.
- **Heavy attack:** slow, high damage, can break a block.
- **Block:** reduces damage by 80%, but holding it too long drains Stamina.
- **Dodge:** quick dash with brief invincibility, then a short cooldown.
- **Combos:** chain up to 3 light attacks into a heavy attack or special. Combo hits increase a combo counter (used for bonus points).
- **Hitstun and knockback:** each attack has startup, active, and recovery frames.
- **Round rules:** best of 3 rounds; 99-second timer per round. If time runs out, the fighter with more health wins.

### 3.3 Player Fighter Classes (choose at start)

| Class | Style | Strength | Weakness |
|---|---|---|---|
| Samurai | Katana, heavy and balanced | High damage, strong block | Slower movement |
| Ninja | Kunai, shuriken, speed | Fast, high dodge | Low health |
| Ronin (unlock later) | Mixed stance | Counter attacks | Needs good timing |

---

## 4. Level and Boss Structure

5 Levels x 5 Sub-levels = **25 fights**. Sub-levels 1-4 face a regular elite fighter or mini-boss; **sub-level 5 is the Level Boss**. (You may instead make all 5 a unique boss each, as requested; the table below lists a unique boss for every sub-level.)

### Level 1: Bamboo Forest (Beginner)
| Sub | Boss | Style |
|---|---|---|
| 1-1 | Bandit Chief Kuro | Basic melee, slow |
| 1-2 | Wandering Ronin Daisuke | Simple combos |
| 1-3 | Shadow Scout Hanzo | Fast dodges |
| 1-4 | Monk Warrior Benkei | Heavy, blocks a lot |
| 1-5 | **Forest Guardian Oni** | Level boss: club swings, ground slam |

### Level 2: Mountain Shrine
| Sub | Boss | Style |
|---|---|---|
| 2-1 | Shrine Guard Takeda | Spear, long range |
| 2-2 | Fox Kunoichi Kitsune | Teleport dashes |
| 2-3 | Blind Swordsman Zato | Counter attacks |
| 2-4 | Sohei Fighter Musashi | Naginata sweeps |
| 2-5 | **Thunder Tengu** | Level boss: lightning specials |

### Level 3: Burning Village
| Sub | Boss | Style |
|---|---|---|
| 3-1 | Fire Ninja Kagero | Fire shuriken |
| 3-2 | Ashigaru Captain Ren | Shield and spear |
| 3-3 | Poison Master Mukade | Poison damage over time |
| 3-4 | Dual Blade Jiro | Rapid dual slashes |
| 3-5 | **Flame Samurai Yoshitsune** | Level boss: fire waves |

### Level 4: Frozen Castle
| Sub | Boss | Style |
|---|---|---|
| 4-1 | Ice Archer Yuki | Ranged arrows |
| 4-2 | Armored General Kenshin | High armor, slow |
| 4-3 | Shadow Assassin Kage | Invisible dashes |
| 4-4 | Snow Witch Yuki-onna | Freeze effect |
| 4-5 | **Frost Shogun Masamune** | Level boss: ice walls, heavy combos |

### Level 5: Shogun's Palace (Final)
| Sub | Boss | Style |
|---|---|---|
| 5-1 | Elite Guard Captain Goro | Mixed fast combos |
| 5-2 | Master Ninja Fuma | Clones and traps |
| 5-3 | Demon Samurai Raiden | Rage mode below 50% health |
| 5-4 | Dragon Monk Ryu | Chi blasts, fast footwork |
| 5-5 | **Shadow Emperor Yami no Shogun** | Final boss: 3 phases, every skill |

---

## 5. Difficulty Scaling

Each fight uses a difficulty value from 1 (first fight) to 25 (final boss).

```
difficulty = (level - 1) * 5 + sub_level          # 1 .. 25
```

| Stat | Formula (example) |
|---|---|
| Boss health | `100 + difficulty * 12` (up to ~400) |
| Boss damage multiplier | `1.0 + difficulty * 0.04` |
| Reaction time (AI delay) | `0.60s - difficulty * 0.02s` (min 0.10s) |
| Block chance | `10% + difficulty * 2.5%` |
| Dodge chance | `5% + difficulty * 2%` |
| Combo length | 1 hit at start, up to 5 hits near the end |
| Special move frequency | every `12s` down to every `4s` |

### AI Behaviour
Use a simple state machine: `Idle -> Approach -> Attack -> Retreat -> Block/Dodge -> Special`.
Higher difficulty means shorter decision delay, smarter spacing, punishing the player's missed attacks, and unique boss moves.

### Boss Phases
- Level bosses (x-5): 2 phases. At 50% health they gain a new move and +15% speed.
- Final boss: 3 phases (100-66%, 66-33%, 33-0%).

---

## 6. Points and Leveling System

### 6.1 Points per Fight

Points are granted after winning a fight, based on **remaining health** and **how fast** the fight was finished.

```
health_points = remaining_health_percent * 10          # max 1000
time_points   = max(0, (par_time - fight_time)) * 15   # faster = more
combo_bonus   = best_combo_count * 20
flawless_bonus = 500 if no damage taken else 0
boss_multiplier = 1.0 + difficulty * 0.05

fight_score = (base_points + health_points + time_points
               + combo_bonus + flawless_bonus) * boss_multiplier
base_points = 300
```

- `par_time` is the target time for each fight (for example 60s early, 45s late).
- Losing a round does not remove points, but a lost fight gives only 25% of base points.

### 6.2 Grades

| Grade | Condition |
|---|---|
| S | Score above 2500 |
| A | 1800 - 2499 |
| B | 1200 - 1799 |
| C | Below 1200 |

### 6.3 Player Level Up

Points count as **XP** for the fighter.

```
xp_needed(level) = 1000 + (level - 1) * 400
```

On each level up the player receives **3 skill points** to spend:

| Skill | Effect per point |
|---|---|
| Vitality | +8 max health |
| Strength | +4% attack damage |
| Agility | +3% move speed, shorter dodge cooldown |
| Spirit | +10 max Ki, faster Ki gain |
| Guard | +3% block efficiency |

Max player level: 30. Progress is saved between sessions.

---

## 7. Visual Style and Look

- **Art direction:** ancient Japan ink-wash look with strong black outlines and warm earth colors.
- **Fighters:** 2D sprites (about 256x256 px per frame), 12-24 FPS animation.
- **Required animations per fighter:** idle, walk, run/dash, jump, crouch, block, light attack x3, heavy attack, special, hit, knockdown, get-up, victory, defeat.
- **Costumes:** samurai armor (kabuto helmet, haori), ninja shinobi shozoku with mask and scarf, ronin straw hat.
- **Backgrounds (parallax, 3 layers):** bamboo forest, mountain shrine, burning village, frozen castle, palace throne hall.
- **Effects:** sword slash trails, dust, sparks, blood-free impact flashes, cherry blossom petals, snow, embers.
- **HUD:** health bars at the top (ink brush style), Ki bar, round counter, timer in the center, combo counter on the side.
- **Rating note:** keep violence stylized (no gore) for a wide audience.

---

## 8. Sound and Music

### 8.1 Sound Effects

| Event | Sound idea |
|---|---|
| Light sword swing | Short whoosh |
| Heavy sword swing | Deep whoosh |
| Sword hit | Metal slash / clang |
| Block | Metallic clash |
| Perfect block / parry | Sharp high ring |
| Shuriken / kunai throw | Quick whistle, thud |
| Dodge / dash | Cloth swish |
| Jump / land | Soft step, thud |
| Player hurt | Grunt (male/female variants) |
| Boss hurt | Deeper grunt, roar |
| Special move | Charging energy, taiko hit |
| Knockout | Heavy thump, echo |
| Combo milestone | Rising gong |
| Round start | Gong |
| "FIGHT!" announcer | Short shout |
| Victory | Taiko drums and shamisen |
| Defeat | Low drum, slow koto note |
| Level up | Ascending bell chime |
| Menu move / select | Wooden click / bamboo tap |

### 8.2 Music Tracks

| Scene | Style |
|---|---|
| Main menu | Calm shakuhachi flute and koto |
| Level 1: Bamboo forest | Light taiko with flute |
| Level 2: Mountain shrine | Mystical bells and shamisen |
| Level 3: Burning village | Fast, aggressive taiko |
| Level 4: Frozen castle | Cold, sparse koto and wind |
| Level 5: Palace | Epic orchestral taiko and choir |
| Boss fights | Intense version of the level theme, extra drums |
| Final boss | Dark chant, heavy percussion, 3 layers per phase |
| Results screen | Short, calm theme |

### 8.3 Audio Implementation
- Separate buses: **Music**, **SFX**, **Voice** with independent volume sliders.
- Dynamic music: add an extra percussion layer when health drops below 30%.
- Randomize pitch slightly (+/- 5%) on hit sounds so they do not feel repetitive.
- Use `.ogg` for music and `.wav` for short effects.

---

## 9. Game Flow and Screens

1. **Title screen:** Start, Continue, Settings, Quit.
2. **Character select:** choose Samurai or Ninja, view stats.
3. **Level map:** shows 5 levels with 5 sub-level nodes each; locked ones are greyed.
4. **Pre-fight screen:** boss name, portrait, and short story line.
5. **Fight:** best of 3 rounds, with pause menu.
6. **Results screen:** health points, time points, combo bonus, total, grade, XP bar fill.
7. **Level-up screen:** spend skill points.
8. **Game over:** retry or return to map.
9. **Ending:** after defeating the Shadow Emperor; unlock Hard mode and the Ronin class.

### Settings
Volume sliders, key rebinding, resolution, fullscreen, screen shake on/off.

---

## 10. Suggested Project Structure (Godot example)

```
ancient-fighters/
├── project.godot
├── assets/
│   ├── sprites/        (player, bosses, effects)
│   ├── backgrounds/
│   ├── ui/
│   ├── audio/
│   │   ├── music/
│   │   ├── sfx/
│   │   └── voice/
│   └── fonts/
├── scenes/
│   ├── Main.tscn
│   ├── MainMenu.tscn
│   ├── LevelMap.tscn
│   ├── Fight.tscn
│   ├── Results.tscn
│   └── fighters/ (Player.tscn, Boss_*.tscn)
├── scripts/
│   ├── fighter.gd       (movement, attacks, health)
│   ├── player_input.gd
│   ├── boss_ai.gd
│   ├── combat_system.gd (hitboxes, damage, combos)
│   ├── score_system.gd  (points formulas)
│   ├── progression.gd   (XP, levels, skills, save)
│   ├── level_data.gd    (25 fights + difficulty table)
│   └── audio_manager.gd
├── data/
│   ├── bosses.json
│   └── levels.json
└── README.md
```

### Example boss data (`bosses.json`)
```json
{
  "id": "1-5",
  "name": "Forest Guardian Oni",
  "difficulty": 5,
  "health": 160,
  "damage_multiplier": 1.2,
  "reaction_time": 0.5,
  "block_chance": 0.225,
  "phases": 2,
  "moves": ["club_swing", "ground_slam"],
  "music": "boss_level1.ogg",
  "par_time": 60
}
```

### Example score function (GDScript)
```gdscript
func calculate_score(health_pct: float, fight_time: float, par_time: float,
                     best_combo: int, took_damage: bool, difficulty: int) -> int:
    var base := 300.0
    var health_points := health_pct * 10.0
    var time_points :=  max(0.0, par_time - fight_time) * 15.0
    var combo_bonus := best_combo * 20.0
    var flawless := 0.0 if took_damage else 500.0
    var multiplier := 1.0 + difficulty * 0.05
    return int((base + health_points + time_points + combo_bonus + flawless) * multiplier)
```

---

## 11. Development Roadmap

| Phase | Goal | Estimate |
|---|---|---|
| 1. Prototype | One fighter, one dummy, movement, attacks, hit detection | 2 weeks |
| 2. Core combat | Block, dodge, Ki, combos, round system | 2 weeks |
| 3. AI | Boss state machine, difficulty parameters | 2 weeks |
| 4. Content | 5 levels, 25 bosses, backgrounds | 6-8 weeks |
| 5. Progression | Scoring, XP, skills, save and load | 2 weeks |
| 6. Audio | SFX, music, dynamic mixing | 2 weeks |
| 7. UI and polish | Menus, effects, screen shake, tutorial | 2 weeks |
| 8. Testing | Balance, bug fixing, playtests | 2 weeks |
| 9. Release | Export builds, store page | 1 week |

Tip: build Level 1 completely first (5 fights) and test the fun before making the rest.

---

## 12. Balancing and Testing Checklist

- [ ] Fight 1-1 can be won by a new player in under 2 attempts.
- [ ] Boss 5-5 needs real skill and skill-point upgrades.
- [ ] Average fight length is 30-90 seconds.
- [ ] No unavoidable combos (player can always block, dodge, or escape).
- [ ] Hitboxes match the animations.
- [ ] Score formula rewards both speed and remaining health.
- [ ] Audio levels balanced (no sound louder than the music by more than 6 dB).
- [ ] Game runs at 60 FPS on mid-range PCs.
- [ ] Save file works after closing and reopening.

---

## 13. Future Ideas
- Local 2-player versus mode.
- Endless "Tournament" survival mode.
- Unlockable costumes and weapons.
- Online leaderboards for fastest times.
- Story cutscenes with ink-style comic panels.

---

## 14. Credits and Licensing Notes
Track every asset (art, music, sound) with its source and license in a `CREDITS.md` file. Prefer CC0 or properly purchased assets, and give attribution where required.
