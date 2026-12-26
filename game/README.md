# FIFA 96 Bananas (Godot 4.7)

A new football game built on the original FIFA 96 assets. Personal project: the art,
audio and data belong to EA, so don't distribute it with them.

**It plays without them.** A fresh clone holds none of EA's files. Import it once
(`godot --headless --path game --import`) and start it. What stands in for them:

| Missing | Instead |
|---|---|
| FIFA 96's player sprites | our RENDERED and 3D players; the Player art setting leaves Pixel out |
| advertising boards | our own (`tools/make_boards.py`). Grass, nets and stands are our own either way (`stadium.gd`, `stadium_art.gd`) |
| sound effects, the crowd | our own, made by `tools/make_sounds.py` (`brand/sounds/`); the crowd from CC0 recordings (`tools/sounds/`) |
| `data/squads.json` (EA's names and ratings) | made-up players, the same ones every time (`placeholder_squads.gd`) |
| crests, portraits | nothing in their place |

**Real names, if you want them.** The made-up players can get real names: Settings, Player names on
the title screen, then Import real names. The game asks Wikidata (wikidata.org, CC0) who plays for the 18 clubs and keeps
the answer on your computer (`user://names.json`); nothing is fetched before you ask, and no real name
is in the repository. Only names change, not ratings or looks. Wikidata isn't complete: in December
2026 it gave 224 of the 414 players a name, from 2 (Beveren, La Louvière) to 22 (Union). "Back to made-up
names" undoes it. Saved cups and seasons follow. With `data/squads.json` there the option is gone.

Each file is looked for on its own: with the originals built ("Rebuilding the assets") the game
uses them as before.

Current state: the 18 clubs of the **Jupiler Pro League** (`data/league.json`): pick player 1's
club and the opponent (AI, or player 2) on the quick match screen. 11 a side, 4-4-2, two halves,
in FIFA 96's 3D "Virtual Stadium" (stands filled with the two clubs' own supporters, the home
fans on the long side and the far end and the away fans behind the left goal; advertising boards, nets) seen from a
side-on TV camera; the boards that advertised the original game show OSCF (Old Skool Crazy
Football) instead. Boots with the PTE (Polycarpus Tack Experiments) intro video and its end
card (any key skips), then the OSCF title screen with the title music and a menu: **Continue** (the
last save, once there is one), **Quick match**, **Manager match**, **Cup and season** (new, or load a save), **How to
play** (every move) and **Settings** (player art, replays, full screen, sound, controls, player names). In every menu ↑/↓
choose, ←/→ change, Space goes on, Tab turns the page and Esc goes one step back; the mouse and a
gamepad (d-pad, A, B, LB/RB) work too. A match is **Chaos Football** (energy bars and super-shots, the
default) or **Classic Football** (plain FIFA 96 rules: same players, ball and AI, no energy, combos
are just shots), for 1 or 2 players.

**Cup and season** has a page each for a new season, a new cup and the 3 save slots (Load). You pick your
club, the half length and the slot; the choice says what is in it, and Start asks before it replaces that. What you started shows your next match first, with
Play, your line-up, how you stand and who is suspended or injured; Tab turns to the rest. At full time
Space takes the result back there. It's saved every time it shows, and Continue picks the last one up
again. Esc goes to the title; the save stays.
- Matches are always played outdoors with offside, fouls, cards and injuries on, a normal referee and
  no Chaos extras, whatever your last quick match had. Its rules come back when you leave the competition.
- A match left before its end is lost 0-3 and saved so, whether you quit from the pause menu or close
  the window. Its cards and injuries count; its goals and ratings don't. It can't be restarted.

**Cup**: a knockout cup of 4, 8 or 16 league clubs, drawn at random. A tie goes to extra time, golden
goal and penalties; the other ties are simulated from the clubs' ratings (`result_sim.gd`). The bracket
is on the second page. Knocked out, "See who wins it" simulates the rest.

**Season**: the Jupiler Pro League, the 18 clubs twice each, 34 rounds. Its pages:
- your next match, at home or away as the fixture has it: play it or simulate it. For a man who can't
  play, the best one on your bench comes in; the others stay where you put them;
- the table (3 points for a win, then goal difference and goals scored);
- the results, round by round (←/→);
- the top scorers, the cards and the best rated (from your matches on the pitch).

As you play, the round's other scores come in on the banner ("LATEST"). A red card costs the next match,
as does every fifth yellow.

**Replays** (after a goal: Settings, on by default):
- After a goal, an instant replay of the last 6 seconds plays at half speed, with an "R" in the
  corner. Any key skips it.
- Replay in the pause menu shows the last 10 seconds, stepped: Space plays or pauses, ←/→ moves a
  frame, S changes the speed (¼, ½, 1×), Esc goes back to the menu.
- Every goal and save is kept as a highlight. H (gamepad Y) on the full-time screen plays them in order.

**Manager match** (from the title): one match in which the AI plays your side too, and you run things
from the touchline. The set-up is Quick match's screen, with "Shown" (on the pitch, in words, or highlights only) in
place of the players. It isn't part of a cup or season. Nothing changes in the other matches.
- **The bar** along the bottom has a tab for each kind of thing (↑/↓), ←/→ picks, Space does it, and so
  does its number or a click. Under it stands what the picked one does.
- **Shouts**: Push up, Hold the lead, Get it wide, Through the middle, Press them, Calm down. Each moves
  the Team Instructions for 15 match minutes, more for a side of good decision-makers, and then rests
  for 10. Two at a time; a third replaces the oldest.
- **Tactics**: the 4 tactics, the substitutions and the player jobs.
- **Half-time**: the match waits for your talk: Kind words (fresher legs), Throw the teacups (pressing
  and hard tackling for 15 minutes), or in Chaos Do it for the fans (a segment of energy).
- **- and +**: 1, 2 or 4 times as fast. More physics steps, each as long as ever, so it's the same match.
- **V**: the match in words: the commentary minute by minute, a small pitch with everybody on it, and
  the numbers. V again: highlights only; once more: the pitch.
- **Highlights only**: the match runs unseen at 8 times the speed, in words, and stops to show every goal,
  save, shot on the frame and penalty on the pitch, from the build-up on, with the sounds, clock and score of
  that moment. Any key goes on with the match. With halves of 3 minutes it takes about a minute and a half.
  The half-time talk and everything on the bar are there as ever; the match is the one it would have been.
- **T**: play yourself from here, as in any match; T again: back to the touchline.
- **Gamepad**: d-pad and A; LB/RB the speed, Y the text, Back to take over.

In Chaos Football there's more, paid from the energy bar, which your players then leave to you:
- **Specials**: Fireball, Thunder strike, Stepover, Cyclone scissor, Grapple, Save it! You call it, and
  whoever gets the chance in the next 20 seconds does it. Nobody can: nothing is paid.
- **Dirty tricks**: cards, one dealt at the kick-off and every 15 minutes, three at most in your hand.
  Brown envelope, Theatre school, Captain's word, Secret porridge (one giant), Hot potato, Giant gloves,
  Banana skin, Lights out. The linesman may see it: an angrier referee, and a hotter temper.
- **Argue with the ref**: he may let your side's next foul go, or get angry. **Wind up their boss**: both
  managers lose some temper, he the most. A full temper means off to the stands: only tactics for the
  rest of the half.
- The other side's manager does all this too.

**Quick match** is one screen: the two clubs (←/→ goes through the league), Kick off, and the mode, the
number of players, the line-up and the rules. Space on Kick off plays at once, with your club's
saved team sheet. **Line-up** (with two
players: one each) is also there in a cup or a season. Its pages:
- **Players**: the eleven, the bench and the reserves, with the picked one's six main figures. Space on
  two players swaps them, ←/→ gives the picked one a job (see Player jobs);
- **Tactics**: 4 of them (1 Balanced, 2 Attack, 3 Defend, 4 All out), each with a formation, shown on a
  pitch with or without the ball. The first is the one you kick off in. "Reset this line-up" brings back
  the club's own;
- **Instructions**: each tactic's 8 Team Instructions: mentality, width, defensive line (with an offside
  trap), passing, tempo, pressing, tackling and shooting, with a line on what each does. The AI players
  follow them. The CPU manager sets its own side's to fit its style, and the banner says so;
- **All stats**: every figure of the picked player.

Every change is saved for the club at once. In the match, keys 1–4 (player 2: keypad 1–4; a gamepad's
right stick: ← 1, ↑ 2, ↓ 3, → 4) switch between the tactics: the instructions change at once, the formation at the next stoppage, and not again for
5 seconds. The one you're playing shows under the score.

**Player jobs** say what one man does, whatever the tactic. On the line-up they are saved with the club;
in the match (pause menu, or the manager's bar) they work at once, for that match only. The AI plays
them, so not the man you're controlling. The keeper has none.
- **Get forward**: stands 14 m further up when you attack, runs to the edge of the box for a cross, and
  leaves the chasing in your own half to others.
- **Stay back**: stands 14 m deeper when you attack and never goes into the box for a cross.
- **Free role**: comes towards the ball when you have it, up to 10 m from it.
- **Marks** (only in the match; Space, then pick an opponent): in your half he stays close to that man
  when they have the ball.

A substitute takes over the job and the man, unless he has a job of his own on the line-up.

**Rules** has a page for the match: half length (2, 3, 5, 10, 20 or 45 real minutes; the clock always
shows 45 match minutes a half), pitch (outdoor 11 a side, or indoor 5 a side: see Indoor), referee,
offside, fouls, cards, injuries, and what a draw does (stay a draw, or extra time and penalties). In
Chaos Football a second page has the Chaos extras (see Chaos modifiers). The choices, and Chaos or Classic,
are kept for the next quick match, also after the game is closed.

**Settings**, on the title screen and in the pause menu, has the player art, the replay after a goal, full
screen or a window, and the volume of the music, the crowd and the effects (100% is the mix as it was made); then the controls,
and the players' names (not in the middle of a match). A click on a volume's bar sets it, and you hear
a little of it. New player art shows at once, also in a paused match. Everything there is kept on disk with
the rules (`user://settings.cfg`; the keys in `user://controls.cfg`).

## Chaos special actions

Chaos now includes eleven additional playable action prototypes: Ghost Step, Magnet Sole,
Pinball Pass, Stego Sweep, Bass Drop, Phalanx Wall, Spring Header, Boomerang Cross,
Rocket Throw, **Palm Barrage** (rapid keeper parries) and **Cyclone Scissor**
(an inverted spinning aerial kick). Three more deal with the referee: **Dive**, **Captain** and
**Bribe** (see The Chaos referee). Each line has a signature special too: **Grapple Tackle**
(defender), **Stepover Storm** (midfielder or striker), **Whirlwind Turn** (midfielder) and
**Rising Fist** (keeper).

**Line moves:** special + shoot (or ↓→ then shoot), with the ball, does a different move on
each line: a striker's **Fireball**, a defender's **Bulldozer Clear** (charges, flattening
whoever's in the way, then hoofs it upfield), a midfielder's **Laser Pass** (flat, fast,
straight to the man) and the keeper's **Cannon Punt** (from the hands, far upfield, once the
box is clear); 50 energy each. The role moves look like the rest of the match: in the Pixel view each plays the
nearest FIFA 96 animation, in the Rendered view its own Blender animation, in each team's kit.

**Hold special (P1: E, P2: comma, gamepad: Y) and press shoot, pass or switch.** The button
picks the kind of move, the play picks which one: special + shoot is the line move with the
ball, else a keeper's save when a ball comes at him, a Cyclone Scissor at a ball in the air, a
Grapple or Stego Sweep at the carrier, a Magnet Sole or Bass Drop at a loose ball; special + pass
a Rocket Throw from the keeper's hands, a Boomerang Cross out wide, a Pinball Pass, a Spring
Header or a Phalanx Wall; special + switch a Stepover Storm with a man in front, a Whirlwind
Turn (midfielders) or a Ghost Step, or a Dive. Special pressed on its own sends the Captain
(or, with a full bar by the referee, the Bribe). The HUD shows what each button would do now,
yellow when the bar allows: player 1's under the energy bars, player 2's at the top right. **The energy bar fills in four segments of 25**, and every Chaos move
costs whole segments: one for a Ghost Step, Magnet Sole, Stepover Storm, Dive or Body Check,
four for the Thunder Strike or the Bribe, two for the rest. Along the bottom, each player's **prompts** show what his player can
do right now (with the ball, without it, a ball in the air, a keeper holding it) in the
buttons of the keyboard or gamepad he's using, Chaos costs grey when the bar is short; in
front, the directions he's just entered (F2 hides them), or what a combo he couldn't afford
needs ("LASER PASS: NEED 50"). **Esc → Moves**, or **How to play** on the title screen, lists every move: its input in the keyboard's or
the gamepad's buttons, its cost and what it does, your line's moves first, with the
animation looping beside it. Keeper moves command your keeper
while you control an outfielder. Classic mode has none of these powers.
See [controls, counters, costs and art](docs/chaos-actions.md) for details.

## Run

```
godot --path game              # play (intro, title, match)
godot --path game res://scenes/main.tscn   # straight to the match
godot --editor --path game     # open in the Godot editor
godot --headless --path game -s res://tests/smoke_test.gd                        # match smoke test (Chaos)
godot --headless --path game -s res://tests/chaos_actions_test.gd                # 11 actions, counters, input and Classic isolation
godot --headless --path game -s res://tests/role_moves_test.gd                   # line moves (↓↘→ per line) and the four signature specials
godot --headless --path game -s res://tests/move_list_test.gd                    # pause-menu move list, special + button by line
godot --headless --path game -s res://tests/controls_menu_test.gd                # Controls screen: rebinding, swaps, saving
godot --headless --path game -s res://tests/control_hints_test.gd                # bottom prompts per situation, input trail, cost ticks
godot --headless --path game -s res://tests/classic_test.gd                      # Classic: no energy, no supers
godot --headless --path game -s res://tests/two_player_test.gd                   # 2 players, gamepad stick
godot --headless --path game -s res://tests/teams_test.gd                        # league clubs load, kit clash
godot --headless --path game -s res://tests/ratings_test.gd                      # ratings: pace, finishing, keepers, tackling
godot --headless --path game -s res://tests/engine_test.gd                       # AI: shooting range, decisions, meeting passes, press, cover
godot --headless --path game -s res://tests/controls_test.gd                     # switch, pass lanes and marker, throw-in
godot --headless --path game -s res://tests/air_test.gd                          # headers, volleys, chest, crosses, posts and bar
godot --headless --path game -s res://tests/rules_test.gd                        # cards, sending off, offside, free kicks
godot --headless --path game -s res://tests/wall_test.gd                         # the free-kick wall: size by distance, holds still, blocks a low shot
godot --headless --path game -s res://tests/referee_art_test.gd                  # the referee's own sprites, yellow and red card
godot --headless --path game -s res://tests/title_test.gd                        # the intro once, then the title; MOVES and CONTROLS over a clear screen
godot --headless --path game -s res://tests/settings_test.gd                     # match options, sound and full screen kept between launches
godot --headless --path game -s res://tests/pause_test.gd                        # pause menu stops clock, AI and ball
godot --headless --path game -s res://tests/instructions_test.gd                 # Team Instructions: normal plays as before; each one measured
godot --headless --path game -s res://tests/options_test.gd                      # half length, offside / fouls / cards off
godot --headless --path game -s res://tests/rendered_test.gd                     # player art: Pixel / Rendered, fallback, settings and pause menu
godot --headless --path game -s res://tests/solid_test.gd                        # 3D: bodies placed and in kit, every animation posed, feet that stay put, no jumping joints, eyes on the ball, replays
godot --headless --path game -s res://tests/gait_test.gd                         # run / jog / walk don't flicker, keep their place, pace follows speed; facing holds
godot --headless --path game -s res://tests/modifiers_test.gd                    # Chaos modifiers: giant players, super goalie, crazy bounce, hot potato, catch-up
godot --headless --path game -s res://tests/knockout_test.gd                     # extra time, golden goal, shoot-out
godot --headless --path game -s res://tests/result_sim_test.gd                   # simulated results: stronger wins more, 2-3.5 goals, repeatable
godot --headless --path game -s res://tests/cup_test.gd                          # cup draw, bracket order, knocked out, save round trip
godot --headless --path game -s res://tests/cup_flow_test.gd                     # a cup tie on the pitch: result back the right way round
godot --headless --path game -s res://tests/cup_smoke_test.gd                    # a whole cup of 4 to a winner
godot --headless --path game -s res://tests/season_test.gd                       # season: fixtures, table, scorers, cards, suspensions, save round trip
godot --headless --path game -s res://tests/season_smoke_test.gd                 # a 4-club season: 2 matches on the pitch, the rest simulated, to a champion
godot --headless --path game -s res://tests/away_test.gd                         # an away fixture: player 1 on the away side, change kit, result and table
godot --headless --path game -s res://tests/frame_rate_test.gd                   # the same seeded match at 30, 60 and 120 fps
godot --headless --path game -s res://tests/sound_test.gd                        # every sound there: FIFA 96's or our own; the crowd loops
godot --headless --path game -s res://tests/names_test.gd                        # importing names: right club and line, ratings kept, saves renamed, back again, bad answers
godot --headless --path game -s res://tests/stadium_test.gd                      # the net bulges, the scorers' fans jump, nothing over the last row in view
godot --headless --path game -s res://tests/menu_test.gd                         # the menus by the keys: title to kick-off in two screens, every way back, rules, Continue, the mouse
godot --headless --path game -s res://tests/settings_test.gd                     # volumes, the rules and what else is kept on disk, the pause menu and its settings
godot --headless --path game -s res://tests/competition_screens_test.gd          # a season and a cup through their screens: line-up, normal rules, a slot in use asks, a match left is lost
godot --headless --path game -s res://tests/title_test.gd                         # the title: the intro only once, a gamepad through its menus
godot --headless --path game -s res://tests/injury_test.gd                       # injuries: odds by foul, slower and worse, forced subs, missed fixtures
godot --headless --path game -s res://tests/replay_test.gd                       # replays: 10 s buffer, instant replay after a goal, pause-menu replay, highlights
godot --headless --path game --fixed-fps 60 -s res://tests/jobs_test.gd              # player jobs and man-marking: spots, open play, line-up, in the match
godot --headless --path game --fixed-fps 60 -s res://tests/manager_match_test.gd     # manager match: shouts, calls, dirty tricks, rows, speed, taking over, text view
godot --headless --path game --fixed-fps 60 -s res://tests/manager_highlights_test.gd # manager match, highlights only: what is shown, once, as it was; the same match
godot --headless --path game --fixed-fps 60 -s res://tests/manager_full_time_test.gd # manager match to full time, Chaos and Classic, half-time talk
godot --headless --path game -s res://tests/tactics_test.gd                      # Tactic Slots: defaults, editing, saving, switching in play, cooldown, HUD
godot --headless --path game -s res://tests/save_test.gd                         # cup saves: same cup back, a failed write keeps the old one, bad files refused, CONTINUE
godot --headless --path game -s res://tests/stats_test.gd                        # match stats, Man of the Match, full-time screen
godot --headless --path game -s res://tests/referee_test.gd                      # Chaos referee: view cone, discipline meter, mood, "Sorry, ref!", dive, captain, whistle stun, bribe
godot --headless --path game -s res://tests/discipline_test.gd                   # advantage, late whistle, warning, repeat offenders, last man
godot --headless --path game -s res://tests/indoor_test.gd                       # indoor: 5 a side, off the boards, into the goal, no offside, kept inside
godot --headless --path game -s res://tests/commentary_test.gd                   # commentary: kinds of goal, shot then save, priorities, no repeats, report
godot --path game -s res://tests/demo.gd --write-movie demo.avi --fixed-fps 30 -- seed=2   # record the demo reel
godot --path game -s res://tests/supers_demo.gd --write-movie supers.avi --fixed-fps 30 -- seed=2   # super-shot reel
godot --path game -s res://tests/two_player_demo.gd --write-movie 2p.avi --fixed-fps 30 -- seed=7   # 2-player reel (scripted controls)
```

| Key | Action |
|---|---|
| ↑/↓, ←/→, Space, Tab, Esc in the menus | choose, change, go on, next page, one step back (W/S and A/D too; Enter as Space) |
| Settings, Controls | **Controls**: rebind both players' keys (saved in `user://controls.cfg`; the gamepad layout is fixed). A key that's taken is swapped. Alone, the arrows move you too, but for one you've put something else on |
| WASD / arrows | move (you control the Brugge player nearest the ball, ringed in yellow; the ring empties as he tires) |
| Space | with the ball: shoot on release, hold for power (aims at goal when you face it). Without: slide tackle |
| E + Space, or ↓ → (↓ ↘ →) then Space | the line move: a striker's **Fireball** (50 energy): flat rocket, bowls over anyone in the way. Defender: Bulldozer Clear, midfielder: Laser Pass, keeper: Cannon Punt (see Chaos special actions) |
| ← → then Space | **Banana Shot** (50): bends hard toward the far post |
| hold Space 0.8 s, full bar | **Thunder Strike** (100): bicycle kick, slow-mo, lightning ball that nobody can hold |
| Up/Down while taking a penalty | choose the corner |
| (with the ball) | an arrow on the grass shows where a shot would go; holding Space stretches it and turns it orange with power, Thunder Strike light blue when one is ready |
| X or K | pass to the best teammate in the direction you're pushing (the one a triangle marks over his head; a pass lane with an opponent in it counts against a teammate) |
| Q with the ball | **dodge**: a hop that slides and tackles miss for its first 0.25-0.45 s (reactions). Time it as the tackle comes in; in Chaos a dodged slide flashes DODGE! and earns 10 energy |
| **skill moves**: a motion, then Q, with the ball (directions relative to the goal you attack, as for the supers) | double-tap a direction: **nutmeg**, through the legs of the opponent in front and on (dribbling against his defensiveAwareness; fails: he has it). ↓↑ or ↑↓: **rainbow flick** over everyone's head to land 5 m on (nobody can touch it on the way up; ballControl, or it drops short). →←: **backheel** to the teammate behind. The ball goes where he faces; opponents beside him can still nick it before the touch. In Chaos, beating a man with a nutmeg or rainbow flashes and earns 10 energy |
| double-tap a direction, then Space, without the ball | **Body Check** (Chaos, 25 energy): a shoulder charge along that direction; hit the dribbler and strength against his strength and balance decides who goes down (10-90%) |
| Q | switch to the teammate nearest the ball (kept for a second before the automatic switching takes over again) |
| Space / X as a ball in the air comes to you | head or volley it: Space at goal (aim with the stick), X to a teammate. Pressing nothing, your player does what the AI would (see Rules) |
| X from out wide in the last third | to a teammate in (or running into) the box: a cross, at head height |
| X / Space at a throw-in, corner or goal kick | take it (aim with the stick; a throw-in always goes into the field) |
| Space / X at a free kick | Space: shoot (aim with the stick, freeKickAccuracy), X: pass |
| Space at full time | back to the title screen, or in a cup to the bracket (the full-time screen shows possession, goals, shots, saves, fouls, cards, offsides and corners for each side, and the Man of the Match) |
| 1–4 (player 2: keypad 1–4) | switch Tactic Slot: balanced, attack, defend, all out (gamepad: right stick ← ↑ ↓ →, in that order) |
| Esc (gamepad Start) | pause: the clock, the AI and the ball stop. ↑/↓ and Space/Enter pick Resume, Substitutions, Moves (every move, see Chaos special actions), Replay (see Replays), Settings, and apart below them Restart match (not in a cup or season) and Quit to title; Esc again resumes |
| F1 | animation viewer (not in a cup or season) |
| F2 | hide / show the input trail in front of the prompts |
| **2 players** | P1 (Brugge, yellow ring): WASD, Space shoot, X pass. P2 (Anderlecht, cyan ring): arrows, Enter shoot, Right Shift pass, Right Ctrl switch. P1 switches with Q |
| **Gamepad** | left stick or d-pad: move, B: shoot (hold for power) / slide, A: pass, X or LB: switch, Y: special, right stick: the tactics, Start: pause. Alone: any pad is player 1's. Two players: one pad goes to player 2 (player 1 keeps the keyboard), two pads are player 1's and player 2's in connection order. Plugging in or out rebinds |
| Settings, Player names | the players' names: import real ones from Wikidata, or back to made up |
| F3 | debug overlay: each player's AI decision (chase, defend, support, dribble, pass, shoot, keeper states), BUSY while an animation locks them, touch cooldown; ball holder and last touch; frame rate, match state, clock, ball height/speed, energy |

## Layout

```
scripts/main.gd           Match: teams, possession, tackles, fouls, penalties, restarts, halves, control switching, goals, kick-offs, sound, HUD
scripts/stadium.gd        3D pitch, boards, stands in rows and goals; cheering, the net's bulge; TV camera; pitch-to-screen projection
scripts/stadium_art.gd    the grass, net, wall and seat textures, drawn at the start; the shaders: ground, terrace, net, post (.gdshader)
scripts/dugout.gd         a manager match: what one side's manager can do and what it does (shouts, calls, dirty tricks, rows, his temper), the CPU's too
scripts/manager_bar.gd    ... its bar along the bottom, speed and tempers top right, keys
scripts/match_text.gd     ... the match in words: commentary, small pitch, numbers
scripts/scoreboard.gd     score, clock, energy and tactics, top left
scripts/menu_list.gd      a menu's rows and the keys, gamepad and mouse that work them
scripts/rules_menu.gd     the rules of a quick match, and the Chaos extras
scripts/settings_menu.gd  picture and sound, controls, names: over the title screen and the pause menu
scripts/game_settings.gd  what's kept between launches (rules, Chaos, player art, sound, full screen), and the audio buses (Music, Crowd, Effects)
scripts/menu_frame.gd     what every menu shares: quiet ground, name top left, keys along the bottom, option rows, tabs
scripts/title.gd          boot sequence: PTE intro video and end card (once), title screen with the main menu, title music
scripts/quick_match.gd    the quick match screen: clubs, kick off, mode, players, line-up, rules
scripts/competition_menu.gd  a new season, a new cup, or a saved one
scripts/competition_screen.gd  what the season's and the cup's screens share: the next match, who can't play, pages
scripts/season_screen.gd  next match, table, results, stats; cup_screen.gd: next match, bracket
scripts/jobs_menu.gd      player jobs in the match: get forward, stay back, free role, who marks whom
scripts/team_manager.gd   the line-up: players, tactics, instructions, all stats
scripts/ai.gd             AI decisions: hold formation (shifts with the ball), chase, dribble, pass, shoot, goalkeeping
scripts/team.gd           Team: name, kits, 4-4-2 formation, pitch-side helpers; clubs from data/league.json, change kit on a clash
scripts/footballer.gd     a player's body: movement, animation, carrying the ball, kick/pass/shoot/slide
scripts/ball.gd           ball with height, bounce, friction, holder (dribbler); super-shot flight and trails
scripts/supers.gd         super-shot table (cost, animation, speed, colour) and energy rewards
scripts/control_hints.gd  the prompts along the bottom of a match, input trail, cost ticks on the energy bar
scripts/line_moves.gd     Chaos line moves: ↓↘→ per line (Bulldozer Clear, Laser Pass, Cannon Punt)
scripts/combo_input.gd    fighting-game input buffer; directions relative to the goal you attack
scripts/human.gd          one person at the controls: team, controlled player, shot/combo state; keyboard and gamepad bindings
scripts/kit.gdshader      recolours kit parts of the original palette-indexed sprites
scripts/anim_library.gd   autoload "Anims": all player animations, frame lookup by facing (8 dirs)
scripts/pitch.gd          the pitch's measures, outdoors and in (18 px/m)
scripts/anim_viewer.gd    browse the 81 animations
scripts/debug_overlay.gd  F3 overlay: AI decisions (Footballer.ai_state), ball ownership, match state, frame rate
brand/                    our own art, in git: intro.ogv + intro_end.png (PTE intro), title.png (title), title_music.ogg (title loop), ball/ (the ball's 8 roll frames), board_*.png (pitch-side boards), crowds/ (each club's supporters, <SHORT>.png; manifest.json)
data/league.json          the 18 Jupiler Pro League clubs: name, 3-letter code, standings, kit colours
data/squads.json          squads and EA ratings, built by tools/build_ea_assets.py (see below)
```

## How it's drawn

The match is simulated in 2D, in pitch pixels (18 px per metre) with a height for the
ball, as before. `Stadium` builds the ground and stadium in 3D (metres) and follows the
ball with a camera placed like FIFA 96's default TV view. Each frame the match projects every
player and the ball through that camera (`Stadium.to_screen`) and draws the original
sprites there, scaled for distance and sorted by depth, the way FIFA 96 put its sprites
into its 3D stadium. Camera height and distance are `CAM_OFFSET` / `CAM_FOV` in `stadium.gd`.

## Clubs

`data/league.json` lists the clubs in table order with their points (Sporza standings, fetched
2026-10-20 after 8 matches) and kit colours. The kit colours are from general knowledge of
each club's home kit, not checked against this season's (ASSUMED): edit the hex values to fix
one. When the two shirts look alike, the away side wears a plain white or dark change kit
(not the club's real away kit). Keeper kits are just contrasting colours.

## Kits

Sprites keep FIFA 96's palette indices. `kit.gdshader` recolours five slots (shirt,
shirt second colour, shorts, socks, boots); kit colours are set per club in
`data/league.json`. The index-to-slot mapping is in `tools/build_godot_assets.py`
(`KIT_SLOTS`), found by where each index appears on the body.

## Squads, ratings, crests and portraits

From EA SPORTS FC 27's public ratings site (1A Pro League: 502 players), for personal use
only and kept out of git:

```
tools/.venv/bin/python -I tools/fetch_ea_ratings.py downloads/ea_fc27   # 6 league pages, 18 crests, ~500 photos; slow on purpose
tools/.venv/bin/python -I tools/build_ea_assets.py downloads/ea_fc27 game
```

`build_ea_assets.py` writes `data/squads.json`: per club, the best 4-4-2 picked greedily
by position and overall rating (GK, RB, CB, CB, LB, RM, CM, CM, LM, ST, ST), then the subs,
each with all ~35 EA ratings. Shirt numbers aren't on EA's pages: numbers go by formation
slot. It also writes `assets/clubs/<SHORT>.png` (crest, on the scoreboard and the quick match screen),
`<SHORT>_board.png` (a pitch-side board: every third board shows one of the two clubs) and
`assets/portraits/<id>.png` (the photo pixelated to 40x40, 16 colours, shown above the
controlled player's name). EA has no photo for about half the players, mostly squad
players: they get `unknown.png`, a silhouette. From each photo it also samples a skin
colour (cheeks) and hair colour (crown) that `kit.gdshader` applies to the sprite's skin
and hair palette ramps (indices 219-227 and 215-218); players without a photo keep FIFA
96's own colours. A cap or headband in the photo gives the wrong hair colour. The ratings are loaded into
`Footballer.stats` and change play (see "Ratings in play").

## Ratings in play

`Footballer.skill(stat, lo, hi)` maps a rating onto a range: 40 or less gives `lo`, 95 or
more `hi`, and a player without ratings is halfway (the behaviour before ratings).

| Play | Ratings | 40 → 95 |
|---|---|---|
| top speed, acceleration | sprintSpeed, acceleration | 0.86-1.14x, 0.75-1.25x |
| shot accuracy | finishing (longShots beyond 20 m, penalties at a penalty) | up to 55 px off → 6 px |
| shot speed | shotPower | 0.88-1.12x |
| pass accuracy | shortPassing, longPassing (gkKicking for keepers) | up to 40 px off → 4 px |
| winning the ball | standingTackle vs the holder's ballControl | steal rate 0.5-1.5x / 1.4-0.6x |
| slide tackles | slidingTackle | 55-100% success, one try per slide |
| keeper reach | gkReflexes standing, gkDiving diving | 0.8-1.2x |
| how high a player heads | jumping | 42-54 px (2.3-3.0 m) |
| header / volley at goal | headingAccuracy, volleys | up to 50 px off → 8 px |
| cross accuracy | crossing | up to 50 px off → 6 px |
| aim with an opponent within 3 m | composure | shot / pass / cross error up to 1.8x → 1.1x |
| AI decisions on the ball | reactions | every 0.35 s → 0.15 s |
| dodge (safe part of the hop) | reactions | 0.25 s → 0.45 s; AI dribblers dodge a slide 10% → 45% of the time |
| cutting out the other side's passes | interceptions | reach 0.8x → 1.6x |
| close control | dribbling | ball 16 px → 8 px ahead of the feet; top speed with the ball 0.9x → 1.0x |
| turning and getting going | agility | acceleration 0.85x → 1.15x (on top of acceleration) |
| shoulder to shoulder | strength | steal rate x0.8 → 1.2 (against the holder's); wins a header both go up for; Body Check odds |
| skill moves | dribbling vs defensiveAwareness, ballControl | nutmeg through 21% → 90% (even: 50%); rainbow clean 50% → 100%; AI dribblers with a man right in front try one 5% → 30% of decisions |
| going to ground, getting booked | aggression | AI chaser on the dribbler slides 0.2% → 1.2% of frames; card odds 0.7x → 1.3x |
| free kicks | freeKickAccuracy | up to 55 px off → 6 px; over a wall it passes 6 px above their heads, minus up to 16 → 2 px |
| getting tired | stamina | fatigue per second running 0.012 → 0.0045 (see Rules) |
| staying on your feet | balance | a slid-in dribbler stays up 0% → 50% of the time; harder to body check (0.9x → 1.1x) |
| seeing a pass (AI and the pass button's pick) | vision | sees mates up to 400 → 560 px away, 45° → 75° either side of the pass button's aim; a cut-off lane counts against a mate 150 → 350; leads a runner 0.15 s → 0.65 s of his run |
| switching play, through balls (AI) | vision | out to a free winger 3% → 13% of decisions; a forward with room ahead gets the ball played 6 m into that space 0% → 30% of decisions |
| bending it | curve | long shots, free-kick shots, crosses and corners leave 0 → 0.3 rad off line and curl in on target: a keeper reading the ball's line dives late or the wrong way |
| shooting from distance (AI) | curve | shoots from 18 m, up to 25 m at 95 (never less); from beyond 20 m goes for the corner furthest from the keeper 0% → 100% of shots |
| weaker foot | weak_foot, preferred_foot | kicking more than 20° across the body: shot / pass / cross error x1.6 (1 star) → x1.0 (5 stars, or no squad) |
| skill moves | skill_moves | nutmeg and backheel need 2 stars, rainbow 3 (no squad: 3); without them the switch button dodges. AI tries them x stars / 3 as often |
| holding a shot | gkHandling | a hard shot he gets to is spilled loose 40% → 0% (67.5 and up hold everything) |
| narrowing the angle (AI keeper) | gkPositioning | stands 8 → 28 px off his line; comes for a loose ball 120 → 200 px from goal |
| waiting on the offside line (AI) | positioning | 0.9 m → 0.1 m behind it |
| who goes for the ball (AI chaser, human auto-switch) | sprintSpeed, acceleration, agility, reactions, fatigue | the quickest there, not the nearest: 0.3 s → 0.1 s to set off, then the run-up and top speed |
| first touch | ballControl, reactions | a ball faster than 360 → 240 px/s may run 2-4 m off him: up to 50% → 0% of the time |
| marking (AI) | defensiveAwareness | 2.5 m → 0.5 m goal-side; reads the run 0.3 s behind it → 0.3 s ahead |
| cutting off a pass (AI, off the ball) | interceptions | steps from his spot toward the lane to the nearest attacker: not at all → half way, at most 4 m |
| dribbling round a man (AI) | dribbling | bends 0.2 → 0.9 rad away from an opponent in the way, more the closer he is |

The ranges are judgement calls, not FIFA 96's or EA's formulas. `tests/ratings_test.gd`
checks each against an elite and a poor player.

## Rebuilding the assets

From the repository root, with `FIFA96.ISO` there. Needs Python 3.12, `7z` and `ffmpeg`.

```
python3 -m venv tools/.venv && tools/.venv/bin/pip install -r tools/requirements.txt
7z x FIFA96.ISO -oextracted                                                 # the CD's files
tools/.venv/bin/python -I tools/extract_all.py extracted decoded             # everything to PNG/WAV/MP4/TSV/CSV, ~10 min
tools/.venv/bin/python -I tools/build_godot_assets.py extracted decoded game # what the game loads, into game/assets
```

Then the squads (see "Squads, ratings, crests and portraits"): `fetch_ea_ratings.py`, then `build_ea_assets.py`. Each
step exits non-zero if anything failed or is missing (`decoded/errors.txt` lists extraction
errors). `build_ea_assets.py` draws the club boards with DejaVu Sans Bold; set `OSCF_FONT` to
another bold TTF where that isn't installed.

Older builds also copied the FIFA 96 music cues and the 1995 database into the project. Nothing
loads them, and Godot imported the CSVs as translations that shipped in every build. If they
are still there: `rm -r game/assets/audio/music game/data/*.csv* game/data/*.translation`.

`brand/` is made from the full-size originals (kept out of git) with ffmpeg:

```
ffmpeg -i pte-intro-three-mascots.mp4 -c:v libtheora -q:v 7 -c:a libvorbis -q:a 5 brand/intro.ogv
ffmpeg -i pte-end-card-three-mascots.png -vf scale=1280:720:flags=lanczos brand/intro_end.png
ffmpeg -i OSCF_shor.jpeg -vf scale=512:64:flags=lanczos brand/board_oscf.png
ffmpeg -i OSCF_PTE_banner.jpeg -vf scale=512:64:flags=lanczos brand/board_pte.png
ffmpeg -i OSCF_FullScreen.jpeg -vf scale=1280:-2:flags=lanczos brand/title.png
```

`brand/board_name.png` and `brand/boards/` (each club's name in its colours) are drawn by
`python3 tools/make_boards.py`.

`brand/crowds/` comes from the 18 generated 2048×512 club crowds (six rows of fans, seamless
left/right), each scaled to 1024×256 and named by the club's short code:
`convert club-brugge-2048x512.png -filter Lanczos -resize 1024x256! -strip brand/crowds/BRU.png`.

`brand/ball/` comes from `ball_1.png` (cut out, 8 frames turned in 45° steps):

```
tools/.venv/bin/python -I tools/build_brand_ball.py game/ball_1.png game/brand/ball
```

`brand/title_music.ogg` is "Stadium Breakbeat" (made with Suno) cut to loop: the file ends on
a kick at 121.374 s and `title.gd` loops back to the matching kick 160 beats earlier (52.722 s),
skipping the song's ending; 20 ms of the jump target is crossfaded into the last 20 ms. The
cut was made with a short numpy script (onset search at 139.8 BPM), then:

```
ffmpeg -i title_loop.wav -c:a libvorbis -q:a 6 brand/title_music.ogg
```

## Rules as implemented

- Two halves of `half_seconds` (the rules' half length, 3 minutes of play by default;
  the clock shows match minutes). Ends change
  at half time; at full time the winners celebrate. A friendly can end level.
- Knockout (rules, If it's a draw): level after 90 minutes, two halves of extra time (15 match minutes
  each, ends changing), golden goal: the first goal ends the match. Still level, a penalty
  shoot-out: five each, home first, strikers first and the keeper last, then sudden death; it
  stops as soon as one side can't catch up. Each side shoots at the goal it attacked last
  (the ends alternate), and the AI keeper guesses a side as for any penalty.
- Ball over a touchline: throw-in to the other side, thrown from the hands (the ball
  stays hidden in them until the release) and always into the field. Over a goal line: corner if the
  defenders touched it last, otherwise a goal kick (taken by the keeper). Opponents stay
  9.15 m back until it's taken, and out of the penalty area at a goal kick; the AI takes
  it after a short pause.
- A ball in the air: up to head height (34 px plus 8-20 px for jumping) an outfield player
  meets it. Within 20 m of the opponents' goal he heads or volleys it at goal; within 30 m
  of his own he clears it upfield and wide; elsewhere he heads it on to a teammate, or
  chests it down when it's low. Players run to where a ball in the air comes down.
- Crosses: from out wide in the last third (35 m) to a teammate in or running into the box,
  coming down at head height. The AI's wingers go down the line and cross; the forwards
  attack the near and far post, the far-side winger the penalty spot. Central players
  sometimes switch play out to a free winger in the opponents' half.
- Posts and crossbar: off the outside of a post or the front of the bar the ball comes back
  out; off the inside of a post it goes in; off the underside of the bar down and in half
  the time; off the top it loops over.
- Tackling: standing next to the dribbler with your feet on the ball wins it at a rate set by
  standingTackle and strength against his ballControl and strength. A slide (Space without the
  ball; AI chasers on the dribbler slide too, more often the more aggressive they are) wins it
  outright if slidingTackle comes off. A missed slide takes the man 40% of the time, and one
  from behind always does: a foul. A foul in the box gives a penalty (keeper guesses a side
  and dives); elsewhere a free kick where it happened. Within 30 m of goal the AI shoots it
  (freeKickAccuracy); you choose: Space shoots (aim with the stick), X passes. Within 30 m the
  defenders nearest the ball make a wall 9.15 m out, across the line to the goal and shifted
  to the near post: 4 men inside 20 m, 3 inside 25 m, 2 beyond. They stand still until the
  kick. A shot from there goes up over the wall and dips under the bar; how close to the
  wall's heads it passes depends on freeKickAccuracy, so a poor taker clips it.
- Cards (Classic): a foul from behind is booked 45% of the time and is a straight red 10%;
  other fouls 12% yellow. Aggression scales both (0.7x → 1.3x). A second yellow is a red: the
  player leaves the pitch for the rest of the match. In Chaos the yellows come from the
  discipline meter instead (see The Chaos referee); straight reds stay. A player is dealt
  with harder for every foul he's been called for (12% more each, up to 60%). Fouling a man
  through on goal (within 35 m, nobody but the fouler between him and the keeper) is a
  straight red 60% of the time from behind, 30% from the front.
- Advantage: a foul outside the box on a man whose ball runs on to a teammate close by and
  first to it: ADVANTAGE!, play on. If the other side wins the ball within 2 seconds, or it's
  loose and nobody's when they're up, he brings it back for the free kick; if not, play
  stands and any card for the foul is shown at the next stoppage.
- Offside: a player in the opponents' half, nearer their goal line than the ball and than the
  second-last defender when a teammate kicks it (a pass, a cross, a shot, a header), is
  offside if he plays that ball, also after it comes back off the woodwork: a free kick to
  the defenders where he is. Not judged on restarts. The AI's attackers wait level with the
  offside line, and the AI doesn't pass to a teammate standing offside.
- With fouls off in the rules a slide never takes the man (no free kicks or penalties
  from fouls), and a dive gets neither side a free kick; with cards off fouls are never booked; with offside off nobody is offside.
- Referee (rules): lenient, normal or strict (`Match.STRICTNESS`) multiplies his card
  odds in Classic and how fast a foul fills the discipline meter in Chaos by 0.6, 1 or 1.5.
  The last man's red isn't affected.
- Match stats (`match_stats.gd`) are counted from the match's events: a shot is a shot,
  header or volley at goal or a super-shot from within 40 m (kicks marked as shots from
  farther out are punts and blind passes). Possession is the time on the ball (or since the
  last touch) in open play. Shoot-out kicks don't count. Man of the Match: 4 points a goal,
  2 a save, 1 a shot; level, the winners' man.
- The referee (in black) follows play about 12 m from the ball, points to free kicks,
  shows the cards and blows the whistle. He is our own art (`assets/sprites/oscf_roles`,
  packed by `tools/pack_oscf_referee.gd`), not FIFA 96's; the card is keyed green in the
  sheets and drawn yellow or red by `scripts/referee_card.gdshader`. A booking also spins the
  card over the player, and his whistle sends out a ring (`scripts/effects.gd`, from the
  same folder's effects sheet; the tool packs that too).
- Keepers catch shots within reach and dive (original low/high dive animations) for shots
  heading past them. A keeper holding the ball in his box (AI or human) can't play it until
  opponents are 9.15 m away, which they walk to, or after six seconds.
- `tests/demo.gd` stages three situations (Brugge attack, Anderlecht attack, foul in the box)
  and lets the AI play them out; `seed=2` gives a save, a goal and a scored penalty.

## Indoor

Five a side (rules, Pitch): a 44 x 28 m arena (`Pitch.indoor`, `Pitch.INDOOR_M`) with
the boards on the lines, so the ball plays off them (and into the goals: the ball only gets
past the ends through the goal mouth, under the bar), the players can't leave it, and there
are no throw-ins, corners, goal kicks or offside (whatever the offside option says). Fouls,
cards, penalties (a 7 m spot in an 8 m deep box) and the Chaos moves stay. Each side plays the
1-2-1 diamond (`Team.INDOOR_FORMATIONS`, a 2-2 too), picked from the squad slot by slot as
for any formation (the team sheet is for eleven, so it isn't used), with the usual bench and
three substitutions; the CPU manager keeps the diamond. The stands come in close behind the
far and end boards; the near wall is glass (unseen, so it doesn't hide the near touchline),
and the camera sits nearer. The goals and keepers are the outdoor ones for now, so expect
goals. After FIFA 97's and RTWC 98's indoor modes (IDEAS_TO_IMPLEMENT.md I.1); the arena is
our own layout.

## Player art: Pixel, Rendered or 3D

The menus are in a condensed semibold, always. The design asks for **Tungsten Semibold**, which is a
commercial font (Hoefler&Co) and can't be in this repository, so **Antonio** (free, SIL Open Font
License) takes its place. If you have a licence for Tungsten, put your copy in
`game/fonts/Tungsten-Semibold.otf` (or `.ttf`) and import the project again: the game uses it by itself,
and `.gitignore` keeps it out of git. In a match the text follows the player art
(`UiText.apply_font`, `fonts/README.md`): Rendered and 3D use the menus' font, Pixel uses Jersey 10
(scaled up to match) with Pixelify Sans for headings.

Settings (Player art), on the title screen or mid-match in the pause menu: **Pixel** draws the players with FIFA
96's sprites; **Rendered** with ours, rendered in Blender from a scripted low-poly footballer
(`tools/blender/`, see the scripts' notes). They're palette-indexed like FIFA 96's, with their
own palette (`assets/sprites/oscf_rendered/palette.png`), so the kit shader colours them the
same way: stripes, second colours, and the skin and hair from a player's photo. Rendered so
far: walk, jog, run, stand, kick, shot, slide, throw-in, jump, chest control, stumble, push,
body check, diving header, back-heel and rainbow flick; the goal celebrations; the keeper's
high and low dives both ways, catches and drop kick;
the specials' animations (volley, bicycle kick, tackle, header, nutmeg, marking, fall, and the
keeper's ground pound, throw and punch), all on FIFA 96's frame timings; the eight Chaos
line moves, on their drawn art's timings; and the referee's card, pointing and whistle. He's the
players' figure in black here; in Pixel he walks and runs with FIFA 96's frames in black, and stands
and gestures in his own art. A standing player breathes. Every other animation falls back to FIFA 96's
(`Anims.rendered()`, `Footballer.art_for()`); none of those is played on a player yet, bar
`dummyrf`, Stepover Storm's Pixel stand-in. To re-render:

```
blender -b -P tools/blender/footballer.py -- /tmp/renders
tools/.venv/bin/python -I tools/blender/pack_sprites.py /tmp/renders game/assets/sprites/oscf_rendered run jog xstandd kick \
  vollkck bicycle tackle header nutmeg mark fall gpound glwthrw gpunchu power_strike bulldozer_clear \
  grapple_tackle laser_pass whirlwind_turn cannon_punt rising_fist stepover_storm walk shoot slide \
  throwin jump chest stumble push bodychk divehed ghdsa ghdsb gldsa gldsb glwctch gmdctch gjmctch gdkick \
  bckheel rainbow aeropla victrun celdnce celdnc2 celdpnc duckflp vctflip ref_card ref_point ref_whistle
```

**3D** (ADR-005, `docs/gpm/backlog-polish.md`) draws the players, the referee and the ball as 3D
bodies in the stadium, under the same TV camera; the match itself plays exactly as in the other
two. The body (`assets/models/footballer.glb`, made by `tools/blender/footballer_gltf.py`) is a
rounder one than the sprites', on the same joints, `Puppet.SIZE` larger than life as they are; one
mesh on a skeleton, so a player is one draw, coloured in each kit by `scripts/kit3d.gdshader`. `Puppet` poses it each frame from what the sprite
would show (`Footballer.look()`), so replays work too:

- the run (`sprint`), jog and walk are worked out from the feet and go on by the ground covered, so
  a foot on the ground stays where it is; the actions run in a smooth curve through the sprites' poses;
- a new animation starts from how he stood and flows on from there (`BLEND*`), up off the ground slower;
- he turns to where he's really going, not to one of 8 directions, leans into turns, starts and
  stops (`LEAN`), and watches the ball (`LOOK`);
- standing he breathes; a keeper with the ball about is on his toes (`gready`); the referee points,
  whistles and holds up the card itself (`give_card()`), held on for a moment (`HOLD`);
- a keeper with the ball in his box, and a thrower, have it in their hands (`Match._see_who_holds()`,
  `Ball.hold_puppet()`); he drops it and volleys it away. In the match it's still at his feet;
- felled or after a dive he gets up, off his front, back or side (`UP`), from just before the match
  has him free until just after; a kick's foot meets the ball as it leaves (`CONTACT`).

FIFA 96's animations without a pose show the nearest one (`Puppet.NEAREST`).
A light from the sprites' light direction casts the bodies' shadows on the grass
(`Stadium.light_bodies()`).

Indoors (5 a side) is a hall: an even turf carpet, perspex above the boards, a low stand in
front of the hall's dark walls and lamp gantries over it (`Stadium._build_roof()`).

In all three, a player's run, jog and walk hold a moment past their speeds and for at least
0.3 s, so they don't flicker; the cycle keeps its place from one to the other, and its pace
follows his speed (`Footballer.GAIT_*`). His facing holds until he's well past the line
between two of the 8 directions (`Anims.facing_from()`), and he doesn't turn straight back to the
one he's just left (`Footballer.FACING_MIN`).

## Chaos modifiers (Chaos Football only)

Five toggles on a page of their own in the rules, there in Chaos Football only and ignored in
Classic (`Match.MODIFIERS`, `Match.modifiers`, `Match.modifier()`), kept between matches:

- **Giant players**: everyone (the referee too) is drawn 1.6x as big. Looks only: reach and
  headers are unchanged.
- **Super goalie**: keepers reach twice as far, standing and diving.
- **Crazy bounce**: the ball comes up off the ground at 0.85 of its fall speed (0.5
  normally) and up to 0.6 rad off its line.
- **Hot potato**: nobody but a keeper keeps the ball more than 3 s; then it jumps off his
  foot in any direction ("HOT POTATO!").
- **Catch-up**: the side behind fills its energy bar 1.5x as fast a goal down, 2x two or
  more down (`Team.CATCH_UP`).

After the cheats of FIFA 97 and RTWC 98 (IDEAS_TO_IMPLEMENT.md I.4); what each one does here
is ours.

## Commentary

A line along the top of the screen says what just happened (`scripts/commentary.gd`, lines in
`scripts/commentary_lines.gd`, all our own). A goal's line says what kind of goal it was: the
opener, an equaliser (late, or with a man down), a late goal, one pulled back, the clincher, a
hat-trick, an own goal, a golden goal, a super-shot. A shot waits up to 1.6 s for its save,
woodwork or goal so the two are said together; nothing, and the miss is said. Fouls name both
men; every referee moment, card, skill move and Chaos action has its lines. At most three
lines wait, the big moments (goals, red cards, penalties, the whistles) push the chatter out,
and chatter isn't repeated within 4 s or while lines are waiting; no line comes up again
while it's one of the last two for that moment. The goals and red cards, with the minute,
are listed on the full-time screen. The structure follows CM3's match commentary (priorities,
a shot held for its outcome, goals told by their context); no CM3 text is used.

Each moment has serious lines, said in both modes. Chaos football adds an over-the-top pool on
top of them. After 14 s of open play with nothing said comes a lull line: about the play, or
in Chaos about the crowd (trombones, conga lines, a dog on the loose) and the players' odd
ways. Classic football never shows a Chaos line (`commentary_test`).

## Stamina

Each player has a fatigue level, 0 (fresh) to 1 (spent). It builds while he runs
(`Footballer.TIRING`, by the stamina rating), and every time he goes down (+0.1).
It eases off while he walks or stands, and halves at half time. Spent, he has lost 15% of his
top speed and 20% of his acceleration. The ring around your player empties as he tires: a
quarter is left when he's spent. Over a match the players who chase the ball most end up
near 1, and the rest around 0.3.

**Dizzy** (Chaos Football only): a player knocked down (slid, body checked, bowled over by a
fireball, fouled) at 0.6 fatigue or more gets up seeing stars: DIZZY!, 2.5 s at half speed,
and he can't touch the ball. Expect a few a match.

## The Chaos referee (Chaos Football only)

**View cone:** the referee looks toward the ball, turning to it at about 140° a second, and
sees 50° either side of where he looks, up to 40 m (a faint wedge on the grass), and
anything within 6 m of him. A foul he doesn't see goes unpunished: REF DIDN'T SEE IT!, the
victim goes down, play on. But if the referee looks his way while he's still down (1.5 s):
LATE WHISTLE!, and the foul is given after all.

**Discipline meter:** every player has one (your player's is the bar under his portrait).
What the referee sees fills it: a foul from behind 45, another foul 30, a body check 20, a
Chaos stun (Stego Sweep, Bass Drop) 20. Full, he's booked and it starts again: twice full is
a red. It cools by 1.5 a second of play. A body check is never a foul, but the referee
remembers it. Past 70 for the first time since his last booking, the referee calls him over
(REF CALLS ... OVER): a warning, and the moment to say sorry. Repeat offenders fill it
faster (as their cards, above), and a booked player's fills 15% slower.

**His mood:** two bars over his head, one per side (home on top, in the sides' colours).
Every offence he sees makes him angrier with that side (half of what it adds to the meter),
and the angrier he is, the faster the meters of that side fill: up to double when furious.
It cools by 1 a second of play.

**"Sorry, ref!":** press special (E; player 2 comma; pad Y) just after a foul of yours has
been called, while SORRY? shows over his head (half a second). He takes back half of what
it added to the meter and to his mood, and a booking it earned becomes a warning (the meter
left at 80). Pressed at a stoppage with nothing to be sorry for, it's dissent: +20 mood
with your side. Only for fouls, which stop play; the AI never says sorry.

**The dive** (Chaos action DIVE, 25 energy: special + switch, with an opponent within 2.5 m): your player
throws himself down and the ball rolls free. If the referee doesn't see it, nothing comes of it.
If he does, he may fall for it: a foul on you by the nearest opponent (a penalty in the box;
the opponent's meter fills as for any foul). The odds are 50% for an average diver with a calm
referee, more for a high composure rating, down to a fifth of that when he's furious with your
side. If he sees through it: a yellow for diving, +20 mood, a free kick the other way.

**The captain** (Chaos action CAPTAIN, 50 energy: special on its own): your side's captain, the outfield player
with the highest composure rating (a C over his head), has a word with the referee from
within 25 m: his mood with your side drops by 40. Only when he's angry with you at all.

**The whistle stun:** when his mood with a side is full, he fumes for 1.2 seconds, for all to
see (a pulsing ring around him and !! next to his mood bars, THE REF IS FUMING!), then blows
his top: that side's players within 20 m of him are stunned for 1.2 seconds, a stunned
dribbler drops the ball, and his mood with the side falls to 50. Get away from him while he
fumes, dodge, or send the captain: talked down in time, he doesn't blow.

**The bribe** (Chaos action BRIBE, a full bar, within 10 m of the referee): for 30 seconds
of play he leans your way: he's no longer angry with you, your offences don't fill any
meter, your fouls are play on and he falls for every dive. A gold coin ringed in your colour
by his mood bars shows it, to both sides. One time in three the linesman saw it: two
seconds later he flags it, the bribe is off, the other side gets a penalty and the referee
is furious with you (so a whistle stun follows).

The AI dives too, with the ball in the attacking half, when the referee sees it and is calm
enough to fall for it at least 35% of the time; it sends its captain once his mood with it
reaches 20, or when he's fuming, and until then keeps its energy back for him. It never says
sorry and never bribes.

## Energy and super-shots (Chaos Football only)

`Match.chaos` (a static var, set on the quick match screen) switches them off for Classic:
`Team.gain` adds nothing, `Match.try_super` refuses, and the energy bars aren't drawn.
Each team has a bar (top left, 0-100; the tick marks 50). It fills from completed passes
(+6), tackles (+10), saves (+15), being fouled (+20), conceding (+25) and dribbling
(+2.5/s). Combo directions are relative to the goal you attack, so ↓↘→ works on both
wings; ↑↗→ is accepted too. The AI spends its bar on shots inside shooting range, and a chaser stronger than the dribbler
sometimes spends 25 on a Body Check.
`tests/supers_demo.gd` stages one of each (`seed=2`: three goals, `supers_demo.mp4`).

## Known simplifications

- No defensive wall at free kicks, no advantage rule. The AI defenders don't play an offside
  trap.
- No player-vs-player collision; the net doesn't stop the ball. Sprites are
  always drawn over the 3D scene, so a post never hides a player.
- Sound effects are matched to their use by their spectra, not by ear (`SFX` in `main.gd`:
  kicks, bounce, whistles, crowd "ooh" and roar). No spoken commentary: the speech banks
  are decoded but which phrase is which isn't known (the written commentary is ours, see
  Commentary).
- Match length, camera framing and the AI's shot accuracy are guesses, not FIFA 96's values.
- Frame timing assumes a 30 ticks/s clock (`TICKS_PER_SECOND` in `anim_library.gd`).
# OSCFootball
