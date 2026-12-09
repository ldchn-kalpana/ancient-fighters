# Ancient Fighters

A single-player 2D fighting game set across five arenas in ancient Japan. Defeat 25 opponents, train your fighter between duels, and unlock the Ronin and Hard campaign by defeating the Shadow Emperor.

## Play from source

Open `project.godot` in Godot 4.5 and press **F6** with `Main.tscn` open or **F5** from anywhere in the editor. You can also run these commands from this directory.

```sh
godot --headless --path . --editor --import --quit
godot --path .
```

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | A / D | Left stick / D-pad |
| Jump / crouch | W / S | A / Down |
| Light / heavy / special | J / K / L | X / Y / B |
| Guard / dodge | Space / Left Shift | RB / LB |
| Pause | Esc | Start |

## Combat rules

Press light again during a light attack to buffer the next strike. Chain up to three lights or finish with a heavy or a special.

**Guard.** Hold guard to reduce damage from attacks in front of you or animal charges from either side. Guarding drains stamina, and a heavy attack can break a low-stamina guard. A correctly timed Ronin guard opens a counter.

**Elemental specials.** A special costs 40 Ki and starts a 4-second player cooldown. Boss special cooldowns are 8, 7, 6, 5 and 4 seconds across arenas 1–5. Samurai throws Fire, Ronin fires Frost, and Ninja calls Lightning onto the opponent’s position. Bosses use a different element from yours alongside their signature moves. Frost briefly freezes on an unguarded hit. Further Frost hits cannot extend an active freeze or reapply it during the 2 seconds after thawing. Guard and dodge are available as soon as you thaw. Player Lightning, boss elemental specials and boss signature lightning warn for at least 0.9 seconds in arenas 1–2 and 0.6 seconds in arenas 3–5.

**Animal encounters.** One animal charges at a time, with a random 9–17 second wait between encounters. An arrow and a one-second warning marked **YOU** or **BOSS** identify the randomly chosen target. Jump or dodge to avoid a charge, or guard to reduce its damage. Ghost Foxes deal 8% of the target’s max HP and Moss Boars deal 10% before mitigation. Animal hits cannot knock out a fighter. Arenas 1–2 allow up to two Ghost Fox encounters per round. Arenas 3–5 allow up to three encounters with either species. New encounters stop with 10 seconds left on the round timer.

**Duel results.** Win two rounds to win the duel. Each round lasts up to 99 seconds. At timeout, the fighter with the higher remaining health percentage wins. An exact tie replays the round. Scoring uses remaining health in the deciding round, elapsed combat time, best combo across the match and a flawless bonus if the player never lost health. Animal damage affects remaining health and the flawless bonus. The results show the total animal hits on either fighter if any landed. A score of exactly 2,500 earns S. Campaign progress and settings save automatically in Godot’s `user://` directory.

## Checks and exports

Run the headless checks after importing assets. The simulator runs 200 seeded duels per sampled boss and prints win rates, fight lengths, animal hits and special usage.

```sh
godot --headless --path . --quit-after 360 -- --smoke-test
godot --headless --path . --script res://tests/arena_powers_test.gd
godot --headless --path . --script res://tests/simulate_balance.gd
```

Look for `Smoke checks passed` and `Arena power checks passed.` The smoke check uses a dedicated test save. See [PROGRESS.md](PROGRESS.md) for verification and outstanding playtests.

Export presets are included for Windows x86-64, universal macOS, and Linux x86-64. Install the Godot export templates for your editor version, create the directories below, and export the desired preset.

```sh
mkdir -p build/windows build/macos build/linux
godot --headless --path . --export-release "Windows"
godot --headless --path . --export-release "macOS"
godot --headless --path . --export-release "Linux"
```

See [credits](CREDITS.md) for artwork and audio provenance.
