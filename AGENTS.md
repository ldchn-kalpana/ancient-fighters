# AGENTS.md

Ancient Fighters is a single-player 2D ninja and samurai fighting game with five arenas and five bosses per arena. For the original design, read only the relevant section of `Ancient_Fighters_Game_Design.md`. Use the project code for current behavior.

## Stack

- Godot 4.5.x with GDScript and the GL Compatibility renderer. Verified with Godot 4.5.1.
- Combat runs in Godot's 60 Hz physics process. Movement and attack timings use delta time in seconds.
- Tests run headlessly in Godot. See `PROGRESS.md` for current verification and outstanding work.

## Layout

```text
project.godot               Project settings and entry scene
Main.tscn                   Entry scene
export_presets.cfg          Windows, macOS and Linux export presets
scripts/
  main.gd                   Screens, input, settings, saves and campaign smoke test
  campaign.gd               Arenas, boss roster, scoring and XP progression
  battle.gd                 Round flow, fighter setup, boss AI and low-Ki feedback
  battle_combat.gd          Hit resolution, projectiles, damage and combat effects
  fighter.gd                Movement, Ki, stamina and attack states
  arena_powers.gd           Element assignment, special casts and animal encounters
  arena_effects.gd          Projectile and animal drawing
  stage.gd                  Arena, fighters, HUD and Ki readiness
  sound.gd                  Music and sound effects
data/
  arena_powers.json         Elemental powers and animal encounter balance
assets/                     Backgrounds, fighter art and audio
  bosses/                   Boss portraits
  poses/                    Player pose sprites
  fight.wav                 Spoken announcer cue
  fight.wav.import          Godot WAV import settings
tests/
  arena_powers_test.gd      Headless checks for specials, Ki feedback and animal encounters
```

Godot stores campaign progress and settings in `user://campaign.json` and `user://settings.json`. The smoke test uses a separate `user://smoke-campaign.json` file.

## Run and test

Run these commands from the project root with Godot on your PATH.

```sh
godot --version
godot --headless --path . --editor --import --quit
godot --path .
godot --headless --path . --script res://tests/arena_powers_test.gd
godot --headless --path . --quit-after 360 -- --smoke-test
```

The headless checks report `Arena power checks passed.` and `Smoke checks passed` on success. The smoke save check needs a writable Godot user data directory.

## Rules

1. Keep changes scoped to the task. Read AGENTS.md and the relevant project files.
2. Keep power and animal balance in `data/arena_powers.json`. The current boss and arena roster lives in `scripts/campaign.gd`.
3. Keep new scripts under 300 lines. Use placeholder shapes and generated audio when assets are missing.
4. Update relevant checks when changing scoring, progression, combat or boss AI. Verify a launch and run the applicable Godot checks after gameplay changes.
5. Keep replies short and follow the requested output format. By default, list changed files with a brief reason and report any test failures.

Keep the announcer cue as nonempty PCM WAV. After replacing it, reimport and verify Godot can create playback for the imported asset.

## Gameplay rules

- Difficulty is the one-based boss index across the five arenas.
- A duel takes two round wins, with a 99-second timer per round. At timeout, higher remaining health percentage wins. Equal percentages replay the round.
- `scripts/campaign.gd` defines scoring, including an S grade starting at 2,500, and XP at `1000 + (level - 1) * 400` per level.
- A level-up grants three points to spend on Vitality, Strength, Agility, Spirit or Guard.
