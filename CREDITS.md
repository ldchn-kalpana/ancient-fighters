# Ancient Fighters credits

| Assets | Source |
| --- | --- |
| Five arena backgrounds in `assets/*.webp` | Original artwork generated for Ancient Fighters with OpenAI ImageGen. |
| Samurai, Ninja, and Ronin sprites in `assets/*.png` and `assets/poses/` | Original artwork generated for Ancient Fighters with OpenAI ImageGen. |
| 25 boss sprites and portraits in `assets/bosses/` | Original artwork generated for Ancient Fighters with OpenAI ImageGen. Used by campaign encounter order. |
| Music and sound effects | Original procedural synthesis in `scripts/sound.gd` using Godot’s audio API. |
| `assets/fight.wav` | Spoken “Fight!” generated with the macOS speech synthesizer for the in-game announcer. |
| Interface type | Uses installed system fonts and the Godot fallback font. No system font files are included in the project. |

Godot is distributed under the [MIT License](https://godotengine.org/license/).

## ImageGen prompt set

- Bamboo Forest. Wide 16:9 fighting arena with dense bamboo receding into fog, a distant vermilion sun, ochre parchment, muted pine green, and level ground across the bottom quarter.
- Mountain Shrine, Burning Village, Frozen Castle, Shogun’s Palace. Wide hand-painted sumi-e game stages with a flat foreground and no figures or interface. Environments feature a foggy mountain torii, an abandoned village with embers, a snow-covered castle, and a pillared throne hall beneath the moon.
- Player portraits. Three transparent side-view duelists in red lacquer samurai armor, midnight teal shinobi clothing, and ochre ronin clothes with a straw hat. Complete costumes and weapons with sumi-e ink outlines and watercolor shading.
- Player action atlas. Six columns of stride, jump, crouched guard, thrust, overhead wind-up, and horizontal swing for each of the three player costumes. Each cell holds a full right-facing figure on transparency.
- Campaign bosses. Twenty-five right-facing Japanese folklore and martial-arts duelists on a transparent five-by-five sprite atlas in campaign order, with individualized silhouettes, costume colors, and weapons.
