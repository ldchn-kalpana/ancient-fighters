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

Press light again during a light attack to buffer the next strike. Chain up to three lights or finish with a heavy or a special. Specials cost 40 Ki. Samurai throws a Fire blast, Ronin fires a Frost projectile that briefly freezes on an unguarded hit, and Ninja calls Lightning onto the opponent’s position after a warning. Bosses use a different element alongside their signature moves. Ghost Foxes and Moss Boars sometimes appear at the edge of the arena and charge toward a randomly chosen fighter. Jump, dodge, or guard against the charge. Guard drains stamina, and a heavy attack can break a low-stamina guard. A correctly timed Ronin guard opens a counter.

At time-out, the fighter with the higher remaining health percentage wins. An exact tie replays the round. Scoring uses remaining health in the deciding round, elapsed combat time and best combo across the match, and a flawless bonus if the player never lost health. A score of exactly 2,500 earns S. Campaign progress and settings save automatically in Godot’s `user://` directory.

## Checks and exports

Run the built-in smoke check after importing assets.

```sh
godot --headless --path . --quit-after 360 -- --smoke-test
godot --headless --path . --script res://tests/arena_powers_test.gd
```

Look for the line beginning with `Smoke checks passed`. The check uses a temporary save dedicated to testing.

Export presets are included for Windows x86-64, universal macOS, and Linux x86-64. Install the Godot export templates for your editor version, create the directories below, and export the desired preset.

```sh
mkdir -p build/windows build/macos build/linux
godot --headless --path . --export-release "Windows"
godot --headless --path . --export-release "macOS"
godot --headless --path . --export-release "Linux"
```

See [credits](CREDITS.md) for artwork and audio provenance.
