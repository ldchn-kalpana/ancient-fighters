# Ancient Fighters progress

## Status
- Single-player campaign with five arenas, 25 bosses and a three-phase final boss.
- Keyboard and gamepad bindings, combos, guarding, parries and dodges.
- Campaign scoring, XP, skill upgrades, autosaves and Ronin and Hard mode unlocks.
- Fire, Frost and Lightning specials for both fighters, with Ki counts, readiness and low-Ki feedback.
- Ghost Foxes and Moss Boars warn before charging a randomly chosen fighter.
- Spoken “Fight!” cue restored. Godot reimport and playback creation verified.

## Key files
- `project.godot` loads `Main.tscn`. Its `scripts/main.gd` manages screens, input, saves and the campaign smoke test.
- `scripts/campaign.gd` defines the roster, arenas, scoring and XP.
- `scripts/battle.gd` runs rounds and boss AI. `scripts/battle_combat.gd` resolves damage. `scripts/fighter.gd` tracks movement and attack state.
- `scripts/arena_powers.gd` runs powers and animal encounters using `data/arena_powers.json`.
- `scripts/stage.gd` draws the arena and HUD. `scripts/arena_effects.gd` draws projectiles and animals.
- `scripts/sound.gd` plays the `assets/fight.wav` cue. `tests/arena_powers_test.gd` covers casting, low Ki and animal charges.

## How to run and test
- Godot 4.5.x, verified with 4.5.1. Check with `godot --version`.
- Import assets with `godot --headless --path . --editor --import --quit`.
- Play with `godot --path .`.
- Arena tests use `godot --headless --path . --script res://tests/arena_powers_test.gd`
- Campaign smoke test uses `godot --headless --path . --quit-after 360 -- --smoke-test`

## Design decisions
- First to two round wins. At 99 seconds, higher remaining health percentage wins. Equal percentages replay the round.
- S starts at exactly 2,500 points. Each level-up grants three skill points.
- Specials cost 40 Ki. Samurai uses Fire, Ronin uses Frost and Ninja uses Lightning. Bosses use a different element from the player.
- One animal charges at a time, with a random 9–17 second wait and an equal chance of targeting either fighter.

## Known issues and TODOs
- Windows and Linux builds still need real-machine checks. Physical controller input, rendered effects and audible playback still need a manual pass.
- Arena tests, simulated L/B casts and campaign smoke checks passed headlessly. The smoke save needed a writable temporary path in this sandbox.

## Next steps
1. Run Windows and Linux release builds on real machines.
2. Play full duels with keyboard and controller to check the announcer, Ki feedback and animal warnings.
3. Add regression checks for tied timeouts, the exact S threshold, and guarding or dodging animal charges.
