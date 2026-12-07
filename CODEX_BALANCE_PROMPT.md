# Codex Prompts: Balance Elemental Powers and Animals (Godot 4)

Use one prompt per fresh Codex session. Commit to git after each one.
Start every session with: read `AGENTS.md` and `PROGRESS.md` first.

---

## Prompt A: Balance pass (numbers only)

```
Read AGENTS.md, PROGRESS.md, data/arena_powers.json, scripts/arena_powers.gd and tests/arena_powers_test.gd only.
Task: balance the elemental powers and animal encounters by editing data/arena_powers.json ONLY,
unless a rule below needs a small code change (list any code change before making it).

Rules to enforce:
1. Frost freeze: maximum freeze duration 1.2 s, then 2 s of freeze immunity for that fighter.
   A frozen fighter must be able to block once the freeze ends. No combo may chain into a second freeze.
2. Lightning: warning marker visible at least 0.9 s on levels 1-2, at least 0.6 s on levels 3-5.
3. Animals: max 3 encounters per round, minimum 9 s between encounters, none in the last 10 s of a round.
   Levels 1-2: only 1 animal type and max 2 per round.
4. Animal damage: 8% of max health on hit, reduced by block (same as normal block rule).
   Animals never kill a fighter on their own (leave at least 1 HP).
5. Elemental special: 40 Ki cost stays. Damage between 1.2x and 1.6x of a heavy attack.
   Cooldown 4 s so it cannot be spammed.
6. Boss elements: boss may cast at most once every 8 s on level 1, down to once every 4 s on level 5.

Keep all values in the JSON. Do not touch art, audio or unrelated files.
Update tests for rules 1, 3 and 4. Run the tests and the campaign smoke test.
Reply with a short before/after table of the changed numbers and test results (failures only).
```

---

## Prompt B: Scoring rule for animal damage

```
Read AGENTS.md, PROGRESS.md, scripts/battle.gd and the scoring script only.
Decision: damage from animals COUNTS toward remaining-health points and breaks the flawless bonus
(same as any other damage). Implement it consistently, add a test for each case:
animal hit breaks flawless, animal hit lowers health points, a fully dodged animal changes nothing.
Show the result screen line "Animal hits: N" only if N > 0.
Do not change any other scoring values.
```

---

## Prompt C: Headless simulation of balance

```
Read AGENTS.md, PROGRESS.md and tests/ only.
Create tests/simulate_balance.gd that runs 200 headless fights per sample boss
(1-1, 2-3, 3-5, 4-2, 5-5) with a simple scripted player (attacks, blocks 50% of the time, dodges animal warnings).
Print for each boss: win rate, average fight length, average animal hits taken, average specials used.
Targets: 1-1 win rate ~90%, 3-1 ~60%, 5-5 ~25%, average fight 30-90 s, animal hits under 1.5 per fight.
Then adjust numbers in the data JSON files only to reach the targets. Show the before/after table.
```

---

## Prompt D: Sounds and effects for new features

```
Read AGENTS.md, PROGRESS.md, scripts/audio_manager.gd (or equivalent) and the audio data file only.
Add sound events (use placeholder generated beeps if files are missing, never crash):
fire_cast, fire_hit, frost_cast, freeze_hit, freeze_end, lightning_warning, lightning_strike,
animal_appear, animal_warning_growl, animal_charge, animal_hit, animal_leave.
List the required file names in assets/audio/README.md. Do not download any files.
```

---

## Prompt E: Update the handoff files

```
Read AGENTS.md and PROGRESS.md only.
Update AGENTS.md to describe the Godot 4 / GDScript stack, the real folder layout, and the run/test commands.
Append to PROGRESS.md: what changed in this session, remaining TODOs, known bugs (max 5 lines).
Do not change anything else.
```

---

## Order to run
1. Prompt A, then play 10 minutes
2. Prompt B
3. Prompt C
4. Prompt D (once you have real sound files, ask Codex to map them)
5. Prompt E at the end of every session
