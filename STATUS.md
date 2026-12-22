# Status: the GPM backlog, the polish slices and a quality pass (2026-12-22)

## Where things stand

- **`feature/A-cup` has the 2026-12-22 quality pass** (`3104ab5`, `15f1685`) **and the review's
  fixes** (`dc714a7`, `6afc64f`, `30e6480`, `5d6d281`; all below), **not pushed**. `main`, `origin/main` and `origin/feature/A-cup` are at `f60a37a`.
- **Feature work is paused** (your decision, 2026-10-26; asked again on 2026-12-22, not answered yet). Done:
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

Checked against the code on 2026-12-22. The codes are the stories in `docs/gpm/backlog-player.md`,
`backlog-manager.md` and `backlog-polish.md`, which have the acceptance criteria. Sizes are the
plans' own: S, M, L.

**Proposed next, waiting for your yes:** your playtest, then N-1, N-2, N-7, N-4 and N-8. They're
features, so they need the pause lifted.

### 1. Playtest the new build

- the last three findings: the specials line, Brugge's Pixel shirt, the sound steps, a real gamepad
  (only tried with made-up button presses);
- the review's fixes: quitting a cup tie or a season's match, the team sheet (T) in a cup or season,
  replays, the bracket when you're knocked out;
- the quality pass: the referee, the dives, cup and season line-ups, 3D and its colours;
- the keeper fix (carry it out of the box: you can pass, they can tackle);
- injury rates (`Match.INJURY`, `SEVERE`, `INJURY_UNSEEN`), the indoor hall, the keyboard specials;
- the Windows .exe's first launch.

### 2. Your decisions

- Do features stay paused? Most of what follows depends on it.
- Manager mode's three questions: watch every match or also a text/radar view; single matches or a
  career; how much Chaos (`docs/gpm/backlog-manager.md`).
- N-14 shielding: which key.
- F-5, saving a goal to disk: on hold, because it's a large job.
- Push, and merge to `main`?
- The deviations listed in `docs/gpm/state/phase-*.md`, still awaiting your review.

### 3. Player backlog (A–G are done)

| Code | Still to build | Size |
|---|---|---|
| I | Two-legged cup ties | S |
| J | Weather and pitch condition | M |
| K | Difficulty levels; action/simulation switch | S |
| M-1 to M-4 | Game speed, radar, forfeit at 5 sent off, silver goal | S each |
| M-5, M-6 | Practice with best times; challenges | S each |
| M-7, M-8 | Restart formations; set-piece jobs | S each |
| M-9, M-10 | Idle animations (art first); an opening line by context | S each |
| N-1, N-2 | Rematch / swap sides; half-time panel | S each |
| N-3, N-4 | Strength bars on team select; shoot-out tally | S each |
| N-5 | Card chip by the player's name (the subs screen has it) | S |
| N-6, N-7 | Free-kick distance and landing ring; quick match and random clubs | S each |
| N-8 | Banners for hat-tricks, equalisers and so on (commentary only now) | S |
| N-9, N-10 | Off-screen arrow; ticker icons | S each |
| N-11, N-13 | Pre-match versus card; celebrations by context | S–M, M |
| N-12 | Pause menu hotkeys (the key hints are done) | S |
| N-14 | Shielding (needs your key) | S–M |
| O-1 to O-3 | Big ball, invisible walls outdoors, laser ball | S each |
| O-4 | Chaos cards for two players | S |
| O-5 | More Chaos commentary (partly there) | S |
| H, L | Crowd chants, spoken commentary: hold, they need your own recordings | S–M, L |

### 4. Manager mode (nothing built; planned after I and J)

- **Ready:** MA managed match, MB shouts, MC player instructions, MD opposition report, ME form and
  morale, MF board confidence (not the sack), MG manager roles.
- **Waiting for your answers:** MH called specials, MI cards, MJ touchline ban, MK half-time talk, ML
  career.

### 5. Possible slice 3 (3D polish)

- 3D players drawn larger, to match the sprites' screen size; an outline;
- keeper holds, get-ups, a limp and the trophy: FIFA 96 has 37 animations the game never plays. Each
  needs the game to play it first, then a pose.

### 6. Only in the older plan (`ROADMAP.md`, `IDEAS_TO_IMPLEMENT.md`)

- **Matches:** the best free-kick taker takes them (now the nearest man); indoors, smaller goals,
  rolling subs, a wall-pass special.
- **Competitions:** group stages, qualifying rounds, the shoot-out as its own mode.
- **Chaos:** C.9, a balance pass from playtests; C.8, own art for the moves that borrow standard
  animations. Four drawn moves are unused: Elastic Save, Rubber Boot, Rising Steal, Flying Intercept.
- **Atmosphere:** music beyond the title screen, fireworks and flags, more stadiums and pitches.
- **Settings:** gamepad rebinding, HUD toggles, passing and shooting assists.
- **Modifiers:** big heads, curve ball.
- **Before the game could be shared:** replace FIFA 96's grass, net, stands, some boards, sounds and
  Pixel players; decide separately about the EA ratings, photos, crests and real names.

### 7. Small fixes and technical debt

- A long commentary line runs under the tactic name after the clock.
- A crash or a killed process mid-match keeps the save from before it, so that match can be replayed
  instead of being lost 0-3.
- TD-S1: the facing still flicks back within 0.4 s 4.2 times a player-minute (was 7.2).
- The TACTICS page's pitch drawing doesn't show what the instructions do.
- Out of date: "Known simplifications" in `README.md` and `game/README.md` (the wall, advantage,
  cards and offside exist), and some statuses in `ROADMAP.md` (volume, the indoor hall).
- `main.gd` is large; its HUD is the easiest part to take out (see "Structure" above).
- The engine probe's `DECISIONS` list lacks "through ball".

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
slices 1–2, a quality pass, a review of every screen and all its findings are done and built).
1. Check git: feature/A-cup at 035ba6b or later; at most STATUS.md uncommitted. Has it been pushed or
   merged to main yet?
2. If other Claude sessions are running (ListAgents), coordinate before touching the working
   tree. Leave ~/Claude/oscf-c9 alone.
3. Ask me what I found playtesting the build ("Open / next", 1) and fix that first.
4. Then ask whether features are still paused. If not, the proposal is N-1 (rematch / swap
   sides), N-2 (half-time panel), N-7 (quick match, random clubs), N-4 (shoot-out tally) and
   N-8 (banners), from docs/gpm/backlog-player.md: a failing test first, one story at a time.
   If they are, offer the small fixes ("Open / next", 7) or slice 3 (5).
Run Godot tests at most 2 at a time. Commit and push only when I say so.
```
