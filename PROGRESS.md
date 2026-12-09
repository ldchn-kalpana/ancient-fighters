# Ancient Fighters progress

## Status
- Single-player campaign with five arenas, 25 bosses and a three-phase final boss.
- Keyboard and gamepad bindings, combos, guarding, parries and dodges.
- Campaign scoring, XP, skill upgrades, autosaves and Ronin and Hard mode unlocks.
- Fire, Frost and Lightning specials for both fighters, with Ki counts, readiness and low-Ki feedback.
- Animal warnings identify the targeted fighter. Arenas 1–2 allow two Ghost Fox encounters per round, and later arenas allow three encounters with either species. Spawns stop at 10 seconds remaining.
- Animal damage scales with max HP, respects guard from either side and cannot KO. Duel results show the combined animal hit count when it is positive.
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
- Specials cost 40 Ki and have a 4-second cooldown for the player. Boss cooldowns decrease from 8 to 4 seconds across the five arenas. Samurai uses Fire, Ronin uses Frost and Ninja uses Lightning. Bosses use a different element from the player.
- Frost grants 2 seconds of freeze immunity after thawing. Player Lightning, boss elemental specials and boss signature lightning warn for 0.9 seconds in arenas 1–2 and 0.6 seconds in arenas 3–5.
- One animal charges at a time, with a random 9–17 second wait and an equal chance of targeting either fighter.

## Known issues and TODOs
- Windows and Linux builds still need real-machine checks. Physical controller input, rendered effects and audible playback still need a manual pass.

## Next steps
1. Run Windows and Linux release builds on real machines.
2. Play duels 1-1, 1-5, 3-1 and 5-5 with keyboard and controller to check fairness, the announcer, Ki feedback and animal warnings.
3. Review the announcer and artwork license terms before distributing the game.

## Session 3
- Unavailable specials fall through to heavy or light attacks. Swing audio triggers when a melee attack starts, including queued combos.
- Added regression checks for tied timeout replays, grade thresholds, defeat scoring and multi-level XP through the level 30 cap.
- Godot 4.5.1 headless launch, arena tests and campaign smoke passed. Two forced failures in a temporary copy were both reported and returned exit status 1.

## Session 4
- Added 12 synthesized cues for elemental attacks, thawing and animal encounters using the existing battle sound queue.
- The loudest new cue peaked 5 dB below the reference fight music note at default levels. The music and imported “Fight!” cue are unchanged.
- Godot 4.5.1 passed cue routing and sample checks, the headless launch, the arena suite and the campaign smoke test.

## Session 5
- Run the seeded balance simulation with `godot --headless --path . --script res://tests/simulate_balance.gd`. It runs 200 fights per sampled boss, including both 3-1 and 3-5.
- JSON tuning raised Fire damage from 30 to 33.5, slowed Frost from 350 to 280 px/s, reduced boss special range from 510 to 320 px, extended animal warnings from 0.85 to 1.0 s and reduced animal reach from 30 to 26 px.
- The tuned 3-1 win rate was 63.5%, and all samples averaged fewer than 1.5 animal hits. The 1-1 and 5-5 win rates stayed at 100% and 0%, and those duels averaged under 30 seconds.
- Godot 4.5.1 passed the headless launch, arena suite and campaign smoke test. The smoke test used a temporary save path.

## Session 6
- Documented guard, animal encounters, freeze immunity and special cooldowns in the README.
- Added the balance simulator to the README’s check commands and recorded the remaining playtest and release checks above.
- Godot 4.5.1 arena and campaign smoke checks passed. The smoke check used a temporary save path in a project copy.
