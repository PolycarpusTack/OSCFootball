# Status: the GPM backlog, the polish slices and a quality pass (2026-12-22)

## Where things stand

- **`feature/A-cup` has the 2026-12-22 quality pass** (`3104ab5`, `15f1685`) **and the review's
  fixes** (`dc714a7`, `6afc64f`, `30e6480`, `5d6d281`; all below), **not pushed**. `main`, `origin/main` and `origin/feature/A-cup` are at `f60a37a`.
- **Feature work is paused** (your decision, 2026-10-26). Done:
  - EPICs A–G of the player backlog (`docs/gpm/backlog-player.md`): cup, saves, Team
    Instructions, league season, injuries, replays, Tactic Slots;
  - polish slice 1, menus, fonts, commentary (`docs/gpm/backlog-polish.md`);
  - polish slice 2, the match engine for Pixel and 3D (`docs/gpm/backlog-polish.md`, ADR-005).
- **The reversed controls** (your playtest, 2026-12-22) are fixed and committed. The Controls screen had put
  player 1's up on ↓, which gave W to player 2's down; alone, player 1 moved with player 2's keys, so
  W went down. Alone he now has the arrows themselves (`human.gd`, `bind_inputs()`), and the screen says
  large that it's waiting for a key (`controls_menu.gd`).
- **The review's last three findings** (below) are fixed and committed.
- **Tests:** 48 tests in `game/tests/*_test.gd`. The last full run (2026-12-22, with the last three
  findings) passed 47, in about 6 minutes; `role_moves_test` still expected Brugge's old Pixel kit,
  was updated and then passed on its own. Run at most 2 Godot instances at a time (more has
  OOM-killed desktop apps).
- **Builds**, both from `5d6d281` (all of the below):
  - `build/OSCF.x86_64` started cleanly;
  - `build/OSCF.exe` has the same code, but has never been run (no Windows or Wine here).

  Both hold FIFA 96's assets: keep them private, never upload or share them. `build/` is
  git-ignored.
- **Another worktree** is at `~/Claude/oscf-c9` (branch `c9-balance`). It isn't from this work;
  leave it alone unless you say otherwise.

## The quality pass (2026-12-22)

| What | Where |
|---|---|
| Cup and season: a suspended or injured man is replaced in his own place, the rest of the team sheet stands; a match uses the saved formation; no RESTART MATCH in a competition | `lineup.gd`, `result_sim.gd`, `main.gd`, `pause_menu.gd` |
| A penalty with the keeper sent off: someone goes in goal | `main.gd`, `_cover_penalty()` |
| Dives go the way the keeper dives, in all three arts | `anim_library.gd`, `DIVES` |
| Changing PLAYERS while paused redraws at once; no turning on the spot when 3D comes back | `main.gd`, `redraw()`; `puppet.gd`, `put_away()` |
| Players flick straight back to the direction they left far less often | `footballer.gd`, `FACING_MIN` |
| The 3D model is one mesh on a skeleton: draw calls in a match 728 → about 90. The old model also started most animations in another one's pose | `footballer_gltf.py`, `kit3d.gdshader` |
| The shadow map is 2048 (was 4096), half its cost | `project.godot` |
| The referee is our figure in Rendered and 3D: card, pointing, whistle, walk. In Pixel he moves with the players' 12-frame animations in black, and stands and gestures in his own art. Standing players breathe (Rendered, 3D) | `footballer.py`, `footballer.gd`, `main.gd` |
| The build leaves out art the game doesn't load: 142 → 92 MB | `export_presets.cfg` |

## The review of structure and screens (2026-12-22)

Every screen was run and photographed: menus, cup, season, matches in each edition, indoor, two
players, pause, replay, full time.

**Fixed:**

| What | Where |
|---|---|
| A cup tie or a season's match you quit (menu or window) is lost 0-3 and saved so (your decision). Its cards and injuries count, its goals and ratings don't. F1 can't restart one | `main.gd`, `leave()` |
| Cup and season matches took the last friendly's options (indoors, 20-minute halves, no fouls). Now always outdoors with normal rules and no modifiers; the half length is picked on the setup screen and saved; the friendly's options come back afterwards | `main.gd`, `NORMAL_RULES`, `play_fixture()` |
| No way to the team sheet from a cup or season: now T (gamepad X), with who misses the next match marked OUT | `cup_screen.gd`, `season_screen.gd`, `team_manager.gd` |
| START on a save slot in use replaced it without asking: now it asks, "no" first | `cup_screen.gd`, `season_screen.gd` |
| Replays showed the live match's shot arrow, referee's view and mood, captain's C and prompts, floating where nobody stood; the "R" covered an energy bar | `replay.gd`, `_live_drawings()` |
| The intro video played again on every return to the title | `title.gd` |
| Knocked out in a semi-final, the bracket said "FINAL · KNOCKED OUT" | `cup.gd`, `last_human_round()` |
| Menu text showed through behind MOVES and CONTROLS; the player's face stuck out behind the full-time panel | `title.gd`, `main.gd` |
| TD-S3: `chaos_actions_test`'s random check is seeded; `instructions_test` averages 24 moments of play, not 6 | `game/tests/` |

**Speed: nothing worth changing.** Over 22 s of play each, Pixel had 1 frame of 8,120 later than
1/60 s, 3D 2 of 4,821 (one as the match opened). A physics tick takes about 1.4 of its 16.7 ms; the Chaos labels
0.1 and the AI's positions 0.26 of that, so caching them wouldn't show. Physics interpolation would
only help on a screen faster than 60 Hz. With a browser working hard alongside, 3D did drop to
about 54 frames a second on this laptop.

**The three findings left, now done** (you asked, 2026-12-22):

| What | Where |
|---|---|
| The match options, the player art, the sound and full screen are kept between launches, in `user://settings.cfg`. A cup's or season's rules are never saved as the friendly's. Sound and full screen are new: on the Controls screen and in the pause menu | `settings.gd`, `controls_menu.gd`, `pause_menu.gd` |
| The specials line is larger, in our font, on a dark strip. Player 2's is a list at the top right, clear of the pitch and the commentary | `chaos_actions.gd`, `update_labels()` |
| In Pixel, Club Brugge, Cercle and Charleroi have their own colour on the sleeves and sides, where FIFA 96's sprites put the second colour (black). Rendered and 3D are as they were | `team.gd`, `pixel_material()` |
| Gamepad: X on the title opens Controls, Y at full time plays the highlights, the right stick picks the Tactic Slot (← balanced, ↑ attack, ↓ defend, → all out) | `title.gd`, `main.gd`, `human.gd` |

**Found, not changed:** a long commentary line runs under the tactic name after the clock, further with
two players.

**Structure:** sound, with almost no unused code. Two things to tidy when next working there:
- `main.gd` has 2,809 of the 11,207 lines of script; its HUD (about 200 lines) is the easiest part
  to take out;
- the same background and label code is in five menu screens, and the cup and season screens each
  have their own save-slot choice.

## Done on 2026-10-26

| What | Where |
|---|---|
| EPIC F replays, EPIC G Tactic Slots | `docs/gpm/state/phase-F.md`, `phase-G.md` |
| Slice 1: fonts (OSCF Jersey + Pixelify for Pixel, Exo 2 for Rendered/3D), menu audit, about 2× commentary with serious and Chaos pools | `docs/gpm/state/phase-P1.md` |
| Slice 2: run/jog/walk no longer flicker (38 → 0 a player-minute) and pace with speed; facing hold; **3D edition** (PLAYERS: PIXEL / RENDERED / 3D), with our Blender footballer as glTF, posed from the same looks, so the match plays the same; a sprint pose driven by distance; blends; light and shadows | `docs/gpm/state/phase-P2.md` |
| Playtest fixes: the keeper's glued ball (his hold applied outside his box too), pale 3D players (sky-blue ambient), an indoor venue that is now a hall | `phase-P2.md`, "After your playtest" |

## Open / next

1. **Playtest the new build:**
   - the quality pass: the referee, the dives, cup and season line-ups, 3D;
   - the review's fixes: quitting a cup tie or a season's match, the team sheet (T) in a cup or
     season, replays, the bracket when you're knocked out;
   - the last three findings: the specials line, Brugge's Pixel shirt, a real gamepad (only tried with
     made-up button presses), the sound steps;
   - the keeper fix (carry it out of the box: you can pass, they can tackle);
   - the 3D colours;
   - the indoor hall;
   - the Windows .exe's first launch;
   - the keyboard specials (hold special + a button), untried since 2026-10-25;
   - injury rates.
2. **Possible slice 3 (3D polish):**
   - 3D players drawn larger, to match the sprites' screen size;
   - an outline;
   - keeper holds, get-ups, injuries and the trophy: FIFA 96 has 37 animations the game never
     plays. Each needs the game to play it first, then a pose.
3. **Technical debt:**
   - TD-S1: the facing still flicks back within 0.4 s 4.2 times a player-minute (was 7.2).
4. **Your decisions:**
   - the deviations listed in `docs/gpm/state/phase-*.md`, still awaiting your review;
   - manager mode, your answers to its questions (`docs/gpm/backlog-manager.md`);
   - F-5 (save a goal), on hold;
   - N-14 shielding: which key (`docs/gpm/backlog-player.md`);
   - whether features stay paused.
5. **Older, from 2026-10-21 (not rechecked since):**
   - tuning the ratings effects by feel;
   - the probe's `DECISIONS` list lacks "through ball";
   - unbuilt ratings ideas (shielding by strength, gkKicking distribution, …).

## How to work here

- **Branches and pushes:** work on a branch; commit only when asked, staging explicit paths
  (never `git add -A`). Push only when you say so, after checking that nothing from FIFA 96 or
  EA is in the push.
- **Godot:**
  - tests are `godot --headless --path game -s res://tests/<name>.gd`;
  - wrap them as `timeout 300 stdbuf -o0 -e0 godot ...`, or a hang shows no output;
  - after new class_names or assets, run `godot --headless --path game --import`.
- **Blender:**
  - the model: `blender -b -P tools/blender/footballer_gltf.py -- game/assets/models/footballer.glb`;
  - the Rendered sprites: `tools/blender/footballer.py`.
- **Builds:** `godot --headless --path game --export-release "Linux" ../build/OSCF.x86_64`
  (and `"Windows" ../build/OSCF.exe`).

## Pick-up prompt

Paste this into a new session in `~/Claude/Games/OSCF`:

```
Read STATUS.md in the repo root and pick up where we left off (2026-12-22: EPICs A–G, polish
slices 1–2, a quality pass and a review of every screen done).
1. Check git: feature/A-cup at 5d6d281 or later, tree clean; has it been pushed or merged to main yet?
2. If other Claude sessions are running (ListAgents), coordinate before touching the working
   tree. Leave ~/Claude/oscf-c9 alone.
3. Ask me what I found playtesting the new build (keeper, 3D colours, indoor hall, Windows
   .exe, keyboard specials), then which "Open / next" item to do:
   slice 3 (3D polish), the TD items, or one of my decisions (manager mode, F-5, N-14).
Run Godot tests at most 2 at a time. Push only when I say so.
```
