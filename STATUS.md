# Status: the GPM backlog and the polish slices (2026-10-26), six fixes (2026-12-25)

## Where things stand

- **`main` = `origin/main` = `feature/A-cup` = `origin/feature/A-cup` = `b53de87`** (pushed).
  Working tree clean.
- **`claude/start-zonder-fifa96`** (from `f60a37a`, pushed, not merged; no pull request) holds the
  fixes, the new menus and our own sound and stadium: see "Done 2026-12-25". The builds below don't have them.
- **Feature work is paused** (your decision, 2026-10-26). Done:
  - EPICs A–G of the player backlog (`docs/gpm/backlog-player.md`): cup, saves, Team
    Instructions, league season, injuries, replays, Tactic Slots;
  - polish slice 1, menus, fonts, commentary (`docs/gpm/backlog-polish.md`);
  - polish slice 2, the match engine for Pixel and 3D (`docs/gpm/backlog-polish.md`, ADR-005).
- **Tests:** 57 tests in `game/tests/*_test.gd`. On `main` with the real files the last full run
  passed 44 of 45; the failure, `chaos_actions_test`, is a random check that passed 3 times alone
  (TD-S3). On this branch, without FIFA 96's files, the last full run passed 55 of 55: 53 in
  one go, `frame_rate_test` alone afterwards, and `pause_test` after a fix to the test itself (it took a
  free kick just after the pause for a clock that had stopped).
  Two more failed now and then because of their own set-up, not the game: `controls_test` (15 of 70; the
  other players got into the duels it checks) and `classic_test` (5 of 63; the shooter was still kicking).
  Mended, with the same checks: 176 of 176 and 131 of 131.
  With the player jobs 55 of 56 passed in one go (`pause_test` and `move_list_test` after their keys followed
  the new row in the pause menu). The other, `air_test`, fails about 1 time in 25: its winger may pass
  instead of cross. Not new: with the same random seed it fails the same way before the manager match. Not mended yet.
  With highlights only all 57 passed (56 in one go, `frame_rate_test` alone).
  `frame_rate_test` can't run under `--fixed-fps`, and wants the machine to itself.
  Run at most 2 Godot instances at a time (more has OOM-killed desktop apps).
- **Builds**, both from `b53de87`:
  - `build/OSCF.x86_64` started cleanly;
  - `build/OSCF.exe` is untested (no Windows or Wine here).

  Both hold FIFA 96's assets: keep them private, never upload or share them. `build/` is
  git-ignored.
- **Another worktree** is at `~/Claude/oscf-c9` (branch `c9-balance`). It isn't from this work;
  leave it alone unless you say otherwise.

## Done 2026-12-25 (branch `claude/start-zonder-fifa96`)

| What | How |
|---|---|
| The game starts without FIFA 96's files | Our own Rendered / 3D players and our own pitch, stadium and net (now also with the files there); no PIXEL art to choose then; without `squads.json` made-up players (`PlaceholderSquads`). See `game/README.md` |
| The frame rate no longer changes the match | The wind-up of a kick, the keeper's dive at a penalty and the Thunder Strike's slow motion count physics steps. Guard: `frame_rate_test` (30, 60 and 120 fps) |
| Away fixtures are played away | `Match.human_away`; the pitch has the clubs as in the fixture. Guard: `away_test` |
| Your line-up stays yours | `play_fixture` takes the saved formation too; `Lineup.checked` replaces only the players who are missing. The default eleven does the same, so a banned keeper no longer puts the right back in goal. Guard: `lineup_test` |
| Two men on one spot no longer break the match | `AI.defend_spot` divided by zero there and the defender's position became NaN. Guard: `ratings_test` |
| A goal kick goes past the man in its way | The keeper drove it low, straight at a striker waiting outside the box, who shot it back. Now he turns it up to 40° to get it past an opponent within 20 m (`_past_the_nearest`); aimed with the stick, it goes where you aim. Guard: `smoke_test` |
| Our own sound without FIFA 96's files | Kick, pass, bounce, whistles, roar, "ooh" and a 24 s crowd loop, made by `tools/make_sounds.py` into `game/brand/sounds/`: the ball and whistle worked out, the crowd mixed from three CC0 recordings (`tools/sounds/README.md`), after the worked-out one sounded like the sea. FIFA 96's still play when they're there. Guard: `sound_test`. The second crowd is not judged by ear yet: listen and say what to change |
| Names from Wikidata, on request | Settings, Player names (`NamesMenu`, `WikidataNames`): made-up names stay the default, the import is kept in `user://names.json`. Tried for real on 2026-12-25: 224 of 414 names in a second. Guard: `names_test` (no network) |
| Manager match, one match | From the title (`Match.managed`, `Dugout`, `ManagerBar`, `MatchText`): the AI plays your side, you shout, call specials, play dirty tricks, argue, talk at half-time, change speed, read it as text or take over. See `game/README.md`. Other matches are step for step what they were (two seeded matches compared). Not built: the career, the result-only way to watch, scouting report. The prices, odds and times are first guesses: play it and say what's too strong. Guards: `manager_match_test`, `manager_full_time_test` |
| Highlights only (MA-3) | A manager match unseen at 8 times the speed, in words, with each goal, save, shot on the frame and penalty shown from its build-up (`Match.View`, `Replay`): 3 to 8 of them in four matches, about 1.5 minutes a match. Skipped or not, the match stays step for step the same. In every replay the captain's C, the referee's meters and the aim arrows no longer float about, and H at full time shows the clock and score of then, with sound. Nobody has listened to it yet. Guard: `manager_highlights_test` |
| Player jobs (MC-1) | Per man: get forward, stay back or a free role (`Team.JOBS`), on the line-up (saved) and in any match (`JobsMenu`: pause menu, manager's bar), where he can also mark an opponent. In open play a right back told to get forward stands 7 m further up when his side has the ball, told to stay back 8 m deeper. The CPU's side gives no jobs yet. Without jobs a match is step for step what it was (two seeded matches). How it feels is for you to judge. Guard: `jobs_test` |
| Grass, nets, stands | The pitch per pixel (`ground.gdshader`), supporters in rows that jump at a goal (`terrace.gdshader`), a net on a frame that bulges, boards with the clubs' names. FIFA 96's grass, net and stand textures aren't used any more, its boards are. Costs about a third more than before on a software renderer (25 against 18 ms a frame); not measured on a graphics card. Guard: `stadium_test` |
| UX round: match and menus | `Scoreboard`; prompts and specials together at the bottom; the referee's view fades out. Every menu on `MenuFrame`: same place for name and keys, options in rows. |
| New menu structure, step 1 | Title as a list (Continue, Quick match, Cup and season, How to play, Settings); one quick match screen instead of clubs, team sheet and match options in a row; the rules a step behind it. Kick-off is two screens from the title and takes the saved team sheet. One list (`MenuList`) for keys, gamepad and mouse. The font is Antonio, for Tungsten Semibold (commercial: your own copy goes in `game/fonts/`, tried only with another font under that name). Guard: `menu_test` |
| New menus, step 2 | Settings in pages (picture and sound, controls, names), over the title and the pause menu, kept in `user://settings.cfg`. A volume each for music, crowd and effects (`GameSettings`: audio buses). The pause menu as a list, with the match in view beside it. The moves' pages as tabs. Nobody has listened to the volumes yet: only measured. Guard: `settings_test` |
| New menus, step 3 | Cup and season on one screen (`CompetitionMenu`); both show your next match first (`CompetitionScreen`), the rest on pages. The line-up in four pages, saved as you change it, also from a cup or season, where it shows who can't play. Substitutions in the same rows. Guard: `competition_screens_test`. The menu proposal is done. Nobody has tried a real gamepad yet |
| Simulating your match uses your line-up | It played the club's default eleven, and a banned man shifted the others along. Now as on the pitch (`ResultSim.eleven`). Guard: `result_sim_test` |
| Two tests that failed by chance | `rules_test` had the keeper pass while he was still in his previous kick, and minded a foul elsewhere on the pitch; `chaos_actions_test` (TD-S3) gave the AI too few chances to dive. What they demand hasn't changed |
| 3D players: smoother and more natural | A new body and new motion (`tools/blender/footballer_gltf.py`, now also without Blender: `pip install bpy numpy`), 1.2× life size; run, jog and walk with feet that stay put; actions flow into one another; real heading, lean, eyes on the ball; breathing, a keeper on his toes, the referee's gestures (`Puppet`). Joints jumping over 0.7 rad in a picture: 131 → 0.2 a player-minute. Two old faults fixed: a joint held still in an animation lost its pose, and an action flashed its first pose at its end. Posing 23 bodies costs 0.8 ms (was 0.4). Guard: `solid_test` |
| 3D: the ball in the hands, and getting up | A keeper holds the ball at his chest, also after a dive, and volleys it out of his hands; a thrower's ball shows (it didn't in 3D); players get up off their front, back or side. Only for the eye: same seed, same match (`Puppet`, `Ball.hold_puppet`). Guard: `solid_test` |
| Fouls off: a dive gets nobody a free kick | The referee waves play on and the AI doesn't try it (`Match.dive`). It could still be bought, which failed `options_test` now and then |

**Not checked:** a match with FIFA 96's real files. They weren't there; stand-in files under the
same names gave the same match before and after. Run the tests once with the real files.

**Seen, not fixed:**
- PIXEL and RENDERED still give a different match from the same seed when FIFA 96's files are there.

## Done 2026-10-26

| What | Where |
|---|---|
| EPIC F replays, EPIC G Tactic Slots | `docs/gpm/state/phase-F.md`, `phase-G.md` |
| Slice 1: fonts (OSCF Jersey + Pixelify for Pixel, Exo 2 for Rendered/3D), menu audit, about 2× commentary with serious and Chaos pools | `docs/gpm/state/phase-P1.md` |
| Slice 2: run/jog/walk no longer flicker (38 → 0 a player-minute) and pace with speed; facing hold; **3D edition** (PLAYERS: PIXEL / RENDERED / 3D), with our Blender footballer as glTF, posed from the same looks, so the match plays the same; a sprint pose driven by distance; blends; light and shadows | `docs/gpm/state/phase-P2.md` |
| Playtest fixes: the keeper's glued ball (his hold applied outside his box too), pale 3D players (sky-blue ambient), an indoor venue that is now a hall | `phase-P2.md`, "After your playtest" |

## Open / next

1. **Playtest the new build:**
   - the keeper fix (carry it out of the box: you can pass, they can tackle);
   - the 3D colours;
   - the indoor hall;
   - the Windows .exe's first launch;
   - the keyboard specials (hold special + a button), untried since 2026-10-25;
   - injury rates.
2. **Possible slice 3 (3D polish):**
   - an outline (not needed so far: the larger bodies stand out);
   - poses for the FIFA 96 animations that show a stand-in (`Puppet.NEAREST`);
   - the referee's card itself, in his hand;
   - frame times measured on a quiet machine. The last 3D median was 5.7–8.9 ms, but the
     machine was swapping.
3. **Technical debt:**
   - TD-S1: the facing still flickers 4.1 a player-minute;
   - TD-S2: `Puppet.NEAREST` stand-ins.
4. **Your decisions:**
   - the deviations listed in `docs/gpm/state/phase-*.md`, still awaiting your review;
   - manager mode after the one match: a career, or not (`docs/gpm/backlog-manager.md`);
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

Paste this into a new session in `~/Claude/Fifa 96`:

```
Read STATUS.md in the repo root and pick up where we left off (2026-10-26: EPICs A–G and
polish slices 1–2 done, playtest fixes in, all pushed at b53de87).
1. Check git: main and feature/A-cup at b53de87 or later, level with origin; tree clean.
   The six fixes of 2026-12-25 are on claude/start-zonder-fifa96: merged yet?
2. If other Claude sessions are running (ListAgents), coordinate before touching the working
   tree. Leave ~/Claude/oscf-c9 alone.
3. Ask me what I found playtesting the new build (keeper, 3D colours, indoor hall, Windows
   .exe, keyboard specials), then which "Open / next" item to do: slice 3 (3D polish),
   the TD items, or one of my decisions (manager mode, F-5, N-14).
Run Godot tests at most 2 at a time. Push only when I say so.
```
