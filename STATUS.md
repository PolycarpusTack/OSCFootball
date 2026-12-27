# Status: both lines of work merged, the review's six bugs fixed (2026-12-27)

## Where things stand

- **Two lines of work are now one**, on `main` and on GitHub since 2026-12-27 (`06266b8`, also the branch
  `merge/A-cup-into-zonder-fifa96`): `claude/start-zonder-fifa96` as of `3f0d3f3` (2026-12-26: playing
  without FIFA 96's files, the new menus, the manager match, the new 3D motion) with
  `feature/A-cup` (`46db745`, 2026-12-22: the quality pass and the review's fixes) brought into it. Both
  branches are as they were.
- **The six bugs from the review of 2026-12-26 are fixed**, on `main` too: see "The six bugs" below.
- **Where both had done the same thing**, the first one's version stands (menus, line-up of a side with
  men missing, the title's intro). From the second came what it alone had: see "The quality pass" and
  "The review" below.
- **Not brought over:** T for the team sheet in a cup or season ("Line-up" on their screens does it), the
  single volume (there are three), and the player art and volume saved by the build of 2026-12-22 (set them once more).
- **Feature work is paused** (your decision, 2026-10-26; asked again on 2026-12-22, not answered yet;
  the branch of 2026-12-25 did add features). Done:
  - EPICs A–G of the player backlog (`docs/gpm/backlog-player.md`): cup, saves, Team
    Instructions, league season, injuries, replays, Tactic Slots;
  - polish slice 1, menus, fonts, commentary (`docs/gpm/backlog-polish.md`);
  - polish slice 2, the match engine for Pixel and 3D (`docs/gpm/backlog-polish.md`, ADR-005).
- **Tests:** all 58 pass, both without FIFA 96's files (as GitHub has it) and with them. `air_test` and
  `solid_test` can fail by chance (7). In the Pixel edition a match starts with a few harmless `"fd" is null` font errors,
  as it did on `claude/start-zonder-fifa96`.
- **Builds**, both of 2026-12-27 from `d695b84`, with everything above:
  - `build/OSCF.x86_64` starts cleanly and plays in all three player arts;
  - `build/OSCF.exe` has the same code, but has never been run (no Windows or Wine here).

  The builds of 2026-12-22 (`5d6d281`) are in `build/old-2026-12-22/`.

  Both hold FIFA 96's assets: keep them private, never upload or share them. `build/` is
  git-ignored.
- **Another worktree** is at `~/Claude/oscf-c9` (branch `c9-balance`). It isn't from this work;
  leave it alone unless you say otherwise. Its branch and its loose files (`game/balance.gd`, the art prompts in
  `game/brand/sprites/chaos_actions/`) are in `main` too. Git doesn't work inside it: it points to the project's old folder.

## The six bugs (2026-12-27)

| Bug | Now | Test |
|---|---|---|
| A full disk destroyed the save | The new save is read back before it replaces the old one. The cup's and the season's screen say so in red when a save fails (they said "it's saved") | `save_test`, `competition_screens_test` |
| A man sent off stayed in the wall | He leaves it, and the others close up | `wall_test` |
| An advantage outlived a penalty; a second advantage lost the first one's card | A penalty ends the advantage; both cards come at the stoppage | `discipline_test` |
| A card held back was lost at full time | It's shown at the end, golden goal and shoot-out too | `discipline_test` |
| Two injuries opened two substitution screens | One | `injury_test` |
| Two men of one club with the same name shared their bans, goals and cards | Both go by their full names (`Lineup.tell_apart`). In a season saved before, what stood under the shared name stays under it: a ban lapses | `lineup_test` |

## Done 2026-12-25 and 26 (branch `claude/start-zonder-fifa96`)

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

**Seen, not fixed:**
- PIXEL and RENDERED still give a different match from the same seed when FIFA 96's files are there.


## The quality pass (2026-12-22, branch `feature/A-cup`)

| What | Where |
|---|---|
| Cup and season: a suspended or injured man is replaced in his own place, the rest of the team sheet stands; a match uses the saved formation; no RESTART MATCH in a competition | `lineup.gd`, `result_sim.gd`, `main.gd`, `pause_menu.gd` |
| A penalty with the keeper sent off: someone goes in goal | `main.gd`, `_cover_penalty()` |
| Dives go the way the keeper dives, in all three arts | `anim_library.gd`, `DIVES` |
| Changing PLAYERS while paused redraws at once; no turning on the spot when 3D comes back | `main.gd`, `redraw()`; `puppet.gd`, `put_away()` |
| Players flick straight back to the direction they left far less often | `footballer.gd`, `FACING_MIN` |
| The 3D model is one mesh on a skeleton: draw calls in a match 728 → about 90. The new body and motion of 2026-12-25 are exported that way too | `footballer_gltf.py`, `kit3d.gdshader` |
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
| Cup and season matches took the last friendly's options (indoors, 20-minute halves, no fouls). Now always outdoors with normal rules and no modifiers; the half length is picked with the club and saved; the friendly's options come back afterwards | `main.gd`, `NORMAL_RULES`, `play_fixture()` |
| START on a save slot in use replaced it without asking: now it asks, "no" first | `competition_menu.gd` |
| Replays showed the live match's shot arrow, referee's view and mood, captain's C and prompts, floating where nobody stood; the "R" covered an energy bar | `main.gd`, `show_replay()` |
| Knocked out in a semi-final, the cup's screen named the final | `cup.gd`, `last_human_round()` |
| The player's face stuck out behind the full-time panel | `main.gd` |
| TD-S3: `chaos_actions_test`'s random check is seeded; `instructions_test` averages 24 moments of play, not 6 | `game/tests/` |

**Speed: nothing worth changing.** Over 22 s of play each, Pixel had 1 frame of 8,120 later than
1/60 s, 3D 2 of 4,821 (one as the match opened). A physics tick takes about 1.4 of its 16.7 ms; the Chaos labels
0.1 and the AI's positions 0.26 of that, so caching them wouldn't show. Physics interpolation would
only help on a screen faster than 60 Hz. With a browser working hard alongside, 3D did drop to
about 54 frames a second on this laptop.

**The three findings left, now done** (you asked, 2026-12-22):

| What | Where |
|---|---|
| The quick match's rules, Chaos or Classic and full screen are kept between launches too, in `user://settings.cfg`. A cup's or season's rules are never saved as the quick match's | `game_settings.gd`, `settings_menu.gd`, `rules_menu.gd` |
| The specials line is larger, in our font, on a dark strip, at the bottom over the prompts; with two players each has his half | `chaos_actions.gd`, `update_labels()` |
| In Pixel, Club Brugge, Cercle and Charleroi have their own colour on the sleeves and sides, where FIFA 96's sprites put the second colour (black). Rendered and 3D are as they were | `team.gd`, `pixel_material()` |
| Gamepad: A starts a new key on the Controls page, Y at full time plays the highlights, the right stick picks the Tactic Slot (← balanced, ↑ attack, ↓ defend, → all out) | `controls_menu.gd`, `main.gd`, `human.gd` |

## Done on 2026-10-26

| What | Where |
|---|---|
| EPIC F replays, EPIC G Tactic Slots | `docs/gpm/state/phase-F.md`, `phase-G.md` |
| Slice 1: fonts (OSCF Jersey + Pixelify for Pixel, Exo 2 for Rendered/3D), menu audit, about 2× commentary with serious and Chaos pools | `docs/gpm/state/phase-P1.md` |
| Slice 2: run/jog/walk no longer flicker (38 → 0 a player-minute) and pace with speed; facing hold; **3D edition** (PLAYERS: PIXEL / RENDERED / 3D), with our Blender footballer as glTF, posed from the same looks, so the match plays the same; a sprint pose driven by distance; blends; light and shadows | `docs/gpm/state/phase-P2.md` |
| Playtest fixes: the keeper's glued ball (his hold applied outside his box too), pale 3D players (sky-blue ambient), an indoor venue that is now a hall | `phase-P2.md`, "After your playtest" |

## Open / next

Checked against the code on 2026-12-22; 1, 2 and 4 to 8 brought up to date with the merge (2026-12-27),
the table in 3 not checked again. The codes are the stories in `docs/gpm/backlog-player.md`, `backlog-manager.md` and `backlog-polish.md`, which have the acceptance criteria. Sizes are the
plans' own: S, M, L.

**Proposed next, waiting for your yes:** your playtest, then N-1, N-2, N-7, N-4 and N-8. They're
features, so they need the pause lifted.

### 1. Playtest (the builds of 2026-12-27)

- the new menus, with a real gamepad too (only tried with made-up button presses);
- the manager match: its prices, odds and times are first guesses; highlights only and the crowd sound,
  which nobody has listened to yet; the player jobs;
- the 3D players' new body and motion; the grass, nets and stands;
- the specials line, Brugge's Pixel shirt, the three volumes;
- quitting a cup tie or a season's match, replays, the cup when you're knocked out;
- the quality pass: the referee, the dives, cup and season line-ups, 3D and its colours;
- the keeper fix (carry it out of the box: you can pass, they can tackle);
- injury rates (`Match.INJURY`, `SEVERE`, `INJURY_UNSEEN`), the indoor hall, the keyboard specials;
- the Windows .exe's first launch.

### 2. Your decisions

- Do features stay paused? Most of what follows depends on it.
- Manager mode after the one match: a career, or not (`docs/gpm/backlog-manager.md`).
- N-14 shielding: which key.
- F-5, saving a goal to disk: on hold, because it's a large job.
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

### 4. Manager mode (one match is built)

- **Built:** MA managed match (but seeing only the result), MB shouts, MC-1 player jobs, MH called specials,
  MI cards, MJ touchline ban, MK half-time talk.
- **Not built:** the rest of MC, MD opposition report, ME form and morale, MF board confidence (not the
  sack), MG manager roles, MK's dilemmas. ML career waits for your answer.

### 5. Possible slice 3 (3D polish)

- an outline (not needed so far: the larger bodies stand out);
- a limp and the trophy: FIFA 96 has animations the game never plays (`Puppet.NEAREST` has the
  stand-ins, TD-S2). Each needs the game to play it first, then a pose.

### 6. Only in the older plan (`ROADMAP.md`, `IDEAS_TO_IMPLEMENT.md`)

- **Matches:** the best free-kick taker takes them (now the nearest man); indoors, smaller goals,
  rolling subs, a wall-pass special.
- **Competitions:** group stages, qualifying rounds, the shoot-out as its own mode.
- **Chaos:** C.9, a balance pass from playtests; C.8, own art for the moves that borrow standard
  animations (the prompts are ready in `game/brand/sprites/chaos_actions/`). Four drawn moves are unused: Elastic Save, Rubber Boot, Rising Steal, Flying Intercept.
- **Atmosphere:** music beyond the title screen, fireworks and flags, more stadiums and pitches.
- **Settings:** gamepad rebinding, HUD toggles, passing and shooting assists.
- **Modifiers:** big heads, curve ball.
- **Before the game could be shared:** it runs without any of FIFA 96's files, on our own art, sound and
  made-up players, so a build made without them would do; decide separately about the EA ratings,
  photos, crests and real names.

### 7. Small fixes and technical debt

- A crash or a killed process mid-match keeps the save from before it, so that match can be replayed
  instead of being lost 0-3.
- Quitting a match from the pause menu with a full disk: the loss isn't saved and nobody is told, so the match
  can be replayed.
- TD-S1: the facing still flicks back within 0.4 s 4.2 times a player-minute (was 7.2).
- The TACTICS page's pitch drawing doesn't show what the instructions do.
- Out of date: "Known simplifications" in `README.md` and `game/README.md` (the wall, advantage,
  cards and offside exist), and some statuses in `ROADMAP.md` (volume, the indoor hall).
- `main.gd` is large (3,083 of the 14,374 lines of script).
- `air_test` fails by chance about 1 time in 25: its winger may pass instead of cross. So does `solid_test`, about
  1 time in 30, with or without FIFA 96's files: its match isn't seeded, and now and then the ball isn't on the keeper's foot as he punts.
- `game/balance.gd` (C.9: `SEED=1 GAMES=1 godot --headless --path game --fixed-fps 60 -s res://balance.gd`) stops at once:
  it reads the teams a frame too early. An `await process_frame` after its `add_child` puts it right.
- The engine probe's `DECISIONS` list lacks "through ball".

## How to work here

- **Branches and pushes:** work on a branch; commit only when asked, staging explicit paths
  (never `git add -A`). Push only when you say so, after checking that nothing from FIFA 96 or
  EA is in the push.
- **Godot:**
  - tests are `godot --headless --path game -s res://tests/<name>.gd`, with `--fixed-fps 60` when the
    test's first lines say so;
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
Read STATUS.md in the repo root and pick up where we left off (2026-12-27: both lines of work merged into
main, the review's six bugs fixed there).
1. Check git: is main pushed, and did claude/start-zonder-fifa96 get anything after 3f0d3f3?
2. If other Claude sessions are running (ListAgents), coordinate before touching the working
   tree. Leave ~/Claude/oscf-c9 alone.
3. Ask me what I found playtesting the build ("Open / next", 1) and fix that first.
4. Then ask whether features are still paused. If not, the proposal is N-1 (rematch / swap
   sides), N-2 (half-time panel), N-7 (quick match, random clubs), N-4 (shoot-out tally) and
   N-8 (banners), from docs/gpm/backlog-player.md: a failing test first, one story at a time.
   If they are, offer the small fixes ("Open / next", 7) or slice 3 (5).
Run Godot tests at most 2 at a time. Commit and push only when I say so.
```
