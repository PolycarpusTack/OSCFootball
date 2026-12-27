class_name Match
extends Node2D
## Player 1's club (home; in a competition, away at an away fixture) vs the AI's or player 2's,
## 11 a side: rules, possession,
## control switching, fouls, penalties, goals and kick-offs.

signal event(kind: String, team: Team)  # goal, shot, save, foul, penalty, or a super's name
signal player_event(kind: String, p: Footballer)  # who: "foul" (the fouler), "yellow card", "red card"

enum State { KICKOFF, PLAY, GOAL, PENALTY, RESTART, HALF_TIME, FULL_TIME, SHOOTOUT }

const GOAL_HALF_WIDTH := 7.32 / 2.0 * Pitch.PX_PER_M
const GOAL_DEPTH_M := 2.0  # the net, behind the line
const CROSSBAR := 2.44 * Pitch.PX_PER_M
const KEEPER_REACH := 24.0
const DIVE_REACH := 34.0
const SUPER_GOALIE := 2.0  # keeper reach x2 with the super goalie modifier
const HOT_POTATO := 3.0  # seconds a player can keep the ball with the hot potato modifier
const STEAL_RATE := 2.0  # chance per second of winning the ball when touching it
const AIR_SHOT_RANGE := 20.0 * Pitch.PX_PER_M  # headers and volleys go at goal from closer than this
const CLEAR_RANGE := 30.0 * Pitch.PX_PER_M  # and are cleared away this close to your own goal
const POST_HIT := 3.0  # pitch pixels from a post or the bar (ball plus post radius) that hit it
const AIR_REQUEST := 0.4  # seconds a header / volley button press waits for the ball
const DODGE_GAIN := 10.0  # energy for hopping over a slide (Chaos)
const BODY_CHECK_COST := 25.0
const KNOCK_FATIGUE := 0.1  # going down takes it out of you
const DIZZY_AT := 0.6  # Chaos: knocked down this tired, he sees stars
const DIZZY_TIME := 2.5
const FREE_KICK_RANGE := 30.0 * Pitch.PX_PER_M  # closer than this a free kick is a shot
const WALL_GAP := 0.7 * Pitch.PX_PER_M  # between the men in a free-kick wall
const WALL_MEN := [[20.0, 4], [25.0, 3], [INF, 2]]  # [free kick within this many metres of goal, men in the wall]
const GOAL_KICK_LOW := 20.0 * Pitch.PX_PER_M  # a goal kick isn't played straight at an opponent this close,
const GOAL_KICK_GAP := 3.5 * Pitch.PX_PER_M  # but this far past him,
const GOAL_KICK_TURNS := [0.0, 8.0, -8.0, 16.0, -16.0, 24.0, -24.0, 32.0, -32.0, 40.0, -40.0]  # degrees off the target
const KEEPER_CLEAR := 9.15 * Pitch.PX_PER_M  # a keeper holding it waits until opponents are this far away
const KEEPER_MAX_HOLD := 6.0  # ... or this many seconds (the six-second rule)
const FOUL_MISS := 0.4  # a slide that misses the ball takes the man this often
# chance of a yellow and of a straight red for a foul, before aggression (0.7 → 1.3x)
const CARD_ODDS := {"behind": [0.45, 0.1], "front": [0.12, 0.0]}
const INJURY := {"behind": 0.12, "front": 0.04, "body check": 0.03}  # a man taken down is hurt this often (x aggression)
const INJURY_UNSEEN := 1.5  # ... and more when the Chaos referee didn't see it: nothing holds them back
const SEVERE := 0.25  # of injuries, the ones that send him off
const WORN_OUT := 0.25  # condition below which a human is told a man may need substituting
const TICKS := 60  # physics steps a second; more in a manager match at speed, so each stays as long
const BAR_SHIFT_M := 7.0  # how far the camera looks nearer, with the manager's bar over the bottom of the screen
const SPEEDS := [1, 2, 4]
const SKIM_SPEED := 8  # between two highlights
enum View { PITCH, TEXT, HIGHLIGHTS }  # how a manager match is shown: all of it, told (MatchText), or told fast and the chances shown (Replay)
const VIEW_NAMES := ["On the pitch", "In words", "Highlights only"]
const GIANT_STRENGTH := 2.0  # a man grown by his manager wins the ball, and keeps it, this much better
const OFF_PITCH := Vector2(-500.0, -500.0)  # where a sent-off player waits out the match
const TACTIC_COOLDOWN := 5.0  # seconds before a side can switch Tactic Slot again
const SUB_BANNER := 2.5  # seconds the substitutions and the CPU manager's news stay up
# Chaos referee: a discipline meter per player, filled by what the referee sees (see offence)
const DISCIPLINE := {"foul from behind": 45.0, "foul": 30.0, "body check": 20.0, "chaos": 20.0}
const DISCIPLINE_FULL := 100.0  # a booking, and it starts again
const DISCIPLINE_COOL := 1.5  # per second of play: he forgets, slowly
const MOOD_FULL := 100.0  # the referee's mood with a side: 0 calm .. MOOD_FULL furious
const MOOD_GAIN := 0.5  # mood per point of discipline a seen offence adds
const MOOD_COOL := 1.0  # per second of play
const DISSENT := 20.0  # mood for "sorry" pressed when there's nothing to be sorry for
const PARRY_WINDOW := 0.5  # seconds after a called foul in which "Sorry, ref!" (special) counts
const WARNING_AT := 80.0  # a booking talked down to a warning leaves the meter here
const DIVE_RANGE := 2.5 * Pitch.PX_PER_M  # a dive needs an opponent this close to blame
const DIVE_FOOLS := 0.5  # chance an average diver fools a calm referee who sees it
const CAPTAIN_RANGE := 25.0 * Pitch.PX_PER_M  # the captain talks to him from this close
const CAPTAIN_CALMS := 40.0  # mood the captain talks him down by
const BLOW_UP_TELL := 1.2  # seconds he fumes, for all to see, before he blows his top
const WHISTLE_STUN_RANGE := 20.0 * Pitch.PX_PER_M  # ... stunning that side's players this close
const WHISTLE_STUN := 1.2  # seconds
const BLOWN_MOOD := 50.0  # his mood with that side once he's let off steam
const BRIBE_RANGE := 10.0 * Pitch.PX_PER_M  # an envelope is handed over from this close
const BRIBE_TIME := 30.0  # seconds of play he leans your way
const BRIBE_CAUGHT := 0.3  # chance the linesman saw it
const BRIBE_FLAG := 2.0  # seconds later he flags it
const REF_VIEW_ANGLE := deg_to_rad(50.0)  # either side of where he looks
const REF_VIEW_RANGE := 40.0 * Pitch.PX_PER_M
const REF_NEAR := 6.0 * Pitch.PX_PER_M  # this close he sees it whichever way he looks
# advantage: a seen foul where the fouled side has the ball running to one of its own plays on
const ADVANTAGE_REACH := 5.0 * Pitch.PX_PER_M  # a teammate this close to where the ball runs, first to it
const ADVANTAGE_TIME := 2.0  # seconds he waits; lost to the offenders meanwhile, he brings it back
const ADVANTAGE_RUN := 140.0  # px/s the fouled man's ball runs on at
const LATE_LOOK := 1.5  # seconds a man fouled behind the referee's back stays down: seen, a late whistle
const WARN_AT := 70.0  # Chaos: the meter past this, the first time since a booking: he calls him over
const REPEAT_STEP := 0.12  # each foul called on a man before makes his next one count this much more
const REPEAT_CAP := 1.6
const BOOKED_RATE := 0.85  # a booked man's meter fills slower: second yellows come later
const LAST_MAN_RANGE := 35.0 * Pitch.PX_PER_M  # a foul on a man this close to goal with only the keeper to beat
const LAST_MAN_RED := {"behind": 0.6, "front": 0.3}  # ... is a straight red this often
const REF_TURN := 2.5  # radians a second his gaze turns toward the ball
const SKILL_GAIN := 10.0  # energy for beating an opponent with a nutmeg or rainbow
const NUTMEG_RANGE := 45.0  # an opponent this close in front can be nutmegged  # Chaos special: energy for a shoulder barge
const SKILL_STARS := {"nutmeg": 2, "bckheel": 2, "rainbow": 3}  # skill-move stars a move needs (no squad: 3)
const SHOT_RANGE := 40.0 * Pitch.PX_PER_M  # a "shot" kick from farther out is a punt or a blind pass, not a shot
const SHOOTOUT_KICKS := 5  # each, before sudden death
const SHOOTOUT_ORDER := [9, 10, 8, 7, 6, 5, 4, 3, 2, 1, 0]  # squad slots: strikers first, the keeper last
const CELEBRATIONS := ["aeropla", "celdnce", "celdnc2", "celdpnc", "vctflip", "victrun", "duckflp"]
const PORTRAITS := "res://assets/portraits/"
const CLUBS := "res://assets/clubs/"  # crests <SHORT>.png and boards <SHORT>_board.png
const CROWDS := "res://brand/crowds/"  # each club's supporters for the stands, <SHORT>.png
## Sound effects from SFX_GAME.BNK, identified by their spectra (ASSUMED: not confirmed
## by ear): short low thuds are ball contacts, ~3.8 kHz tones the referee's whistle.
const SFX := {
	"kick": "slot002", "pass": "slot012", "bounce": "slot001",
	"whistle": "slot030", "long_whistle": "slot029", "roar": "slot021", "ooh": "slot005",
}
const CROWD_VOICES := ["roar", "ooh"]  # on the crowd's volume, the rest on the effects'
const CROWD_SOUND := "res://assets/audio/crowd/slot055.wav"
const OWN_SOUNDS := "res://brand/sounds/"  # ours (tools/make_sounds.py), <key of SFX>.wav and crowd.wav: without FIFA 96's
const THUNDER_HOLD := 0.8  # seconds to hold shoot for a Thunder Strike (needs a full bar)
const SLOW_MO_SECONDS := 0.7  # real seconds of slow motion as a Thunder Strike leaves the foot
## The referee's own art (assets/sprites/oscf_roles) in place of the players' animations: standing and
## his gestures. He walks and runs as the players do, in his black kit: their run has 12 frames, his own 5.
const REFEREE_ART := {"xstandd": "ref_idle", "rcard": "ref_card", "rpoint": "ref_point"}
const REFEREE_SKIN := Color("c27d50")  # as in that art, so he's the same man moving and standing
const REFEREE_HAIR := Color("42291a")
const YELLOW_CARD := Color("ffd400")
const RED_CARD := Color("e3102b")

## Chaos Football: energy bars and super-shots. Classic Football: plain FIFA 96 rules,
## same players, ball and AI. Chosen on the quick match screen; kept between matches.
static var chaos := true
static var managed := false  # player 1 is the manager: the AI plays his side too (Dugout, ManagerBar); from the title
static var view := View.PITCH  # of a manager match
static var players := 1  # people playing: 1 (vs the AI) or 2 (home vs away); quick match screen
static var home_club := "Club Brugge"  # player 1's club (data/league.json); quick match screen
static var away_club := "Anderlecht"  # the AI's or player 2's club
static var human_away := false  # player 1 has the away club, the AI the home one: an away fixture (play_fixture)
static var home_formation := Team.DEFAULT_FORMATION  # a key of Team.FORMATIONS
static var away_formation := Team.DEFAULT_FORMATION
static var home_sheet := {}  # {"xi", "bench", "instructions"} from the team management screen (Lineup); {} plays the default XI
static var away_sheet := {}
# rules and settings screens (rules_menu.gd, settings_menu.gd); kept between matches like the above
const HALF_LENGTHS := [2, 3, 5, 10, 20, 45]  # real minutes per half to pick from; the clock shows 45 match minutes
const HALF_LENGTH := 3  # the default (ASSUMED)
static var half_minutes := HALF_LENGTH
static var offside_on := true  # the option; indoors there's no offside either way (see offside_rule)
static var fouls_on := true  # off: a slide never takes the man (no free kicks or penalties from fouls), and a dive gets nobody one
static var cards_on := true
static var injuries_on := true  # off: fouls and body checks never hurt anyone
static var replays_on := true  # an instant replay after a goal (never on autoplay)
static var knockout := false  # level at full time: extra time (golden goal), then penalties
static var competition: Competition = null  # the cup or season this match is part of; null for a one-off
static var competition_fixture := {}  # its fixture, from the competition's current round
static var _rules_before := {}  # the friendly's rules(), put back when the competition is left
static var rendered := false  # player art: Pixel (FIFA 96's sprites) or Rendered (ours, tools/blender; see AnimLibrary)
static var solid := false  # the 3D edition: players and ball as 3D bodies (Puppet, ADR-005); `rendered` is on with it
const PLAYER_ART := ["Pixel", "Rendered", "3D"]
## How hard the referee is (rules): his card odds in Classic and how fast the
## discipline meter fills in Chaos, times this. [name, factor]; strictness is the index.
const STRICTNESS := [["LENIENT", 0.6], ["NORMAL", 1.0], ["STRICT", 1.5]]
static var strictness := 1
## Chaos modifiers (after FIFA 97 / RTWC 98's cheats), each a toggle in the rules;
## Chaos Football only.
const MODIFIERS := ["giant players", "super goalie", "crazy bounce", "hot potato", "catch-up"]
static var modifiers: Array[String] = []
## What a cup or season is played by, whatever the last friendly had: with its own half length and
## `knockout` (play_fixture).
const NORMAL_RULES := {"indoor": false, "offside": true, "fouls": true, "cards": true, "injuries": true, "strictness": 1,
	"modifiers": []}

var ball: Ball
var home: Team
var away: Team
var humans: Array[Human] = []  # player 1 (home, or away: human_away), player 2 (away) when two play
var referee: Footballer  # follows play, points to free kicks and shows the cards; nobody's team
var referee_gaze := Vector2.UP  # where he looks: toward the ball, turning at REF_TURN (Chaos view cone)
var ref_mood := {}  # Team -> his mood with that side (Chaos); angry, he books faster
var bribed := {}  # Team -> seconds of play he still leans its way (Chaos)
var _bribe_flag := {}  # Team -> seconds until the linesman flags its bribe
var _advantage := {}  # a foul he's playing advantage on: by, victim, from_behind, spot, left
var _late_cards: Array = []  # fouls from advantage played: judged at the next stoppage
var _unseen := {}  # Chaos: a foul behind his back, its victim still down: by, victim, from_behind, left
var _blow_up := {}  # he's fuming at a side: team, left (seconds until the whistle stun)
var referee_cone := true  # false: he sees everything (tests that aren't about him)
var state := State.KICKOFF
var clock := 0.0  # seconds of play (stopped during goals, restarts, breaks)
var half := 1
var half_seconds := half_minutes * 60.0  # real seconds of play per half
var autoplay := false  # AI plays both sides (demo / attract mode)

var dugouts := {}  # Team -> its Dugout, in a manager match; else empty
var speed := 1  # how fast a manager match is played (SPEEDS)
var manager_bar: ManagerBar
var _match_text: MatchText
var _dark := ColorRect.new()  # the floodlights out (Dugout's "lights")

var _state_left := 0.0
var _conceded: Team  # kicks off after the goal (an own goal too)
var _penalty_taker: Footballer
var shootout := {}  # Team -> Array of bools, one per penalty taken in the shoot-out
var _shootout_team: Team  # takes the next (or the current) shoot-out penalty
var _shootout_live := false  # a shoot-out penalty is on its way: see _shootout
var _restart_kind := ""  # "throw-in", "corner" or "goal kick" while state is RESTART
var _restart_taker: Footballer
var _wall: Array[Footballer] = []  # a free kick in range: the defenders in the wall
var _wall_spots: Array[Vector2] = []
var _restart_taken := false  # the taker has started the throw / kick; play on once it's left them
var _placed: Footballer = null  # who has had the ball since before play went on: it was put down for him
var _keeper_held := 0.0  # seconds a keeper has held the ball in his box
var _offside: Array[Footballer] = []  # in an offside position when the last kick was played
var _banner_left := 0.0
var _slow_mo_left := 0.0
var _pause: PauseMenu
var replay: Replay
var _replayed := false  # this goal's instant replay has been shown
var _latest = null  # [[match minute, "LATEST: ..."]]: goals in the round's other fixtures still to come
var _potato_left := HOT_POTATO  # the holder's time left with the ball (hot potato)
var stadium := Stadium.new()
var _crowd := AudioStreamPlayer.new()
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _scoreboard: Scoreboard
var _ticker := Label.new()  # the commentary line, along the top
var _banner := Label.new()
var _player_labels: Array[Label] = []  # each human's controlled player's name, as in FIFA 96
var _discipline_bars: Array[ColorRect] = []  # Chaos: each human's player's discipline meter, under his portrait
var _player_portraits: Array[TextureRect] = []  # and their pixel portrait above it
var _aim_arrows := Node2D.new()  # each human's shot arrow on the grass (see aim_arrow)
var _mood_meter := Node2D.new()  # Chaos: his mood with each side, over his head
var _parry := {}  # a human side's called foul still open to "Sorry, ref!": p, added, left
var detail := {}  # who an event is about, for those the ball can't tell: {kind, p1, p2, ...}, set just before it
var commentary: Commentary
var stats: MatchStats  # for the full-time screen
var cpu: CpuManager  # the CPU side's manager; null when two people play
var _full_time_panel := PanelContainer.new()
var chaos_actions: ChaosActions
var effects: Effects  # bursts, dust, card spins, whistle rings
var line_moves: LineMoves
var control_hints: ControlHints  # the prompts along the bottom


func _ready() -> void:
	UiText.in_match = true
	UiText.apply_font(rendered)
	_bind_inputs()
	Human.bind_inputs(players)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var world := Node2D.new()  # simulation in pitch pixels; visuals are placed through the stadium camera
	add_child(world)

	ball = Ball.new()
	ball.bounds = Pitch.field_rect() if Pitch.indoor else Pitch.field_rect().grow(Pitch.m(Pitch.MARGIN_M) - 4.0)
	if Pitch.indoor:  # off the boards, but into the goals
		ball.mouth = Vector2(GOAL_HALF_WIDTH, Pitch.m(GOAL_DEPTH_M))
		ball.mouth_height = CROSSBAR
	world.add_child(ball)

	home = Team.from_league(home_club)
	away = Team.from_league(away_club)
	if away.clashes_with(home):
		away.wear_change_kit(home)
	home.side = 1
	away.side = -1
	humans.append(Human.new(away if human_away else home, 0))
	if players == 2:
		humans.append(Human.new(away, 1))
	if managed and players == 1 and competition == null:
		autoplay = true  # until he takes over (take_over)
		for t in [home, away]:
			dugouts[t] = Dugout.new(self, t, human_for(t) == null)
	for t in [home, away]:
		var board := CLUBS + "%s_board.png" % t.short
		stadium.club_boards.append(load(board if ResourceLoader.exists(board) else "res://brand/boards/%s.png" % t.short))
		var crowd := CROWDS + "%s.png" % t.short
		stadium.club_crowds.append(load(crowd) if ResourceLoader.exists(crowd) else null)
	stadium.club_colours = [home.colour, away.colour]
	add_child(stadium)
	var squads := Lineup.squads()
	for t in [home, away]:
		var squad: Array = squads.get(t.name, [])
		var everyone := squad
		if competition:  # suspended players aren't picked (Season)
			var out := competition.unavailable(t.name)
			squad = squad.filter(func(e): return not e.name in out)
		var names := squad
		var formation := home_formation if t == home else away_formation
		var sheet := home_sheet if t == home else away_sheet
		if Pitch.indoor:  # five a side: the team sheet is for eleven
			formation = Team.INDOOR_FORMATION
			sheet = {}
		if squad.size() >= 11:
			# no sheet: the default one of the whole squad, so a suspension there too costs one man his place
			var picked := Lineup.checked(squad, formation, sheet if not sheet.is_empty() else Lineup.auto_pick(everyone, formation))
			names = Lineup.entries(squad, picked.xi)
			t.bench = Lineup.entries(squad, picked.bench)
		t.formation = formation
		t.instruct(sheet.get("instructions", {}))
		t.tactics = Lineup.tactics(sheet, formation)
		t.jobs = Team.checked_jobs(sheet.get("jobs"))
		var slots: Array = Team.slots_of(formation)
		for i in slots.size():
			var p := _new_player(t, slots[i], names[i] if i < names.size() else {"number": i + 1})
			t.players.append(p)
			world.add_child(p)

	var black := Color("141414")
	var kit := {"shirt": black, "shirt2": black, "shorts": black, "socks": black, "boots": black}
	referee = Footballer.new()
	referee.team = Team.new("Referee", "REF", kit, kit)
	referee.ball = ball
	referee.name = "Referee"
	referee.speed_factor = 0.9
	referee.anim_names = REFEREE_ART
	referee.skin = REFEREE_SKIN
	referee.hair = REFEREE_HAIR
	referee.art_material = ShaderMaterial.new()
	referee.art_material.shader = preload("res://scripts/referee_card.gdshader")
	world.add_child(referee)

	_start_crowd()
	for i in 6:
		_sfx_players.append(AudioStreamPlayer.new())
		add_child(_sfx_players[i])
	ball.kicked.connect(func(speed): play_sfx("kick" if speed > 400.0 else "pass", linear_to_db(clampf(speed / 600.0, 0.3, 1.0))))
	ball.kicked.connect(func(_speed): _note_offside())
	ball.kicked.connect(func(_speed): _note_shot.call_deferred())  # deferred: the kicker sets kick_kind after the kick
	ball.bounced.connect(func(speed): play_sfx("bounce", linear_to_db(clampf(speed / 300.0, 0.15, 0.7))))
	_add_hud()
	_aim_arrows.top_level = true
	_aim_arrows.z_index = -3000  # on the grass, under every player
	_aim_arrows.draw.connect(_draw_aim_arrows)
	add_child(_aim_arrows)
	_mood_meter.top_level = true
	_mood_meter.z_index = 3000  # over the players
	_mood_meter.draw.connect(_draw_mood_meter)
	add_child(_mood_meter)
	add_child(DebugOverlay.new(self))
	_pause = PauseMenu.new()
	add_child(_pause)
	replay = Replay.new(self)
	add_child(replay)
	stats = MatchStats.new(self)
	commentary = Commentary.new(self)  # after stats: a hat-trick is read off its goals
	if players == 1:
		cpu = CpuManager.new(self, home if human_away else away)
	chaos_actions = ChaosActions.new(self)
	add_child(chaos_actions)
	effects = Effects.new(self)
	add_child(effects)
	line_moves = LineMoves.new(self)
	kickoff(away)
	stadium.follow(ball.position, 0.0)
	if not dugouts.is_empty():
		set_view(view)


## A gamepad was plugged in or out: hand the pads out again.
func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	Human.bind_inputs(players)


func opponent(t: Team) -> Team:
	return away if t == home else home


## The player of `t` that should go for the ball: the outfield player who gets soonest to
## where it can be won (Footballer.time_to).
func chaser(t: Team) -> Footballer:
	var at := ball_target()
	var best: Footballer = null
	var best_time := INF
	for p in t.players:
		if p.role == "G" or p.sent_off:
			continue
		var time := p.time_to(at)
		if time < best_time:
			best = p
			best_time = time
	return best


## A teammate's pass on its way and `p` the man nearest to where it's going?
func _pass_for(p: Footballer) -> bool:
	var from := ball.last_touch
	return ball.holder == null and ball.kick_kind == "pass" and from != null and from != p \
		and from.team == p.team and chaser(p.team) == p


## Where to run to win the ball: a ball in the air where it comes down to head height.
func ball_target() -> Vector2:
	return ball.coming_down(Footballer.HEAD_TOP)


func nearest_opponent_distance(p: Footballer) -> float:
	var d := INF
	for o in opponent(p.team).players:
		d = minf(d, o.position.distance_to(p.position))
	return d


func kickoff(kicking: Team) -> void:
	state = State.KICKOFF
	_wall.clear()
	_state_left = 1.2
	var news := _stoppage_news()
	var centre := Pitch.field_rect().get_center()
	ball.stop_at(centre)
	referee.position = centre + Vector2(0.0, -Pitch.m(12.0))
	for t in [home, away]:
		for p in t.players:
			if p.sent_off:
				continue
			var spot: Vector2 = p.home
			spot.x = minf(spot.x * 0.9, 0.45)
			p.position = t.to_pitch(spot)
			p.velocity = Vector2.ZERO
			p.wish = Vector2.ZERO
			p.facing = 2 if t.side > 0 else 6
	var taker: Footballer = kicking.taker()
	taker.position = centre - Vector2(kicking.side * 12.0, 0)
	ball.take(taker)
	_banner.text = ""
	if news != "":
		flash(news, SUB_BANNER)


## A player for `t` in formation slot `slot`, from his squad entry (data/squads.json; just a
## "number" when the club has no squad).
func _new_player(t: Team, slot: Dictionary, entry: Dictionary) -> Footballer:
	var p := Footballer.new()
	p.team = t
	p.role = slot.role
	p.home = slot.spot
	p.attack_spot = slot.attack
	p.defend_spot = slot.defend
	p.ball = ball
	p.opponents = opponent(t)
	p.number = entry.number
	p.name = "%s %d" % [t.short, p.number]
	p.display_name = entry.get("name", p.name)
	if entry.has("id"):
		p.entry = entry
		p.job = t.jobs.get(str(int(entry.id)), "normal")
		p.stats = entry.get("stats", {})
		if entry.has("skin"):
			p.skin = Color(entry.skin)
			p.hair = Color(entry.hair)
		p.portrait = _portrait(entry)
	p.speed_factor = 1.0 if human_for(t) or not dugouts.is_empty() else 0.94
	return p


## Ask for `entry` (from `t`'s bench) to replace the player in `slot` at the next stoppage.
## False when it isn't allowed: no substitutions left, he isn't on the bench, the man in
## that slot was sent off or is already going off.
func request_sub(t: Team, slot: int, entry: Dictionary) -> bool:
	if t.subs_left - t.pending.size() <= 0 or not entry in t.bench or t.players[slot].sent_off:
		return false
	for s in t.pending:
		if s[0] == slot or s[1] == entry:
			return false
	t.pending.append([slot, entry])
	return true


## A stoppage: the CPU manager's decisions, then the substitutions waiting for it. Banner text, or "".
func _stoppage_news() -> String:
	_cards_held_over()
	var lines: Array = []
	for t in [home, away]:
		var text := _cover_goal(t)
		if text != "":
			lines.append(text)
	if cpu:
		lines.append_array(cpu.at_stoppage())
	_injury_subs()
	var subs := _make_subs()
	if subs != "":
		lines.append(subs)
	for t in [home, away]:  # after the subs: a sub waiting for slot i still takes the man he was meant to
		if t.pending_formation != "" and t.pending_formation != t.formation:
			change_formation(t, t.pending_formation)
			lines.append("%s: %s" % [t.short, t.formation])
		t.pending_formation = ""
	return "\n".join(lines)


## At a stoppage, a penalty or the end: advantage still running is played, and the cards from advantage
## played are shown now; a man fouled behind his back is up again.
func _cards_held_over() -> void:
	if not _advantage.is_empty():
		_late_cards.append(_advantage)
		_advantage = {}
	_unseen = {}
	var due := _late_cards
	_late_cards = []
	for a in due:
		_punish(a)


## `t`'s keeper sent off: a forward (the weakest; else the weakest outfield player) makes way
## for the keeper on the bench, or with no keeper or substitution left goes in goal himself.
## Banner text, or "" (the substitution announces itself).
func _cover_goal(t: Team) -> String:
	if not t.players[0].sent_off:
		return ""
	var keep := func(p: Footballer) -> float: return float(p.entry.get("overall", 60)) - (100.0 if p.role == "F" else 0.0)
	var weakest := -1
	for i in range(1, t.players.size()):
		if not t.players[i].sent_off and (weakest < 0 or keep.call(t.players[i]) < keep.call(t.players[weakest])):
			weakest = i
	if weakest < 0:
		return ""
	swap_slots(t, 0, weakest)
	for e in t.bench:
		if e.position == "GK" and request_sub(t, 0, e):
			return ""
	return "%s: %s GOES IN GOAL" % [t.short, t.players[0].display_name]


## `t` lines up in formation `f` from now on: the keeper stays in goal, the others take the slot
## that suits them best one by one (a slot like the one he had first); men sent off fill the last.
func change_formation(t: Team, f: String) -> void:
	var slots: Array = Team.slots_of(f)
	var free: Array = t.players.slice(1).filter(func(p): return not p.sent_off)
	var out: Array = t.players.slice(1).filter(func(p): return p.sent_off)
	var order: Array = [t.players[0]]
	for i in range(1, slots.size()):
		var best: Footballer = null
		var best_score := -INF
		for p in free:
			var score: float = float(p.entry.get("overall", 60)) * Lineup.fit(p.entry.get("position", ""), slots[i].pos) \
				+ (5.0 if p.role == slots[i].role else 0.0)
			if score > best_score:
				best = p
				best_score = score
		if best:
			free.erase(best)
			order.append(best)
		else:
			order.append(out.pop_front())
	for i in order.size():
		var p: Footballer = order[i]
		t.players[i] = p
		p.role = slots[i].role
		p.home = slots[i].spot
		p.attack_spot = slots[i].attack
		p.defend_spot = slots[i].defend
	t.formation = f


## The players in slots `a` and `b` of `t` trade places in the formation.
func swap_slots(t: Team, a: int, b: int) -> void:
	var p := t.players[a]
	var q := t.players[b]
	var spot := [p.role, p.home, p.attack_spot, p.defend_spot]
	p.role = q.role
	p.home = q.home
	p.attack_spot = q.attack_spot
	p.defend_spot = q.defend_spot
	q.role = spot[0]
	q.home = spot[1]
	q.attack_spot = spot[2]
	q.defend_spot = spot[3]
	t.players[a] = q
	t.players[b] = p


## A badly hurt man goes off: a side no human plays gets the best man on its bench for his slot
## (CpuManager._value); a human gets the substitutions screen. Once per injury; with no subs
## left he plays on, limping.
func _injury_subs() -> void:
	var ask := false  # one screen, however many are hurt
	for t in [home, away]:
		var slots: Array = Team.slots_of(t.formation)
		for i in t.players.size():
			var p: Footballer = t.players[i]
			if p.injury < 2 or p.sent_off or p.injury_seen or t.subs_left - t.pending.size() <= 0:
				continue
			p.injury_seen = true
			if human_for(t) and (not autoplay or not dugouts.is_empty()):
				ask = true
				continue
			var best: Dictionary = {}
			for e in t.bench:
				if (e.position == "GK") == (p.role == "G") and (best.is_empty() \
						or CpuManager._value(e, slots[i].pos) > CpuManager._value(best, slots[i].pos)):
					best = e
			if not best.is_empty():
				request_sub(t, i, best)
	if ask:
		_pause.open_subs()


## Substitutions waiting for the next stoppage made: each sub takes his man's place (slot,
## position on the pitch), the man is parked off it for good. The banner text, or "".
func _make_subs() -> String:
	var lines := []
	for t in [home, away]:
		for s in t.pending:
			var off: Footballer = t.players[s[0]]
			if off.sent_off:
				continue
			lines.append(_make_sub(t, s[0], s[1]))
		t.pending.clear()
	return "SUBSTITUTION\n" + "\n".join(lines) if lines else ""


## `entry` comes on for the man in `slot`, where he stands. Who's on and off, for the banner.
func _make_sub(t: Team, slot: int, entry: Dictionary) -> String:
	var off: Footballer = t.players[slot]
	var p := _new_player(t, {"role": off.role, "spot": off.home, "attack": off.attack_spot, "defend": off.defend_spot}, entry)
	p.position = off.position
	p.facing = off.facing
	if p.job == "normal":  # no job of his own on the sheet: he takes over the other man's
		p.job = off.job
	if human_for(t):
		p.marking = off.marking
	elif human_for(opponent(t)):  # who was on him goes with the new man
		for marker in opponent(t).players:
			if marker.marking == off:
				marker.marking = p
	t.players[slot] = p
	off.add_sibling(p)
	off.drop_puppet()
	t.bench.erase(entry)
	t.subs_left -= 1
	t.subbed_off.append(off)
	if ball.holder == off:
		ball.release()
	for h in humans:
		if h.controlled == off:
			h.controlled = null
			h.switch_lock = 0.0
	off.controlled = false
	off.visible = false
	off.position = OFF_PITCH
	off.velocity = Vector2.ZERO
	off.wish = Vector2.ZERO
	off.touch_cooldown = INF
	event.emit("substitution", t)
	return "%s  ON  %s\n%s  OFF  %s" % [t.short, p.display_name, t.short, off.display_name]


## Leaving mid slow-mo (F1, the pause menu) mustn't leave the game running at Thunder Strike speed.
func _exit_tree() -> void:
	UiText.in_match = false
	UiText.apply_font(rendered)
	Engine.time_scale = 1.0
	if speed != 1:
		Engine.physics_ticks_per_second = TICKS


func _physics_process(delta: float) -> void:
	_see_who_holds()
	replay.record()
	if _slow_mo_left > 0.0:  # real seconds, in physics steps: a timer would let the frame rate change the match
		_slow_mo_left -= 1.0 / Engine.physics_ticks_per_second
		if _slow_mo_left <= 0.0:
			Engine.time_scale = speed
	chaos_actions.tick(delta)
	line_moves.tick()
	_update_hud()
	commentary.tick(delta)
	_ticker.text = commentary.line
	_ticker.visible = commentary.line != "" and not in_text()
	_referee_follows()
	_sorry_ref(delta)
	_tactic_keys(delta)
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left <= 0.0:
			_banner.text = ""
	match state:
		State.KICKOFF:
			_state_left -= delta
			if _state_left <= 0.0:
				state = State.PLAY
				play_sfx("whistle")
		State.GOAL:
			_state_left -= delta
			for t in [home, away]:
				for p in t.players:
					if not p.busy():
						p.wish = Vector2.ZERO
			if _state_left <= 0.0 and not _replayed and replays_on and (not autoplay or not dugouts.is_empty() and view == View.PITCH):
				_replayed = true
				replay.play_clip(replay.highlights[-1] if not replay.highlights.is_empty() else replay.frames.slice(-180), 0.5, true)
				return
			if _state_left <= 0.0:
				if half > 2:  # golden goal
					_full_time("GOLDEN GOAL")
				else:
					kickoff(_conceded)
		State.PENALTY:
			_penalty(delta)
		State.RESTART:
			_restart(delta)
		State.HALF_TIME:
			if not dugouts.is_empty() and dugouts[humans[0].team].talk_due:
				return
			_state_left -= delta
			if _state_left <= 0.0:
				half += 1
				for t in [home, away]:
					t.side = -t.side  # change ends
				kickoff(home if half % 2 == 0 else away)  # the away side kicked off the first half
		State.SHOOTOUT:
			_shootout(delta)
		State.FULL_TIME:
			for t in [home, away]:
				for p in t.players:
					if not p.busy():
						p.wish = Vector2.ZERO
		State.PLAY:
			clock += delta
			for t in [home, away]:
				for p in t.players:
					p.wear(delta / half_seconds * 45.0)
			if cpu:
				cpu.tick(delta)
			for t in dugouts:
				dugouts[t].tick(delta)
			_latest_scores()
			_sub_alerts()
			if _referee_temper(delta) or _watch_advantage(delta) or _late_whistle(delta):
				return
			for t in [home, away]:
				for p in t.players:
					p.discipline = maxf(0.0, p.discipline - DISCIPLINE_COOL * delta)
				ref_mood[t] = maxf(0.0, ref_mood.get(t, 0.0) - MOOD_COOL * delta)
			if clock >= half_end():
				_end_half()
				return
			if not autoplay:
				_switch_control()
			for t in [home, away]:
				var h := human_for(t)
				for p in t.players:
					if p.chaos_lock:
						p.wish = Vector2.ZERO
						continue
					if h and p == h.controlled:
						_human_input(h, p)
					else:
						AI.think(p, self, delta)
			if Pitch.indoor:
				_keep_inside()
			_clear_keepers_box(delta)
			_resolve_possession(delta)
			_hot_potato(delta)
			stats.tick(delta)
			if ball.holder and ball.holder.role != "G":
				ball.holder.team.gain(Supers.GAIN.dribble * delta)
			_check_frame()
			_check_goal()
			_check_out()


func _process(delta: float) -> void:
	if skimming():  # nothing of the pitch shows
		return
	stadium.nearer = BAR_SHIFT_M if manager_bar and manager_bar.open() else 0.0
	stadium.follow(camera_focus(), delta)
	for t in [home, away]:
		for p in t.players:
			p.place(stadium.to_screen(p.position))
	referee.place(stadium.to_screen(referee.position))
	ball.place(stadium.to_screen)
	_make_puppets()
	for p in home.players + away.players + [referee]:
		p.pose_puppet()
	hand_ball(delta)
	_aim_arrows.queue_redraw()
	_mood_meter.queue_redraw()


## The 3D ball into the hands of whoever holds it, once the bodies are posed (live or a replay's).
func hand_ball(delta: float) -> void:
	ball.hold_puppet((home.players + away.players).map(func(p): return p.puppet), delta)


## Who has the ball in his hands, for the 3D edition to show: the thrower, or a keeper in his box
## who got it in play (one taking a goal kick has it on the ground).
func _see_who_holds() -> void:
	var h := ball.holder
	if state != State.PLAY:
		_placed = h
	elif h != _placed:
		_placed = null
	for p in home.players + away.players:
		p.holding = p == h and (ball.in_hands or (_placed != h and keeper_holds(p)))


## The match as it stands drawn again in the player art now set: paused, nothing else does it
## (SettingsMenu over the pause menu).
func redraw() -> void:
	_make_puppets()
	replay.show_live()


## The player art (PLAYER_ART): 0 Pixel, 1 Rendered, 2 3D.
static func player_art() -> int:
	return 2 if solid else 1 if rendered else 0


static func set_player_art(art: int) -> void:
	rendered = art >= 1
	solid = art == 2
	UiText.apply_font(rendered)


## The player art `step` further in the menus: round the three, but past Pixel without FIFA 96's
## sprites (it would only show the Rendered ones again).
static func change_player_art(step: int) -> void:
	var art := posmod(player_art() + step, PLAYER_ART.size())
	if art == 0 and not Anims.has_pixel():
		art = posmod(step, PLAYER_ART.size())
	set_player_art(art)


## The 3D edition's bodies, made when it's first on and for each player who comes on after.
func _make_puppets() -> void:
	stadium.light_bodies(solid)
	if not solid:
		return
	for p in home.players + away.players + [referee]:
		if p.puppet == null:
			stadium.add_child(p.make_puppet())
	if ball.puppet == null:
		stadium.add_child(ball.make_puppet())


## Where the camera looks: the ball, a little toward the one human's man (two players: the ball).
func camera_focus() -> Vector2:
	var focus := ball.position
	if humans.size() == 1 and humans[0].controlled:
		focus = focus.lerp(humans[0].controlled.position, 0.25)
	return focus


## A manager match shown as text now?
func in_text() -> bool:
	return view != View.PITCH and not dugouts.is_empty() and not (replay and replay.playing)


## Only the highlights to be shown?
func highlights_only() -> bool:
	return view == View.HIGHLIGHTS and autoplay and not dugouts.is_empty()


## ... and now on the way to the next, fast and unseen.
func skimming() -> bool:
	return highlights_only() and state != State.FULL_TIME


func set_view(v: View) -> void:
	view = v
	if skimming():
		set_speed(SKIM_SPEED)
	elif speed == SKIM_SPEED:
		set_speed(1)
	stadium.visible = not skimming()


## A replay starts (`on`) or ends: the pitch in view, without the manager's text and bar; with `heard`
## its sounds too, though the match stands still.
func show_replay(on: bool, heard: bool) -> void:
	if not dugouts.is_empty():
		_match_text.visible = in_text()
		manager_bar.visible = not on
	stadium.visible = on or not skimming()
	for n in [_mood_meter, _aim_arrows, effects, chaos_actions, control_hints]:  # over the men where they are now, and the prompts
		n.visible = not on
	chaos_actions.update_labels()
	if on:
		stadium.nearer = 0.0
		_make_puppets()  # somebody may have come on unseen
	for p in _sfx_players + [_crowd]:
		p.process_mode = Node.PROCESS_MODE_ALWAYS if on and heard else Node.PROCESS_MODE_INHERIT


## What's written over the pitch, for a replay to show again: both scores, the minute, the banner and
## the commentary.
func hud() -> Array:
	return [home.score, away.score, minute(), _banner.text, commentary.line]


## ... written as it was `then`; `live`: that's now, and it goes on from here.
func show_hud(then: Array, live: bool) -> void:
	_scoreboard.then = [] if live else then
	_banner.text = then[3]
	_ticker.text = then[4]
	_ticker.visible = then[4] != "" and not in_text()
	_banner.visible = not in_text()


## The bar of `t` is its manager's to spend: his players leave it alone.
func saves_energy(t: Team) -> bool:
	return autoplay and not dugouts.is_empty() and human_for(t) != null


## Is `t`'s manager's dirty trick `id` working?
func _trick(t: Team, id: String) -> bool:
	return dugouts.has(t) and dugouts[t].running.has(id)


## Plays a manager match `s` times as fast: more physics steps, each as long as ever, so it's
## the same match.
func set_speed(s: int) -> void:
	speed = s
	Engine.physics_ticks_per_second = TICKS * s
	Engine.time_scale = s * (0.3 if _slow_mo_left > 0.0 else 1.0)


## The manager plays himself from now on (`on`), as in any match, or goes back to the touchline.
func take_over(on: bool) -> void:
	if dugouts.is_empty() or state == State.FULL_TIME or on != autoplay:
		return
	autoplay = not on
	if on:
		set_view(View.PITCH)
		set_speed(1)
	else:
		var h := humans[0]
		_mark_pass_target(h, null)
		h.charging = false
		if h.controlled:
			h.controlled.charge = 0.0
			h.controlled.controlled = false
			h.controlled = null
	flash("YOU PLAY" if on else "BACK ON THE TOUCHLINE", 1.2)


## The human (player 1 or 2) playing `t`, or null for an AI side.
func human_for(t: Team) -> Human:
	for h in humans:
		if h.team == t:
			return h
	return null


func _switch_control() -> void:
	for h in humans:
		var current := h.controlled
		var best: Footballer
		h.switch_lock = maxf(0.0, h.switch_lock - get_physics_process_delta_time())
		if ball.holder and ball.holder.team == h.team:
			best = ball.holder
		elif Input.is_action_just_pressed(h.action("switch")) and not (chaos and Input.is_action_pressed(h.action("special"))):  # manual: the next-nearest teammate to the ball
			for p in h.team.players:
				if p != current and p.role != "G" and (best == null
						or p.position.distance_to(ball.position) < best.position.distance_to(ball.position)):
					best = p
			h.switch_lock = 1.0
		elif h.switch_lock > 0.0:
			best = current
		else:
			best = chaser(h.team)
			if current and current.role != "G" and not ball.holder == current \
					and current.position.distance_to(ball.position) < best.position.distance_to(ball.position) + 30.0:
				best = current
		if best != current:
			if current:
				current.controlled = false
			h.controlled = best
			best.controlled = true
			best.marker = h.marker()


## Shoot fires on release: tap = normal shot, hold = more power, hold THUNDER_HOLD with
## a full bar = Thunder Strike. A combo entered just before pressing (see ComboInput)
## turns the shot into that super if the bar allows.
func _human_input(h: Human, p: Footballer) -> void:
	p.wish = h.stick()
	var now := clock
	h.combo.feed(ComboInput.direction(p.wish, p.team.side), now)
	var aim: Vector2 = Anims.FACING_VECTORS[p.facing] if p.wish == Vector2.ZERO else p.wish.normalized()
	if p.wish == Vector2.ZERO and _pass_for(p):  # auto-receive: hands off the stick, he goes to meet it
		p.wish = ((AI.chase_spot(self) - p.position) / 10.0).limit_length(1.0)
	if chaos and _special_input(h, p, aim):
		return
	_mark_pass_target(h, AI.best_pass(p, self, aim) if p.has_ball() else null)
	if h.charging and not p.has_ball():
		h.charging = false
		p.charge = 0.0
	h.air_request_left = maxf(0.0, h.air_request_left - get_physics_process_delta_time())
	if not p.has_ball() and _ball_coming_in_air(p):
		for action in ["shoot", "pass"]:  # a header / volley: at goal, or to a teammate
			if Input.is_action_just_pressed(h.action(action)):
				h.air_request = action
				h.air_request_left = AIR_REQUEST
	if p.role == "G" and p.has_ball() and not keeper_may_release(p):
		h.charging = false
		p.charge = 0.0
		return  # opponents still close: he holds it
	if p.has_ball() and Input.is_action_just_pressed(h.action("switch")):  # with the ball: a skill move or a dodge
		var move := h.combo.skill_move(now)
		if move == "" or not skill_move(p, move):
			p.dodge()
		h.combo.clear()
	if Input.is_action_just_pressed(h.action("shoot")):
		if p.has_ball():
			h.charging = true
			h.charge_time = 0.0
			h.pending_combo = h.combo.detect(now)
		elif h.air_request_left <= 0.0 and not (h.combo.double_tap(now) and body_check(p)):
			p.slide()
			if p.sliding():
				effects.play("dust_puff", p.position)
	elif h.charging:
		h.charge_time += get_physics_process_delta_time()
		var full := p.team.energy >= Supers.cost("thunder")
		p.charge = minf(h.charge_time / THUNDER_HOLD, 1.0) if full else minf(h.charge_time / 0.6, 0.99)
		if not Input.is_action_pressed(h.action("shoot")) or h.charge_time > 1.5:
			h.charging = false
			p.charge = 0.0
			var target := _aim_shot(p, aim)
			var fired := h.charge_time >= THUNDER_HOLD and try_super(p, "thunder", _aim_shot(p, (p.team.goal_attacked() - p.position).normalized()))
			if not fired and h.pending_combo != "":
				fired = combo_move(p, h.pending_combo, target, aim)
			if not fired:
				if h.pending_combo != "":
					control_hints.combo_short(h, p, h.pending_combo)
				p.shoot(target, clampf(h.charge_time / 0.6, 0.0, 1.0))
			h.combo.clear()
	elif Input.is_action_just_pressed(h.action("pass")) and p.has_ball():
		var mate := AI.best_pass(p, self, aim)
		if mate == null and p.role == "G":  # a keeper never plays it blind: best mate anywhere, else a punt upfield
			mate = AI.best_pass(p, self, Vector2.ZERO)
			aim = Vector2(p.team.side, 0.0)
		if mate and is_cross(p, mate):
			p.cross_to(mate)
		elif mate:
			p.pass_to(mate)
		elif p.role == "G":
			p.kick_to(p.position + aim * 450.0, 520.0, 300.0, "kick")
		else:
			p.kick_to(p.position + aim * 250.0, 380.0, 20.0, "kick")


## Chaos: hold special and press shoot, pass or switch for what that button's special is now
## (see ChaosActions.pick); special pressed and let go on its own, the referee's. True when
## the press went to a special (done or not): the button does nothing else.
func _special_input(h: Human, p: Footballer, aim: Vector2) -> bool:
	if Input.is_action_just_pressed(h.action("special")):
		h.special_used = false
	if Input.is_action_just_released(h.action("special")) and not h.special_used:
		var id := chaos_actions.pick(h, "")
		if id != "":
			chaos_actions.activate(h, id, aim)
		return false
	if not Input.is_action_pressed(h.action("special")):
		return false
	for button in ["shoot", "pass", "switch"]:
		if not Input.is_action_just_pressed(h.action(button)):
			continue
		h.special_used = true
		var id := chaos_actions.pick(h, button)
		var done := false
		if id == "line":
			done = combo_move(p, "fireball", _aim_shot(p, aim), aim)
			if not done:
				control_hints.combo_short(h, p, "fireball")
		elif id != "":
			done = chaos_actions.activate(h, id, aim)
		if done:
			h.charging = false
			p.charge = 0.0
		h.combo.clear()
		return true
	return false


## The shot arrow for `h`'s player while he has the ball: from him toward where a shot
## would go, 50 px long untouched, up to 170 px at full power as shoot is held; ring
## colour turning orange with power, the Thunder Strike colour once one is ready.
## Empty when there's nothing to show.
func aim_arrow(h: Human) -> Dictionary:
	var p := h.controlled
	if autoplay or state != State.PLAY or p == null or not p.has_ball():
		return {}
	var aim: Vector2 = Anims.FACING_VECTORS[p.facing] if p.wish == Vector2.ZERO else p.wish.normalized()
	var colour := h.marker().lerp(Color(1.0, 0.35, 0.1), p.charge)
	if p.charge >= 1.0:
		colour = Supers.LIST.thunder.colour
	return {"from": p.position, "dir": (_aim_shot(p, aim) - p.position).normalized(),
		"length": lerpf(50.0, 170.0, p.charge), "width": lerpf(4.5, 8.0, p.charge), "colour": colour}


## Drawn on the pitch plane: the arrow's outline in pitch pixels, each corner projected.
func _draw_aim_arrows() -> void:
	if chaos and referee_cone:  # the referee's view cone, faint on the grass
		var fan := PackedVector2Array()
		var area := Pitch.field_rect().grow(Pitch.m(3.0))
		for q in [referee.position] + range(9).map(func(i): return referee.position + referee_gaze.rotated(lerpf(-REF_VIEW_ANGLE, REF_VIEW_ANGLE, i / 8.0)) * REF_VIEW_RANGE):
			var at := stadium.to_screen((q as Vector2).clamp(area.position, area.end))
			fan.append(Vector2(at.x, at.y))
		if not Geometry2D.triangulate_polygon(fan).is_empty():  # by a touchline the clamped points can fold flat
			var fade := PackedColorArray([Color(1.0, 1.0, 0.75, 0.3)])  # clear at its far end: no hard edge on the pitch
			fade.resize(fan.size())
			for i in range(1, fan.size()):
				fade[i] = Color(1.0, 1.0, 0.75, 0.0)
			_aim_arrows.draw_polygon(fan, fade)
	for h in humans:
		var a := aim_arrow(h)
		if a.is_empty():
			continue
		var d: Vector2 = a.dir
		var side: Vector2 = d.orthogonal() * a.width
		var from: Vector2 = a.from + d * 14.0  # clear of his feet
		var tip: Vector2 = from + d * a.length
		var neck := tip - d * 16.0
		var screen := PackedVector2Array()
		for q in [from + side, neck + side, neck + side * 2.6, tip, neck - side * 2.6, neck - side, from - side]:
			var at := stadium.to_screen(q)
			screen.append(Vector2(at.x, at.y))
		_aim_arrows.draw_colored_polygon(screen, Color(a.colour, 0.75))


func _mark_pass_target(h: Human, target: Footballer) -> void:
	if h.pass_target == target:
		return
	if h.pass_target:
		h.pass_target.pass_marker = Color.TRANSPARENT
	h.pass_target = target
	if target:
		target.pass_marker = h.marker()


## Spend energy on a super-shot by `p`. False (and nothing happens) if the bar is too low.
## The bar is spent, and the fanfare plays, only once his foot meets the ball.
func try_super(p: Footballer, kind: String, target: Vector2) -> bool:
	if not chaos or p.team.energy < Supers.cost(kind) or not p.has_ball() or p.busy():
		return false
	_super_connects(p, kind, target)
	return true


func _super_connects(p: Footballer, kind: String, target: Vector2) -> void:
	if not await p.super_shot(kind, target):
		return  # lost it in the wind-up
	p.team.energy = maxf(0.0, p.team.energy - Supers.cost(kind))
	flash(Supers.LIST[kind].title, 1.6)
	event.emit(kind, p.team)
	effects.play("impact_burst", ball.position, ball.z, 1.6 if kind == "thunder" else 1.0)
	stadium.shake = 0.25
	if kind == "thunder":
		Engine.time_scale = 0.3 * speed
		_slow_mo_left = SLOW_MO_SECONDS
		stadium.shake = 0.8


## The move a combo entered before shoot makes: ↓↘→ is the player's line move (LineMoves),
## the Fireball for a striker; anything else the super of that name.
func combo_move(p: Footballer, kind: String, target: Vector2, aim: Vector2) -> bool:
	if kind == "fireball" and not LineMoves.for_line(p).is_empty():
		return chaos and line_moves.start(p, aim)
	return try_super(p, kind, target)


## Aim assist: when roughly facing the goal, shoot at it, biased to the side you lean.
func _aim_shot(p: Footballer, aim: Vector2) -> Vector2:
	var goal := p.team.goal_attacked()
	var to_goal := (goal - p.position).normalized()
	if aim.dot(to_goal) > 0.3 and p.position.distance_to(goal) < 700.0:
		return goal + Vector2(0, aim.y * GOAL_HALF_WIDTH * 0.7)
	return p.position + aim * 500.0


func _resolve_possession(delta: float) -> void:
	if ball.holder == null and Supers.unstoppable(ball.power):
		_plough_through()
		return
	if ball.holder == null:
		if ball.z > CROSSBAR * 1.2:
			return
		var best: Footballer = null
		var best_d := INF
		var best_in_air := false  # best meets it with his head, foot or chest, rather than taking it
		for t in [home, away]:
			for p in t.players:
				if p.touch_cooldown > 0.0 or (p.busy() and not p.sliding() and not p.diving()):
					continue
				var keeper: bool = p.role == "G" and p.position.distance_to(t.goal_defended()) < 200.0
				var reach := keeper_reach(p) if keeper else Footballer.REACH
				if not keeper and ball.kick_kind in ["pass", "cross"] and ball.last_touch and ball.last_touch.team != t:
					reach *= p.skill("interceptions", 0.8, 1.6)  # cutting out the other side's pass
				var in_air := not keeper and ball.z > 12.0
				if in_air and (ball.z > p.head_reach() or p.busy() or (ball.kick_kind == "rainbow" and ball.vz > 0.0)):
					continue
				var d := minf(p.feet_front().distance_to(ball.position), p.position.distance_to(ball.position))
				if d >= reach:
					continue
				if d < best_d:
					best = p
					best_d = d
					best_in_air = in_air
		if best and best_in_air:
			var winner := _air_duel(best)
			if not _caught_offside(winner):
				_air_touch(winner)
		elif best:
			_take(best)
		return
	var holder := ball.holder
	if keeper_holds(holder):
		return
	for o in opponent(holder.team).players:
		if o.chaos_lock:
			continue
		if o.body_checking() and o.touch_cooldown <= 0.0 and o.position.distance_to(holder.position) < Footballer.REACH + 8.0:
			_body_check_hits(o, holder)
			return
		if o.feet_front().distance_to(ball.position) > Footballer.REACH + 2.0 or o.touch_cooldown > 0.0:
			continue
		if o.sliding() and not holder.dodging() and not _human_controls(holder) \
				and randf() < holder.skill("reactions", 0.1, 0.45):
			holder.dodge()  # the AI sees it coming (one chance per slide: it's spent below either way)
		if holder.dodging():
			if o.sliding():
				o.touch_cooldown = 0.6  # the slide goes under him
				if chaos:
					flash("DODGE!", 0.8)
					holder.team.gain(DODGE_GAIN)
				event.emit("dodge", holder.team)
			continue
		var from_behind: bool = Anims.FACING_VECTORS[o.facing].dot(Anims.FACING_VECTORS[holder.facing]) > 0.5
		if o.sliding() and from_behind and fouls_on:
			_maybe_injure(o, holder, "behind")
			_foul(o, holder)
			return
		if o.sliding() and randf() > o.skill("slidingTackle", 0.55, 1.0):
			o.touch_cooldown = 0.6  # missed: one try per slide
			if fouls_on and randf() < FOUL_MISS:  # took the man instead
				_maybe_injure(o, holder, "front")
				_foul(o, holder, false)
				return
			continue
		if o.sliding() or randf() < steal_rate(o, holder) * delta:
			ball.release()
			ball.last_touch = o  # his touch: if it runs out, it's the other side's ball
			ball.kick(Anims.FACING_VECTORS[o.facing] * 90.0, 0.0)
			ball.kick_kind = ""  # a tackle, not a pass: nobody's offside for it
			holder.touch_cooldown = 0.6
			o.team.gain(Supers.GAIN.tackle)
			if o.sliding() and randf() >= holder.skill("balance", 0.0, 0.5):  # good balance: stays up
				knock_down(holder, "fall")
			return


## A skill move by `p` with the ball (see Footballer.skill_touch). The nutmeg slips it
## through the legs of the opponent in front and on 5 m (dribbling against his
## defensiveAwareness; when it fails he has it). The rainbow flicks it over everyone's head
## to land 5 m on (ballControl, or it drops short). The backheel plays it to a teammate
## behind. In Chaos, beating an opponent with one flashes and earns energy. A player
## without the skill-move stars for it (SKILL_STARS) can't: false, as when he's busy.
func skill_move(p: Footballer, kind: String) -> bool:
	if not p.has_ball() or p.busy() or int(p.entry.get("skill_moves", 3)) < SKILL_STARS[kind]:
		return false
	var ahead: Vector2 = Anims.FACING_VECTORS[p.facing]
	var o := opponent_ahead(p)
	var beaten: Footballer = null
	var v := ahead * 200.0
	var up := 0.0
	var touch := "dribble"
	match kind:
		"nutmeg":
			if o and randf() < nutmeg_odds(p, o):
				beaten = o
		"rainbow":
			if randf() < p.skill("ballControl", 0.5, 1.0):
				v = ahead * 120.0
				up = 370.0  # up to 76 px: nobody touches it going up
				touch = "rainbow"
				beaten = o
			else:  # scuffed: drops at his feet
				v = ahead * 60.0
				up = 150.0
		"bckheel":
			var mate := AI.best_pass(p, self, -ahead)
			var to := mate.position + mate.velocity * 0.4 if mate else p.position - ahead * 80.0
			var err := p.skill("shortPassing", 40.0, 4.0) * p.pressure_factor()
			to += Vector2(randf_range(-err, err), randf_range(-err, err))
			v = (to - p.position).normalized() * clampf(p.position.distance_to(to) * 1.6, 180.0, 420.0)
			up = 20.0
			touch = "pass"
	if beaten:
		beaten.touch_cooldown = Footballer.SKILL_MOVES[kind][0] + 0.8  # left standing, from now: the wind-up is safe from him
	_skill_connects(p, kind, v, up, touch, beaten)
	return true


## The skill move's event, and the Chaos fanfare for beating a man, once the touch is made.
func _skill_connects(p: Footballer, kind: String, v: Vector2, up: float, touch: String, beaten: Footballer) -> void:
	if not await p.skill_touch(kind, v, up, touch):
		return  # lost it in the wind-up
	event.emit(kind, p.team)
	if beaten and chaos:
		flash("NUTMEG!" if kind == "nutmeg" else "RAINBOW!", 0.8)
		p.team.gain(SKILL_GAIN)


## Chance a nutmeg by `p` gets through `o`'s legs: even between equals.
func nutmeg_odds(p: Footballer, o: Footballer) -> float:
	return clampf(0.5 * p.skill("dribbling", 0.6, 1.4) / o.skill("defensiveAwareness", 0.6, 1.4), 0.1, 0.9)


## The nearest opponent right in front of `p` (within NUTMEG_RANGE, 45 degrees either side
## of where he faces), or null.
func opponent_ahead(p: Footballer) -> Footballer:
	var best: Footballer = null
	for o in opponent(p.team).players:
		var off := o.position - p.position
		if off.length() < NUTMEG_RANGE and off.normalized().dot(Anims.FACING_VECTORS[p.facing]) > 0.7 \
				and (best == null or off.length() < best.position.distance_to(p.position)):
			best = o
	return best


## Chaos special: a shoulder barge (a dash, then shoot, without the ball). Costs energy.
func body_check(p: Footballer) -> bool:
	if not chaos or p.has_ball() or p.team.energy < BODY_CHECK_COST or not p.body_check():
		return false
	p.team.energy -= BODY_CHECK_COST
	event.emit("body check", p.team)
	return true


## A body check reaches the dribbler: strength against strength (and his balance) decides
## who goes down. One try per barge. A dodge beats it.
func _body_check_hits(o: Footballer, holder: Footballer) -> void:
	o.touch_cooldown = 1.0
	if holder.dodging():
		return
	offence(o, holder.position, "body check")
	stadium.shake = maxf(stadium.shake, 0.2)
	if randf() < body_check_odds(o, holder):
		ball.release()
		ball.kick(Anims.FACING_VECTORS[o.facing] * 120.0, 0.0)
		ball.last_touch = o
		holder.touch_cooldown = 0.8
		o.touch_cooldown = 0.3  # he can run onto it
		flash("BODY CHECK!", 1.0)
		effects.play("impact_burst", holder.position, Pitch.m(1.0))
		knock_down(holder, "stumble")
		_maybe_injure(o, holder, "body check")
		event.emit("body check won", o.team)
	else:
		knock_down(o, "stumble")  # bounced off him
		o.velocity = Vector2.ZERO


## `p` goes down (`anim`): it tires him, and in Chaos a tired player gets up dizzy.
func knock_down(p: Footballer, anim: String) -> void:
	p.perform(anim)
	effects.play("dust_puff", p.position)
	p.fatigue = minf(1.0, p.fatigue + KNOCK_FATIGUE)
	if chaos and p.fatigue >= DIZZY_AT and p.dizzy_left <= 0.0:
		p.dizzy_left = DIZZY_TIME
		flash("DIZZY!", 1.0)
		event.emit("dizzy", p.team)


## Chance a body check by `o` knocks `holder` off the ball: even between equals.
func body_check_odds(o: Footballer, holder: Footballer) -> float:
	return clampf(0.5 * o.skill("strength", 0.6, 1.4) / holder.skill("strength", 0.6, 1.4) / holder.skill("balance", 0.9, 1.1), 0.1, 0.9)


func _human_controls(p: Footballer) -> bool:
	var h := human_for(p.team) if not autoplay else null
	return h != null and h.controlled == p


## A human's player with a ball in the air coming his way (pressing shoot then heads or
## volleys it instead of sliding).
func _ball_coming_in_air(p: Footballer) -> bool:
	return ball.holder == null and (ball.z > 12.0 or ball.vz > 0.0) and ball_target().distance_to(p.position) < 90.0


## An outfield player meets a ball in the air: at goal near the opponents' goal, cleared
## near his own, headed on to a teammate in between, or chested down when it's low. A
## human's shoot / pass press (just before) chooses: at goal, or to a teammate.
func _air_touch(p: Footballer) -> void:
	var goal := p.team.goal_attacked()
	var high := ball.z > Footballer.CHEST_HEIGHT
	var h := human_for(p.team) if not autoplay else null
	var aim := Vector2.ZERO
	var choice := "control"
	if h and h.controlled == p and h.air_request_left > 0.0:
		choice = h.air_request
		h.air_request_left = 0.0
		aim = h.stick().normalized()
	elif p.position.distance_to(goal) < AIR_SHOT_RANGE:
		choice = "shoot"
	elif p.position.distance_to(p.team.goal_defended()) < CLEAR_RANGE:
		choice = "clear"
	elif high:
		choice = "pass"
	var anim := "header" if high else "vollkck"
	match choice:
		"shoot":
			var stat := "headingAccuracy" if high else "volleys"
			var target := _aim_shot(p, aim) if aim != Vector2.ZERO else goal + Vector2(0, randf_range(-0.6, 0.6) * GOAL_HALF_WIDTH)
			var miss := p.skill(stat, 50.0, 8.0)
			target += Vector2(0.0, randf_range(-miss, miss))
			if not high and randf() < 0.3:
				anim = "divehed"  # a diving header to a low cross
			var speed := 420.0 if anim != "vollkck" else 600.0 * p.skill("shotPower", 0.88, 1.12)
			p.air_touch(anim, (target - ball.position).normalized() * speed, -40.0 if anim != "vollkck" else 40.0, "shot")
			event.emit("volley" if anim == "vollkck" else "header", p.team)
		"clear":  # upfield and out toward the nearer touchline
			var wing := signf(ball.position.y - Pitch.field_rect().size.y / 2.0)
			p.air_touch(anim, Vector2(p.team.side, 0.6 * wing).normalized() * 420.0, 220.0, "pass")
			event.emit("clearance", p.team)
		"pass":
			var mate := AI.best_pass(p, self, aim)
			var to := mate.position if mate else p.position + Vector2(p.team.side * 200.0, 0.0)
			p.air_touch("header", (to - ball.position).normalized() * clampf(ball.position.distance_to(to) * 1.4, 200.0, 380.0), 120.0, "pass")
			event.emit("header", p.team)
		_:
			p.air_touch("chest")
			_take(p)


## `p` is about to meet a ball in the air: a stronger opponent close enough to go up with
## him (10 px beyond reach, the ball within his reach) wins it instead.
func _air_duel(p: Footballer) -> Footballer:
	var winner := p
	for o in opponent(p.team).players:
		if o.role == "G" or o.busy() or o.touch_cooldown > 0.0 or ball.z > o.head_reach():
			continue
		if o.position.distance_to(ball.position) < Footballer.REACH + 10.0 \
				and o.skill("strength", 0.0, 1.0) > winner.skill("strength", 0.0, 1.0):
			winner = o
	return winner


## Out wide within `metres` of the goal line `p` attacks.
func wide_within(p: Footballer, metres: float) -> bool:
	return p != null and absf(p.position.y - Pitch.field_rect().size.y / 2.0) > Pitch.box_half_width() * 0.7 \
		and absf(p.team.goal_attacked().x - p.position.x) < Pitch.m(metres)


## Out wide in the last third: a pass from here to a teammate in the box is a cross.
func wide_in_final_third(p: Footballer) -> bool:
	return wide_within(p, Pitch.length_m() / 3.0)


## A pass from `p` to `mate` that's a cross: from out wide in the last third to a teammate
## in the box, or running into it (where he'll be when the ball comes down).
func is_cross(p: Footballer, mate: Footballer) -> bool:
	return wide_in_final_third(p) and in_penalty_area(mate.position + mate.velocity * 0.8, opponent(p.team))


## Keeper's reach for a ball: reflexes standing, diving in a dive.
func keeper_reach(k: Footballer) -> float:
	var reach := DIVE_REACH * k.skill("gkDiving", 0.8, 1.2) if k.diving() else KEEPER_REACH * k.skill("gkReflexes", 0.8, 1.2)
	return reach * (SUPER_GOALIE if modifier("super goalie") or _trick(k.team, "goalie") else 1.0)


## A Chaos modifier switched on in the rules (never in Classic).
static func modifier(name: String) -> bool:
	return chaos and name in modifiers


## Hot potato: nobody but a keeper keeps the ball for more than HOT_POTATO seconds; then
## it jumps off his foot, anywhere.
func _hot_potato(delta: float) -> void:
	var holder := ball.holder
	if holder == null or holder.role == "G" or not (modifier("hot potato") or _trick(opponent(holder.team), "potato")):
		_potato_left = HOT_POTATO
		return
	_potato_left -= delta
	if _potato_left > 0.0:
		return
	_potato_left = HOT_POTATO
	ball.release()
	ball.kick(Vector2.RIGHT.rotated(randf() * TAU) * 220.0, 140.0)
	ball.kick_kind = ""
	holder.touch_cooldown = 0.8
	flash("HOT POTATO!", 0.8)


## Chance per second that `tackler`, touching the ball, takes it off `holder`.
func steal_rate(tackler: Footballer, holder: Footballer) -> float:
	return STEAL_RATE * tackler.skill("standingTackle", 0.5, 1.5) / holder.skill("ballControl", 0.6, 1.4) \
		* tackler.skill("strength", 0.8, 1.2) / holder.skill("strength", 0.8, 1.2) \
		* (GIANT_STRENGTH if tackler.giant else 1.0) / (GIANT_STRENGTH if holder.giant else 1.0)


## A keeper with the ball in his hands can't be challenged: opponents (AI or human)
## walk out of his penalty area until he has played it.
func _clear_keepers_box(delta: float) -> void:
	var k := ball.holder
	if k == null or not keeper_holds(k):
		_keeper_held = 0.0
		return
	_keeper_held += delta
	for p in opponent(k.team).players:
		if in_penalty_area(p.position, k.team) and not p.busy():
			p.wish = Vector2(k.team.side, 0.0)  # away from the keeper's goal


## A keeper holding the ball in his box may play it once opponents are KEEPER_CLEAR away, or
## after KEEPER_MAX_HOLD seconds (the AI and a human alike). Out of his box it's at his feet,
## as anyone's: he plays it when he likes.
func keeper_may_release(k: Footballer) -> bool:
	return not keeper_holds(k) or nearest_opponent_distance(k) >= KEEPER_CLEAR or _keeper_held >= KEEPER_MAX_HOLD


## `k` is a keeper with the ball in his hands: in his own penalty area. Nobody may challenge him.
func keeper_holds(k: Footballer) -> bool:
	return k.role == "G" and k.has_ball() and in_penalty_area(k.position, k.team)


## Fireball / Thunder: anyone in the way is knocked flat. A keeper can sometimes
## smother a fireball; nobody holds a Thunder Strike.
func _plough_through() -> void:
	for t in [home, away]:
		for p in t.players:
			if p == ball.last_touch or p.touch_cooldown > 0.0:
				continue
			var reach := KEEPER_REACH if p.role == "G" else Footballer.REACH + 4.0
			if p.position.distance_to(ball.position) > reach:
				continue
			if p.role == "G" and ball.power == "fireball" and randf() < 0.3:
				_take(p)
				return
			knock_down(p, "fall")
			p.touch_cooldown = 1.0
			p.velocity = ball.velocity.normalized() * 120.0
			ball.velocity *= 0.92
			stadium.shake = maxf(stadium.shake, 0.2)


func _take(p: Footballer) -> void:
	if _caught_offside(p):
		return
	_offside.clear()
	var fast := ball.velocity.length() > 250.0
	var shot_on_goal := ball.last_touch != null and ball.last_touch.team != p.team
	if ball.kick_kind in ["pass", "cross"] and ball.last_touch and ball.last_touch != p and ball.last_touch.team == p.team:
		p.team.gain(Supers.GAIN.pass)
	ball.kick_kind = ""
	if p.role == "G" and fast and shot_on_goal and randf() < spill_odds(p):
		_spill(p)
		return
	if p.role != "G" and ball.last_touch != p and randf() < heavy_touch_odds(p, ball.velocity.length()):
		_heavy_touch(p)
		return
	ball.take(p)
	if p.role == "G" and fast:
		if not p.diving():
			p.perform("gjmctch" if ball.z > 30.0 else "gmdctch" if ball.z > 12.0 else "glwctch")
		p.think_timer = 0.0
		if shot_on_goal:
			_saved(p)


## Chance a keeper can't hold a hard shot he gets to: gkHandling 40 spills 40%, 67.5
## (or no squad) and up hold everything.
func spill_odds(k: Footballer) -> float:
	return maxf(0.0, k.skill("gkHandling", 0.4, -0.4))


## Chance an outfield player's first touch on a ball coming at `speed` px/s gets away from
## him: none below what his reactions handle (360 px/s at 40, 240 at 95), rising over the
## next 300 px/s; at most 50% (ballControl 40) to none (95).
func heavy_touch_odds(p: Footballer, speed: float) -> float:
	return clampf((speed - p.skill("reactions", 360.0, 240.0)) / 300.0, 0.0, 1.0) * p.skill("ballControl", 0.5, 0.0)


## A heavy first touch: the ball runs on 2-4 m off him, loose (his touch, if it goes out).
func _heavy_touch(p: Footballer) -> void:
	ball.last_touch = p
	ball.kick(ball.velocity.normalized().rotated(randf_range(-0.6, 0.6)) * randf_range(40.0, 80.0), 30.0)
	p.touch_cooldown = 0.35


## A shot the keeper got to but couldn't hold: parried out in front of him, loose.
func _spill(k: Footballer) -> void:
	ball.last_touch = k
	ball.kick(Vector2(k.team.side * randf_range(120.0, 200.0), randf_range(-160.0, 160.0)), 60.0)
	k.touch_cooldown = 0.6
	_saved(k)


func _saved(k: Footballer) -> void:
	flash("SAVE!", 1.2)
	event.emit("save", k.team)
	play_sfx("ooh", -4.0)
	k.team.gain(Supers.GAIN.save)


## Chance that `by` taking a man down (`kind`: "behind", "front", "body check") hurts him: the
## kind, the fouler's aggression, and more when the referee didn't see it (`unseen`).
func injure_odds(by: Footballer, kind: String, unseen: bool) -> float:
	return INJURY[kind] * by.skill("aggression", 0.7, 1.3) * (INJURY_UNSEEN if unseen else 1.0)


## `by` took `victim` down: maybe he's hurt, a knock or (SEVERE of them) badly (the option).
func _maybe_injure(by: Footballer, victim: Footballer, kind: String) -> void:
	if not injuries_on or victim.injury == 2 or randf() >= injure_odds(by, kind, not referee_sees(victim.position)):
		return
	victim.injury = 2 if randf() < SEVERE else 1
	event.emit("injury", victim.team)


## Slide tackle that took the player, not the ball: a free kick where it happened (a penalty
## in the box), and maybe a card, likelier from behind and from an aggressive player.
func _foul(by: Footballer, victim: Footballer, from_behind := true) -> void:
	knock_down(victim, "fall")
	victim.touch_cooldown = 0.0
	by.touch_cooldown = 1.0  # one foul per slide: the slider is still on the ball for a moment
	if not referee_sees(victim.position):  # Chaos: play on
		flash("REF DIDN'T SEE IT!", 1.2)
		detail = {"kind": "unseen foul", "p1": by, "p2": victim}
		event.emit("unseen foul", by.team)
		_unseen = {"by": by, "victim": victim, "from_behind": from_behind, "left": LATE_LOOK}
		return
	_call_foul(by, victim, from_behind)


## The referee saw `by` foul `victim`: a free kick or penalty, and maybe a card. Unless the
## ball runs on to one of the fouled side and it isn't in the box: advantage (see _watch_advantage).
func _call_foul(by: Footballer, victim: Footballer, from_behind: bool) -> void:
	if bribed.has(by.team):  # Chaos: he looks the other way
		flash("PLAY ON!", 1.2)
		event.emit("bribed call", by.team)
		return
	if not dugouts.is_empty() and dugouts[by.team].favour:  # his manager talked him round
		dugouts[by.team].favour = false
		flash("PLAY ON!", 1.2)
		event.emit("favour call", by.team)
		return
	victim.team.gain(Supers.GAIN.fouled)
	detail = {"kind": "foul", "p1": by, "p2": victim}
	event.emit("foul", by.team)
	player_event.emit("foul", by)
	var spot := victim.position.clamp(Vector2.ZERO, Pitch.field_rect().size)
	var a := {"by": by, "victim": victim, "from_behind": from_behind, "spot": spot, "left": ADVANTAGE_TIME}
	if in_penalty_area(victim.position, by.team):
		award_penalty(victim.team)
	elif _advantage_on(by, victim):
		if not _advantage.is_empty():  # the one before it is judged at the stoppage too
			_late_cards.append(_advantage)
		_advantage = a
		flash("ADVANTAGE!", ADVANTAGE_TIME)
		event.emit("advantage", victim.team)
		return
	else:
		_award_restart("free kick", victim.team, spot)
	_punish(a)


## Advantage for a foul by `by` on `victim`: he had the ball, and where it runs on (ADVANTAGE_RUN
## his way) one of his teammates is close and first there. The ball is set running if so.
func _advantage_on(by: Footballer, victim: Footballer) -> bool:
	if ball.holder != victim:
		return false
	var dir: Vector2 = Anims.FACING_VECTORS[victim.facing]
	var to := ball.position + dir * ADVANTAGE_RUN * 0.6
	var first: Footballer = null
	for t in [home, away]:
		for p in t.players:
			if p != by and p != victim and not p.sent_off and p.role != "G" \
					and (first == null or p.time_to(to) < first.time_to(to)):
				first = p
	if first == null or first.team != victim.team or first.position.distance_to(to) > ADVANTAGE_REACH:
		return false
	ball.release()
	ball.kick(dir * ADVANTAGE_RUN, 0.0)
	ball.last_touch = victim
	return true


## Every frame of play while he plays advantage: the offenders win the ball, and he brings it
## back for the free kick; the time is up with the fouled side still on it, and play stands
## (the card waits for the next stoppage); loose and nobody's, he brings it back too. True
## if play stopped.
func _watch_advantage(delta: float) -> bool:
	if _advantage.is_empty():
		return false
	var a := _advantage
	var holder := ball.holder
	var theirs: bool = (holder.team if holder else (ball.last_touch.team if ball.last_touch else null)) == a.victim.team
	if holder != null and not theirs:
		_bring_back("ADVANTAGE LOST\nFREE KICK")
		return true
	a.left -= delta
	if a.left > 0.0:
		return false
	if theirs:
		_advantage = {}
		_late_cards.append(a)
		event.emit("advantage played", a.victim.team)
		return false
	_bring_back("FREE KICK")
	return true


func _bring_back(text: String) -> void:
	var a := _advantage
	_advantage = {}
	event.emit("brought back", a.victim.team)
	_award_restart("free kick", a.victim.team, a.spot)
	flash(text, 1.4)
	_punish(a)


## Chaos, every frame of play: a man fouled behind the referee's back is still down when the
## referee looks his way: a late whistle. True if play stopped.
func _late_whistle(delta: float) -> bool:
	if _unseen.is_empty():
		return false
	_unseen.left -= delta
	if _unseen.left <= 0.0 or _unseen.victim.sent_off or _unseen.by.sent_off:
		_unseen = {}
		return false
	if not referee_sees(_unseen.victim.position):
		return false
	var u := _unseen
	_unseen = {}
	flash("LATE WHISTLE!", 1.2)
	detail = {"kind": "late whistle", "p1": u.by, "p2": u.victim}
	event.emit("late whistle", u.by.team)
	_call_foul(u.by, u.victim, u.from_behind)
	return state != State.PLAY


## The card for a called foul (`a` from _call_foul): denying a man with only the keeper to
## beat is often a straight red; otherwise a straight red is rare (aggression), and a yellow
## comes from the odds in Classic and from the discipline meter in Chaos. Repeat offenders
## are dealt with harder.
func _punish(a: Dictionary) -> void:
	var by: Footballer = a.by
	if cards_on and not by.sent_off:
		var odds: Array = CARD_ODDS["behind" if a.from_behind else "front"]
		var r: float = randf() / by.skill("aggression", 0.7, 1.3) / STRICTNESS[strictness][1]
		if last_man(by, a.victim) and randf() < LAST_MAN_RED["behind" if a.from_behind else "front"]:
			flash("LAST MAN!", 1.2)
			detail = {"kind": "last man", "p1": by, "p2": a.victim}
			event.emit("last man", by.team)
			book(by, true)
		elif r < odds[1]:
			book(by, true)
		elif chaos:  # yellows come from the discipline meter
			offence(by, a.spot, "foul from behind" if a.from_behind else "foul", true)
		elif r < (odds[0] + odds[1]) * repeat_factor(by):
			book(by, false)
	by.fouls += 1


## How much harder the referee is on `p` for the fouls he's already been called for.
func repeat_factor(p: Footballer) -> float:
	return minf(REPEAT_CAP, 1.0 + REPEAT_STEP * p.fouls)


## `victim` was through on goal when `by` fouled him: near `by`'s goal, and no outfield man of
## `by`'s side but `by` himself between him and it.
func last_man(by: Footballer, victim: Footballer) -> bool:
	var goal := by.team.goal_defended()
	if victim.position.distance_to(goal) > LAST_MAN_RANGE:
		return false
	for p in by.team.players:
		if p != by and p.role != "G" and not p.sent_off and absf(p.position.x - goal.x) < absf(victim.position.x - goal.x):
			return false
	return true


## The referee shows `p` a card. A second yellow is a red: off he goes, for the rest of the
## match (parked off the pitch, out of play).
func book(p: Footballer, red: bool) -> void:
	var second := p.yellow and not red
	red = red or p.yellow
	p.yellow = true
	referee.facing = Anims.facing_from(p.position - referee.position)
	referee.show_card(RED_CARD if red else YELLOW_CARD)
	effects.play("red_card_spin" if red else "yellow_card_spin", p.position, Pitch.m(2.6), 1.0, Color.WHITE, 3)
	flash("%s CARD\n%s" % ["RED" if red else "YELLOW", p.display_name], 2.0)
	detail = {"kind": "red card" if red else "yellow card", "p1": p, "second": second}
	event.emit("red card" if red else "yellow card", p.team)
	player_event.emit("red card" if red else "yellow card", p)
	if not red:
		return
	p.sent_off = true
	p.visible = false
	p.controlled = false
	p.position = OFF_PITCH
	p.velocity = Vector2.ZERO
	p.wish = Vector2.ZERO
	p.touch_cooldown = INF
	if p in _wall:  # the others close up
		_wall.erase(p)
		_wall_spots.pop_back()
	if ball.holder == p:
		ball.release()
	for h in humans:
		if h.controlled == p:
			h.controlled = null
			h.switch_lock = 0.0


## Players of `passer`'s team in an offside position as he plays it: in the opponents'
## half, nearer their goal line than the ball and than the second-last defender.
func offside_players(passer: Footballer) -> Array[Footballer]:
	var out: Array[Footballer] = []
	var goal_x := passer.team.goal_attacked().x
	var line := onside_depth(passer.team)
	for p in passer.team.players:
		var d := absf(goal_x - p.position.x)
		if p != passer and not p.sent_off and d < line:
			out.append(p)
	return out


## How close to the goal `attacking` attacks (pitch pixels from its goal line) a player can
## be and still be onside right now: the second-last defender, the ball or halfway, the
## nearest of them to the goal line counts.
func onside_depth(attacking: Team) -> float:
	var goal_x := attacking.goal_attacked().x
	var depths: Array[float] = []  # each defender's distance from his goal line
	for o in opponent(attacking).players:
		if not o.sent_off:
			depths.append(absf(goal_x - o.position.x))
	depths.sort()
	var line: float = depths[1] if depths.size() > 1 else 0.0
	var half_way := absf(goal_x - Pitch.field_rect().get_center().x)
	return minf(line, minf(absf(goal_x - ball.position.x), half_way))


## A kick at goal: a shot, header or volley at it, or a super-shot, from within SHOT_RANGE.
func _note_shot() -> void:
	var p := ball.last_touch
	if p == null or not (ball.kick_kind == "shot" or Supers.LIST.has(ball.kick_kind)):
		return
	var goal := p.team.goal_attacked()
	if p.position.distance_to(goal) < SHOT_RANGE and ball.velocity.dot(goal - p.position) > 0.0:
		event.emit("shot", p.team)


## On every kick in open play: who's offside for it (see _caught_offside).
func _note_offside() -> void:
	_offside.clear()
	if offside_rule() and state == State.PLAY and ball.last_touch:
		_offside = offside_players(ball.last_touch)


## `p` is about to play a ball a teammate last kicked (a pass, a cross, a shot back off the
## woodwork ...) while he was offside: a free kick to the other side where he is.
func _caught_offside(p: Footballer) -> bool:
	var passer := ball.last_touch
	if not p in _offside or ball.kick_kind == "" or passer == null or passer == p or passer.team != p.team:
		return false
	_offside.clear()
	_award_restart("free kick", opponent(p.team), p.position.clamp(Vector2.ZERO, Pitch.field_rect().size))
	flash("OFFSIDE", 1.5)
	detail = {"kind": "offside", "p1": p}
	event.emit("offside", p.team)
	return true


## Keeps 12 m from the ball, on whichever side he's on, inside the lines.
func _referee_follows() -> void:
	if referee.busy():
		return
	var to_ball := ball.position - referee.position
	if to_ball.length() > 1.0:
		var turn := REF_TURN * get_physics_process_delta_time()
		referee_gaze = Vector2.from_angle(rotate_toward(referee_gaze.angle(), to_ball.angle(), turn))
	var away_from := referee.position - ball.position
	var target := ball.position + (away_from.normalized() if away_from.length() > 1.0 else Vector2.UP) * Pitch.m(12.0)
	target = target.clamp(Vector2.ZERO, Pitch.field_rect().size)
	referee.wish = ((target - referee.position) / 40.0).limit_length(1.0)


## Chaos: whether the referee sees what happens at `pos` (in his view cone, or right by
## him). In Classic he sees everything.
func referee_sees(pos: Vector2) -> bool:
	if chaos and dugouts.values().any(func(d): return d.running.has("lights")):  # nobody sees a thing
		return false
	if not chaos or not referee_cone:
		return true
	var to := pos - referee.position
	if to.length() < REF_NEAR:
		return true
	return to.length() < REF_VIEW_RANGE and absf(referee_gaze.angle_to(to)) < REF_VIEW_ANGLE


## Chaos: `p` did something rough (`kind`, see DISCIPLINE) at `pos`. If the referee saw it,
## p's discipline meter fills, faster the angrier he is with p's side, and so does his mood.
## Full, p is booked (a second time: sent off) and it starts again. A human side's foul
## (play has stopped) waits PARRY_WINDOW for "Sorry, ref!" first. Repeat offenders fill it
## faster, a booked man slower; past WARN_AT the first time he's called over. `seen`: he
## already saw it (a foul he played advantage on).
func offence(p: Footballer, pos: Vector2, kind: String, seen := false) -> void:
	if not chaos or p.sent_off or not (seen or referee_sees(pos)) or bribed.has(p.team):
		return
	var added: float = DISCIPLINE[kind] * (1.0 + ref_mood.get(p.team, 0.0) / MOOD_FULL) \
		* repeat_factor(p) * (BOOKED_RATE if p.yellow else 1.0) * STRICTNESS[strictness][1]
	p.discipline += added
	ref_mood[p.team] = minf(MOOD_FULL, ref_mood.get(p.team, 0.0) + added * MOOD_GAIN)
	if not p.warned and p.discipline >= WARN_AT and p.discipline < DISCIPLINE_FULL:
		p.warned = true
		referee.facing = Anims.facing_from(p.position - referee.position)
		flash("REF CALLS %s OVER" % p.display_name, 1.5)
		detail = {"kind": "ref warning", "p1": p}
		event.emit("ref warning", p.team)
	if not state in [State.PLAY, State.FULL_TIME] and not autoplay and human_for(p.team) != null:
		if not _parry.is_empty():  # the one before it is judged now
			_judge(_parry.p)
		_parry = {"p": p, "added": added, "left": PARRY_WINDOW}
		return
	_judge(p)


## Chaos: `t`'s captain, the steadiest head on the pitch (highest composure).
func captain(t: Team) -> Footballer:
	var best: Footballer = null
	for p in t.players:
		if p.role != "G" and not p.sent_off and (best == null or p.stats.get("composure", 67.5) > best.stats.get("composure", 67.5)):
			best = p
	return best


## Chaos: `p` throws himself down next to an opponent. Unseen, nothing comes of it but the
## ball rolling free. Seen, the referee may fall for it, likelier for a cool head and less
## so the angrier he is with p's side: a foul on p by the nearest opponent. Or he sees
## through it: a yellow for diving, more mood, and a free kick to the other side. With fouls
## off he waves play on, whatever he saw.
func dive(p: Footballer) -> void:
	if ball.holder == p:
		ball.release()
	if not referee_sees(p.position):
		flash("NOBODY SAW IT", 1.0)
		return
	if not fouls_on:
		flash("PLAY ON", 1.0)
		return
	var blamed: Footballer = null
	for o in opponent(p.team).players:
		if not o.sent_off and (blamed == null or o.position.distance_to(p.position) < blamed.position.distance_to(p.position)):
			blamed = o
	if randf() < dive_odds(p):
		detail = {"kind": "dive bought", "p1": p, "p2": blamed}
		event.emit("dive bought", p.team)
		_foul(blamed, p, false)
		return
	detail = {"kind": "dive", "p1": p}
	event.emit("dive", p.team)
	ref_mood[p.team] = minf(MOOD_FULL, ref_mood.get(p.team, 0.0) + DISSENT)
	_award_restart("free kick", blamed.team, p.position.clamp(Vector2.ZERO, Pitch.field_rect().size))
	if cards_on:
		book(p, false)
	else:
		flash("DIVE!", 1.2)


## Chance the referee falls for `p`'s dive when he sees it.
func dive_odds(p: Footballer) -> float:
	if bribed.has(p.team):
		return 1.0
	return DIVE_FOOLS * p.skill("composure", 0.6, 1.4) * (1.0 - 0.8 * ref_mood.get(p.team, 0.0) / MOOD_FULL)


## Chaos: `t`'s captain has a word: the referee's mood with `t` drops by CAPTAIN_CALMS.
func calm_referee(t: Team) -> void:
	ref_mood[t] = maxf(0.0, ref_mood.get(t, 0.0) - CAPTAIN_CALMS)
	if _blow_up.get("team") == t:  # just in time
		_blow_up = {}
	flash("THE CAPTAIN CALMS HIM", 1.2)


## Chaos: `t` slips him an envelope. For BRIBE_TIME seconds of play he leans its way: its
## offences go unnoticed, its fouls are play on and he falls for every dive, and he's no
## longer angry with it. But the linesman may have seen it: see _referee_temper.
func bribe(t: Team) -> void:
	bribed[t] = BRIBE_TIME
	ref_mood[t] = 0.0
	if _blow_up.get("team") == t:
		_blow_up = {}
	if randf() < BRIBE_CAUGHT:
		_bribe_flag[t] = BRIBE_FLAG


## Chaos, every frame of play: bribes run out or are flagged by the linesman (a penalty
## against the briber, and the referee furious with it), and a referee furious with a side
## fumes for BLOW_UP_TELL seconds (puffed up, for all to see: get away from him, or send the
## captain), then blows his top: a whistle stun for that side's players near him. True if
## play stopped.
func _referee_temper(delta: float) -> bool:
	if not chaos:
		return false
	for t in bribed.keys():
		bribed[t] -= delta
		if bribed[t] <= 0.0:
			bribed.erase(t)
	for t in _bribe_flag.keys():
		_bribe_flag[t] -= delta
		if _bribe_flag[t] <= 0.0:
			_bribe_flag.erase(t)
			bribed.erase(t)
			ref_mood[t] = MOOD_FULL
			event.emit("bribe caught", t)
			award_penalty(opponent(t))
			flash("LINESMAN SAW THE BRIBE!\nPENALTY!", 2.5)
			return true
	if _blow_up.is_empty():
		for t in [home, away]:
			if ref_mood.get(t, 0.0) >= MOOD_FULL:
				_blow_up = {"team": t, "left": BLOW_UP_TELL}
				flash("THE REF IS FUMING!", BLOW_UP_TELL)
				event.emit("ref fuming", t)
				break
	elif _blow_up.left > delta:
		_blow_up.left -= delta
	else:
		_whistle_stun(_blow_up.team)
		_blow_up = {}
	return false


## The referee blows his top at `t`: its players within WHISTLE_STUN_RANGE of him are
## stunned (a dodge gets out of it), a stunned dribbler drops the ball, and he calms to
## BLOWN_MOOD with `t`.
func _whistle_stun(t: Team) -> void:
	play_sfx("long_whistle")
	flash("WHISTLE STUN!", 1.0)
	effects.play("whistle_ring", referee.position, 0.0, 4.0, Color.WHITE, 2)
	event.emit("whistle stun", t)
	ref_mood[t] = BLOWN_MOOD
	for p in t.players:
		if not p.sent_off and p.position.distance_to(referee.position) <= WHISTLE_STUN_RANGE \
				and chaos_actions.stun(p, WHISTLE_STUN) and ball.holder == p:
			ball.release()


## A full discipline meter: a booking, and it starts again.
func _judge(p: Footballer) -> void:
	if p.discipline >= DISCIPLINE_FULL:
		p.discipline = 0.0
		p.warned = false
		if cards_on:
			book(p, false)


## Chaos, "Sorry, ref!" (special, at a stoppage): just after your side's called foul, he
## takes back half of it, and a booking it earned becomes a warning. Any other time it's
## dissent and he gets angrier with your side. The open window is judged when it ends.
func _sorry_ref(delta: float) -> void:
	if not chaos or autoplay:
		return
	for h in humans:
		if not Input.is_action_just_pressed(h.action("special")):
			continue
		if not _parry.is_empty() and _parry.p.team == h.team:
			var p: Footballer = _parry.p
			p.discipline -= _parry.added / 2.0
			ref_mood[h.team] = maxf(0.0, ref_mood.get(h.team, 0.0) - _parry.added * MOOD_GAIN)
			if p.discipline >= DISCIPLINE_FULL:
				p.discipline = WARNING_AT
				flash("SORRY, REF!\nWARNING: %s" % p.display_name, 1.5)
			else:
				flash("SORRY, REF!", 1.0)
			event.emit("sorry ref", h.team)
			_parry = {}
		elif state in [State.RESTART, State.PENALTY]:
			ref_mood[h.team] = minf(MOOD_FULL, ref_mood.get(h.team, 0.0) + DISSENT)
			flash("DISSENT!", 1.0)
			event.emit("dissent", h.team)
	if not _parry.is_empty():
		_parry.left -= delta
		if _parry.left <= 0.0:
			var p: Footballer = _parry.p
			_parry = {}
			_judge(p)


## Over the referee's head: his mood with each side, a bar in each side's colour (home on
## top), "SORRY?" while a called foul is open to "Sorry, ref!", and a C over each human
## side's captain.
func _draw_mood_meter() -> void:
	if not chaos:
		return
	var at := stadium.to_screen(referee.position, Pitch.m(2.6))
	var w := 48.0
	if not _blow_up.is_empty():  # fuming: a pulsing ring in the side's colour, and !!
		var pulse := 1.0 + 0.25 * sin(_blow_up.left * 30.0)
		var s3 := stadium.to_screen(referee.position, Pitch.m(1.0))
		var ref_at := Vector2(s3.x, s3.y)
		_mood_meter.draw_arc(ref_at, 26.0 * pulse, 0.0, TAU, 32, Color.RED, 3.0)
		_mood_meter.draw_arc(ref_at, 20.0 * pulse, 0.0, TAU, 32, _blow_up.team.colour, 2.0)
		_mood_meter.draw_string(ThemeDB.fallback_font, Vector2(at.x + w / 2.0 + 4.0, at.y - 4.0), "!!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.RED)
	for i in bribed.size():  # a gold coin per side he's been bribed by, ringed in its colour
		var t: Team = bribed.keys()[i]
		var coin := Vector2(at.x - w / 2.0 - 10.0 - i * 16.0, at.y - 9.0)
		_mood_meter.draw_circle(coin, 7.0, t.colour)
		_mood_meter.draw_circle(coin, 5.0, Color(1.0, 0.8, 0.1))
		_mood_meter.draw_string(ThemeDB.fallback_font, coin + Vector2(-3.5, 4.5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.4, 0.25, 0.0))
	if autoplay and dugouts.is_empty():
		return
	for i in 2:
		var t: Team = [home, away][i]
		var bar := Rect2(at.x - w / 2.0, at.y - 16.0 + i * 8.0, w, 6.0)
		_mood_meter.draw_rect(bar, Color(0.15, 0.15, 0.15, 0.7))
		_mood_meter.draw_rect(Rect2(bar.position, Vector2(w * ref_mood.get(t, 0.0) / MOOD_FULL, bar.size.y)), t.colour)
		_mood_meter.draw_rect(bar, Color(1, 1, 1, 0.6), false, 1.0)
	for h in humans:  # a C over each human side's captain
		var cap := captain(h.team)
		if cap:
			var c := stadium.to_screen(cap.position, Pitch.m(2.4))
			_mood_meter.draw_string(ThemeDB.fallback_font, Vector2(c.x - 5.0, c.y), "C", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.2))
	if not _parry.is_empty():
		_mood_meter.draw_string(ThemeDB.fallback_font, Vector2(at.x - w / 2.0, at.y - 22.0), "SORRY?",
			HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(1.0, 0.9, 0.2))


func in_penalty_area(pos: Vector2, defending: Team) -> bool:
	var goal := defending.goal_defended()
	return absf(pos.x - goal.x) < Pitch.box_depth() and absf(pos.y - goal.y) < Pitch.box_half_width()


func award_penalty(attacking: Team, taker: Footballer = null) -> void:
	var defending := opponent(attacking)
	var goal := attacking.goal_attacked()
	var spot := goal - Vector2(attacking.side * Pitch.penalty_spot(), 0)
	state = State.PENALTY
	_state_left = 2.5
	ball.stop_at(spot)
	flash("PENALTY!", 2.0)
	play_sfx("long_whistle")
	event.emit("penalty", attacking)
	_cards_held_over()  # before the taker's picked: it may be his
	_penalty_taker = taker if taker else attacking.taker()
	var box_edge := goal.x - attacking.side * (Pitch.box_depth() + 30.0)
	for t in [home, away]:
		for p in t.players:
			p.wish = Vector2.ZERO
			p.velocity = Vector2.ZERO
			if p.role == "G" and t == defending:
				_on_goal_line(p)
			elif p == _penalty_taker:
				p.position = spot - Vector2(attacking.side * 45.0, 10.0)
				p.facing = Anims.facing_from(spot - p.position)
			elif in_penalty_area(p.position, defending) or absf(p.position.x - goal.x) < Pitch.box_depth() + 30.0:
				p.position.x = box_edge - attacking.side * randf_range(0.0, 60.0)


func _on_goal_line(keeper: Footballer) -> void:
	keeper.position = keeper.team.goal_defended() + Vector2(keeper.team.side * 6.0, 0)
	keeper.facing = 2 if keeper.team.side > 0 else 6


## `t`'s keeper is off (for the foul that gave this penalty away, or before the shoot-out): the man
## who takes over (_cover_goal) is on the line before the kick. Only his substitution is made now;
## the others wait for the next stoppage.
func _cover_penalty(t: Team) -> void:
	if not t.keeper().sent_off:
		return
	var text := _cover_goal(t)
	for s in t.pending.filter(func(s): return s[0] == 0):
		t.pending.erase(s)
		text = "SUBSTITUTION\n" + _make_sub(t, s[0], s[1])
	if t.keeper().sent_off:
		return
	_on_goal_line(t.keeper())
	flash(text, SUB_BANNER)


func _penalty(delta: float) -> void:
	_cover_penalty(opponent(_penalty_taker.team))
	_state_left -= delta
	if _state_left > 0.0:
		return
	var taker := _penalty_taker
	var spot := ball.position
	if taker.position.distance_to(spot) > Footballer.REACH:
		taker.wish = (spot - taker.position).normalized() * 0.6
		return
	taker.wish = Vector2.ZERO
	var goal := taker.team.goal_attacked()
	var corner := -1.0 if randf() < 0.5 else 1.0
	var h := human_for(taker.team)
	if h and not autoplay:
		var lean := Input.get_axis(h.action("move_up"), h.action("move_down"))
		if lean != 0.0:
			corner = signf(lean)
	taker.shoot(goal + Vector2(0, corner * GOAL_HALF_WIDTH * 0.75), 0.5, "penalties")
	var keeper := opponent(taker.team).keeper()
	var guess := corner if randf() < 0.45 else -corner
	get_tree().create_timer(Footballer.KICK_CONTACT, false, true).timeout.connect(  # in physics steps, as the kick
		func(): keeper.dive(Vector2(0, guess), randf() < 0.5))
	if shootout.is_empty():
		state = State.PLAY
	else:
		state = State.SHOOTOUT
		_shootout_live = true
		_state_left = 3.0  # the longest a kick can take to be decided


## Clock time the current half ends: 45 match minutes a half, 15 in extra time.
func half_end() -> float:
	return half_seconds * half if half <= 2 else half_seconds * 2.0 + half_seconds / 3.0 * (half - 2)


func _end_half() -> void:
	play_sfx("long_whistle")
	ball.stop_at(ball.position)
	for t in [home, away]:
		for p in t.players:
			p.wish = Vector2.ZERO
	var level := home.score == away.score
	if half == 1 or (half == 2 and knockout and level) or half == 3:
		if half == 1:
			for t in dugouts:
				dugouts[t].half_time()
			for t in [home, away]:
				for p in t.players:
					p.fatigue *= 0.5  # the break
					p.condition = minf(1.0, p.condition + Footballer.HALF_TIME_REST)
		state = State.HALF_TIME
		_state_left = 4.0
		flash("HALF TIME" if half == 1 else "EXTRA TIME\nGOLDEN GOAL WINS" if half == 2 else "EXTRA TIME\nSECOND HALF", 4.0)
		event.emit("half time" if half == 1 else "extra time", home)
	elif half == 4:  # still level after extra time
		_start_shootout()
	else:
		_full_time("FULL TIME")


## The match is over: `heading` over the score, the winners celebrate.
func _full_time(heading: String) -> void:
	state = State.FULL_TIME
	if speed != 1:
		set_speed(1)
	stadium.visible = true
	_cards_held_over()
	var winner := match_winner()
	var line := "%s %d - %d %s" % [home.short, home.score, away.score, away.short]
	if not shootout.is_empty():
		line += "\n%s WIN %d - %d ON PENALTIES" % [winner.short, shootout[winner].count(true), shootout[opponent(winner)].count(true)]
	event.emit("full time", home)
	_show_full_time(heading, line)
	if winner:
		for p in winner.players:
			if not p.sent_off:
				p.perform(CELEBRATIONS[randi() % CELEBRATIONS.size()])


## Who won: more goals, else the shoot-out; null for a draw.
func match_winner() -> Team:
	if home.score != away.score:
		return home if home.score > away.score else away
	if shootout.is_empty():
		return null
	var h: int = shootout[home].count(true)
	var a: int = shootout[away].count(true)
	return null if h == a else home if h > a else away


func _start_shootout() -> void:
	_cards_held_over()
	shootout = {home: [], away: []}
	_shootout_team = away  # the away side kicked off the match: home shoots first
	state = State.SHOOTOUT
	_shootout_live = false
	_state_left = 3.0
	flash("PENALTIES", 3.0)
	event.emit("shoot-out", home)


## Shoot-out: between kicks, wait and set up the next; while one is live, only the keeper
## may touch it, and it's decided by the goal line, the keeper holding it, going out, or
## stopping.
func _shootout(delta: float) -> void:
	_state_left -= delta
	for t in [home, away]:
		for p in t.players:
			if not p.busy():
				p.wish = Vector2.ZERO
	if not _shootout_live:
		if _state_left <= 0.0:
			_shootout_team = opponent(_shootout_team)
			award_penalty(_shootout_team, _shootout_taker(_shootout_team))
		return
	var keeper := opponent(_shootout_team).keeper()
	for t in [home, away]:
		for p in t.players:
			if p != keeper:
				p.touch_cooldown = maxf(p.touch_cooldown, 0.5)
	_resolve_possession(delta)
	_check_frame()
	var scored := goal_crossed() == _shootout_team
	var out := not Pitch.field_rect().has_point(ball.position)
	var dead := ball.holder != null or out or _state_left <= 0.0 \
		or (ball.velocity.length() < 20.0 and ball.z <= 0.0 and _state_left < 2.5)
	if not scored and not dead:
		return
	_shootout_live = false
	shootout[_shootout_team].append(scored)
	if scored:
		play_sfx("roar")
		_net_and_cheer(_shootout_team)
	_state_left = 2.0
	var h: Array = shootout[home]
	var a: Array = shootout[away]
	flash("%s\n%s %d - %d %s" % ["SCORED!" if scored else "SAVED!" if ball.holder == keeper else "MISSED!",
		home.short, h.count(true), a.count(true), away.short], 2.0)
	event.emit("shoot-out goal" if scored else "shoot-out miss", _shootout_team)
	if _shootout_decided():
		_full_time("FULL TIME")


func _shootout_decided() -> bool:
	var h: Array = shootout[home]
	var a: Array = shootout[away]
	var hg := h.count(true)
	var ag := a.count(true)
	if h.size() <= SHOOTOUT_KICKS and a.size() <= SHOOTOUT_KICKS:  # out of reach with the kicks left?
		return hg + SHOOTOUT_KICKS - h.size() < ag or ag + SHOOTOUT_KICKS - a.size() < hg
	return h.size() == a.size() and hg != ag  # sudden death


## The next of `t`'s players in SHOOTOUT_ORDER who's still on, round again after all.
func _shootout_taker(t: Team) -> Footballer:
	var on := SHOOTOUT_ORDER.filter(func(i): return i < t.players.size() and not t.players[i].sent_off)
	return t.players[on[shootout[t].size() % on.size()]]


## The full-time screen: result, the stats side by side, Man of the Match.
func _show_full_time(heading: String, result: String) -> void:
	_banner.text = ""
	for c in _full_time_panel.get_children():
		c.queue_free()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_full_time_panel.add_child(column)
	column.add_child(_screen_label(heading, 44, Color(1, 0.85, 0.2)))
	column.add_child(_screen_label(result, 30, Color.WHITE))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	column.add_child(grid)
	var rows := [["POSSESSION", "%d%%" % stats.possession_percent(home), "%d%%" % stats.possession_percent(away)]]
	for stat in MatchStats.ROWS:
		rows.append([stat.to_upper(), str(stats.counts[home][stat]), str(stats.counts[away][stat])])
	for r in rows:
		grid.add_child(_screen_label(r[1], 22, home.colour.lightened(0.4)))
		grid.add_child(_screen_label(r[0], 20, Color(0.85, 0.85, 0.85)))
		grid.add_child(_screen_label(r[2], 22, away.colour.lightened(0.4)))
	var motm := stats.man_of_the_match()
	if motm:
		column.add_child(_screen_label("MAN OF THE MATCH: %s (%s)  %.1f" % [motm.display_name, motm.team.short, stats.rating(motm)],
			24, Color(1, 0.85, 0.2)))
	for entry in commentary.report.slice(0, 8):  # the goals and red cards, in order
		column.add_child(_screen_label(entry, 16, Color(0.9, 0.9, 0.9)))
	var keys := [["SPACE / B", "back to the " + ("title" if competition == null else "table" if competition is Season else "cup")]]
	if not replay.highlights.is_empty():
		keys.append(["H / Y", "highlights"])
	column.add_child(_screen_label(UiText.hint(keys), 16, Color(0.8, 0.8, 0.8)))
	_full_time_panel.visible = true


func _screen_label(text: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func flash(text: String, seconds: float) -> void:
	_banner.text = text
	_banner_left = seconds


## Whether offside is called: the option, and never indoors.
static func offside_rule() -> bool:
	return offside_on and not Pitch.indoor


## Indoors the boards are on the lines: nobody gets past them.
func _keep_inside() -> void:
	var f := Pitch.field_rect()
	for t in [home, away]:
		for p in t.players:
			if not p.sent_off:
				p.position = p.position.clamp(f.position, f.end)


## Ball over the touchline: throw-in. Over the goal line: corner or goal kick. Indoors
## neither: it plays off the boards.
func _check_out() -> void:
	var f := Pitch.field_rect()
	if Pitch.indoor:  # it comes back off the boards
		return
	if state != State.PLAY or f.has_point(ball.position) or ball.last_touch == null:
		return
	var b := ball.position
	var last := ball.last_touch.team
	if b.y < 0.0 or b.y > f.size.y:
		_award_restart("throw-in", opponent(last), Vector2(clampf(b.x, 0.0, f.size.x), clampf(b.y, 0.0, f.size.y)))
		return
	var defending := home if (b.x < 0.0) == (home.side > 0) else away  # whose goal line it is
	if last == defending:
		_award_restart("corner", opponent(defending), Vector2(clampf(b.x, 0.0, f.size.x), 0.0 if b.y < f.size.y / 2.0 else f.size.y))
	else:
		_award_restart("goal kick", defending, defending.goal_defended() + Vector2(defending.side * Pitch.m(5.5), 0.0))


func _award_restart(kind: String, team: Team, spot: Vector2) -> void:
	state = State.RESTART
	_state_left = 1.2
	_restart_kind = kind
	play_sfx("whistle")
	flash(kind.to_upper(), 1.2)
	var news := _stoppage_news()
	if news != "":
		flash(news, SUB_BANNER)
	event.emit(kind, team)
	var taker := team.keeper()
	if kind != "goal kick":
		var best_d := INF
		for p in team.players:
			if p.role != "G" and not p.sent_off and not p.busy() and p.position.distance_to(spot) < best_d:
				best_d = p.position.distance_to(spot)
				taker = p
	_restart_taker = taker
	_restart_taken = false
	taker.ai_state = "take " + kind
	# square to the line (diagonal at a corner), with the ball just inside the pitch
	var to_centre := Pitch.field_rect().get_center() - spot
	var into_pitch := Vector2(0.0, signf(to_centre.y))
	if kind in ["goal kick", "free kick"]:
		into_pitch = Vector2(team.side, 0.0)
	elif kind == "corner":
		into_pitch = Vector2(signf(to_centre.x), signf(to_centre.y)).normalized()
	spot += into_pitch * 4.0
	taker.position = spot - into_pitch * 10.0
	taker.velocity = Vector2.ZERO
	taker.wish = Vector2.ZERO
	taker.facing = Anims.facing_from(into_pitch)
	ball.stop_at(spot)
	ball.take(taker)
	ball.in_hands = kind == "throw-in"  # the throw-in animation has it in the hands
	_keep_opponents_back()
	_line_up_wall(kind, team, spot)
	if kind == "free kick":
		referee.facing = Anims.facing_from(Vector2(team.side, 0.0))
		referee.perform("rpoint")


## A free kick to `team` within FREE_KICK_RANGE of the goal: the defenders nearest the ball
## (WALL_MEN of them, more the closer it is) line up 9.15 m from it, across the line to the
## goal and shifted to cover the near post. Any other restart: no wall.
func _line_up_wall(kind: String, team: Team, spot: Vector2) -> void:
	_wall.clear()
	_wall_spots.clear()
	var goal := team.goal_attacked()
	if kind != "free kick" or spot.distance_to(goal) >= FREE_KICK_RANGE:
		return
	var metres := spot.distance_to(goal) / Pitch.PX_PER_M
	var men: int = WALL_MEN.filter(func(w): return metres < w[0])[0][1]
	var defenders := opponent(team).players.filter(func(p): return p.role != "G" and not p.sent_off)
	defenders.sort_custom(func(a, b): return a.position.distance_to(spot) < b.position.distance_to(spot))
	var to_goal := (goal - spot).normalized()
	var across := to_goal.orthogonal()
	var near_post := signf(spot.y - goal.y) if absf(spot.y - goal.y) > 1.0 else 0.0
	var centre := spot + to_goal * Pitch.m(9.15) + across * across.dot(Vector2(0.0, near_post)) * WALL_GAP * 0.5 * (men - 1)
	for i in mini(men, defenders.size()):
		_wall.append(defenders[i])
		_wall_spots.append(centre + across * WALL_GAP * (i - (men - 1) / 2.0))
	_hold_wall()


## The wall stands still on its spots, facing the ball, until the kick.
func _hold_wall() -> void:
	for i in _wall.size():
		var p := _wall[i]
		p.position = _wall_spots[i]
		p.velocity = Vector2.ZERO
		p.wish = Vector2.ZERO
		p.ai_state = "wall"
		p.facing = Anims.facing_from(ball.position - p.position)


## Opponents stay 9.15 m from the ball until it's taken, and out of the penalty area
## at a goal kick. Called every frame of the restart, or the AI walks them back in.
func _keep_opponents_back() -> void:
	var team := _restart_taker.team
	var spot := ball.position
	for p in opponent(team).players:
		var away_from := p.position - spot
		if away_from.length() < Pitch.m(9.15):
			var dir := away_from.normalized() if away_from.length() > 1.0 else Vector2(team.side, 0.0)
			p.position = spot + dir * Pitch.m(9.15)
		if _restart_kind == "goal kick" and in_penalty_area(p.position, team):
			p.position.x = team.goal_defended().x + team.side * (Pitch.box_depth() + 1.0)


## Everyone repositions; the taker waits for the pause (and for the human's pass or
## shoot press when it's their throw), then plays the ball back in.
func _restart(delta: float) -> void:
	_state_left -= delta
	var taker := _restart_taker
	if not autoplay:
		_switch_control()
	for t in [home, away]:
		for p in t.players:
			if p != taker and not p in _wall:
				AI.think(p, self, delta)
	_keep_opponents_back()
	_hold_wall()
	taker.wish = Vector2.ZERO
	if _restart_taken:
		if ball.holder != taker:  # it's left the taker: play on, from inside the lines
			_restart_taken = false
			_wall.clear()
			var f := Pitch.field_rect().grow(-2.0)
			ball.position = ball.position.clamp(f.position, f.end)
			state = State.PLAY
		elif not taker.busy():  # the throw / kick didn't happen: take it again
			_restart_taken = false
		return
	if _state_left > 0.0:
		return
	var h := human_for(taker.team)
	var aim := Vector2.ZERO
	var goal := taker.team.goal_attacked()
	var shoot := taker.position.distance_to(goal) < FREE_KICK_RANGE  # the AI's call at a free kick
	if h and not autoplay:
		aim = h.stick()
		if aim != Vector2.ZERO:
			taker.facing = Anims.facing_from(aim)
		var go := Input.is_action_just_pressed(h.action("pass")) or Input.is_action_just_pressed(h.action("shoot"))
		if go:
			shoot = Input.is_action_just_pressed(h.action("shoot"))
		elif _state_left > -6.0:
			return
	if _restart_kind == "throw-in" and aim != Vector2.ZERO:
		var into := Vector2(0.0, signf(Pitch.field_rect().get_center().y - taker.position.y))
		if aim.normalized().dot(into) < 0.3:  # a stick pointing out of play: fold it back in
			aim = (Vector2(aim.x, 0.0).normalized() + into).normalized()
	var mate := AI.best_pass(taker, self, aim.normalized())
	match _restart_kind:
		"throw-in":
			var target := mate.position + mate.velocity * 0.3 if mate else taker.position + (aim if aim != Vector2.ZERO else (goal - taker.position).normalized()) * 200.0
			taker.throw_in(target, clampf(taker.position.distance_to(target) * 1.2, 180.0, 340.0))
		"corner":  # cross into the box
			var target := goal - Vector2(taker.team.side * Pitch.m(randf_range(6.0, 12.0)), Pitch.m(randf_range(-8.0, 8.0)))
			taker.kick_to(target, taker.position.distance_to(target) * 1.3, 230.0, "kick", "pass", taker.curl_bend())
		"goal kick":
			var target := mate.position if mate else taker.position + Vector2(taker.team.side * 500.0, 0.0)
			target = target if mate and mate.position.distance_to(taker.position) > 250.0 \
				else taker.position + Vector2(taker.team.side * 520.0, randf_range(-150.0, 150.0))
			if aim == Vector2.ZERO:  # with the stick, it goes where it's aimed
				target = _past_the_nearest(taker, target)
			taker.kick_to(target, 560.0, 230.0, "gdkick", "pass")
		"free kick":  # a shot (freeKickAccuracy) from close enough, else played on
			if shoot:
				var at := _aim_shot(taker, aim.normalized()) if aim != Vector2.ZERO else goal + Vector2(0.0, randf_range(-0.7, 0.7) * GOAL_HALF_WIDTH)
				if _wall.is_empty():
					taker.shoot(at, 0.8, "freeKickAccuracy")
				else:  # up over the wall and down under the bar
					var top := 0.0
					for p in _wall:
						top = maxf(top, p.head_reach())
					var reach := Footballer.REACH + 10.0 + 12.0  # their reach, the feet in front, a frame of the ball
					taker.free_kick(at, ball.position.distance_to(_wall_spots[0]) - reach, top)
			elif mate:
				taker.pass_to(mate)
			else:
				taker.kick_to(taker.position + (goal - taker.position).normalized() * 450.0, 480.0, 200.0, "kick", "pass")
	_restart_taken = true  # play on once the ball has left the taker (see above)


## Where a goal kick at `target` goes when an opponent just outside the box stands in its way (it
## leaves low, he'd have it back at goal): as little to the side as gets it past him, or the
## widest gap when they're everywhere.
func _past_the_nearest(taker: Footballer, target: Vector2) -> Vector2:
	var line := target - ball.position
	var best := line
	var best_gap := -1.0
	for degrees in GOAL_KICK_TURNS:
		var turned := line.rotated(deg_to_rad(degrees))
		if turned.x * taker.team.side < absf(turned.y):  # upfield, never across his own box
			continue
		var gap := INF
		for o in opponent(taker.team).players:
			if not o.sent_off and o.position.distance_to(ball.position) < GOAL_KICK_LOW:
				gap = minf(gap, o.position.distance_to(Geometry2D.get_closest_point_to_segment(o.position,
					ball.position, ball.position + turned)))
		if gap >= GOAL_KICK_GAP:
			return ball.position + turned
		if gap > best_gap:
			best = turned
			best_gap = gap
	return ball.position + best


## Posts and crossbar: a ball that crossed a goal line this frame (between where it was and
## where it is) close to the frame hits it. Off the outside of a post or the front of the bar
## it comes back out; off the inside of a post it goes in, off the underside of the bar
## down and in half the time; off the top of the bar it loops over.
func _check_frame() -> void:
	var f := Pitch.field_rect()
	var a := ball.prev_position
	var b := ball.position
	if a.x < 0.0 or a.x > f.size.x:
		return  # already beyond the line
	for line: float in [0.0, f.size.x]:
		if (a.x - line) * (b.x - line) > 0.0 or a.x == line:
			continue  # didn't reach this line this frame
		var t: float = (line - a.x) / (b.x - a.x)
		var y := lerpf(a.y, b.y, t)
		var z := lerpf(ball.prev_z, ball.z, t)
		var off := absf(y - f.size.y / 2.0) - GOAL_HALF_WIDTH  # < 0: between the posts
		var out := -signf(b.x - a.x)  # x direction back into the field
		var hit := ""
		if absf(off) < POST_HIT and z < CROSSBAR + POST_HIT:
			hit = "POST!"
			if off >= 0.0:  # outside half: back out, pushed away from the goal
				ball.position = Vector2(line + out * POST_HIT, y)
				ball.velocity = Vector2(-ball.velocity.x * 0.6, ball.velocity.y + signf(y - f.size.y / 2.0) * absf(ball.velocity.x) * 0.3)
			else:  # inside half: in off the post
				ball.velocity.y = -signf(y - f.size.y / 2.0) * maxf(absf(ball.velocity.y), absf(ball.velocity.x) * 0.3)
		elif off < 0.0 and absf(z - CROSSBAR) < POST_HIT:
			hit = "CROSSBAR!"
			if z >= CROSSBAR:  # over the top
				ball.vz = absf(ball.vz) * 0.5 + 150.0
			elif randf() < 0.5:  # down and in
				ball.z = CROSSBAR - POST_HIT
				ball.vz = -absf(ball.vz) - 200.0
			else:  # down and back out
				ball.position = Vector2(line + out * POST_HIT, y)
				ball.z = CROSSBAR - POST_HIT
				ball.velocity.x = -ball.velocity.x * 0.5
				ball.vz = -absf(ball.vz) * 0.5 - 100.0
		if hit != "":
			ball.end_power()
			flash(hit, 1.0)
			play_sfx("bounce")
			play_sfx("ooh", -4.0)
			event.emit("woodwork", ball.last_touch.team if ball.last_touch else home)
		return


## The team the ball has just gone in for (over a goal line, between the posts, under the
## bar), or null.
func goal_crossed() -> Team:
	var field := Pitch.field_rect()
	var x := ball.position.x
	if x > 0.0 and x < field.size.x:
		return null
	if absf(ball.position.y - field.size.y / 2.0) >= GOAL_HALF_WIDTH or ball.z >= CROSSBAR:
		return null
	return home if (x >= field.size.x) == (home.side > 0) else away


func _check_goal() -> void:
	var scorers := goal_crossed()
	if scorers == null:
		return
	var field := Pitch.field_rect()
	var x := ball.position.x
	scorers.score += 1
	_conceded = opponent(scorers)
	_net_and_cheer(scorers)
	ball.stop_at(Vector2(clampf(x, -14.0, field.size.x + 14.0), ball.position.y))
	state = State.GOAL
	_state_left = 3.5
	_replayed = false
	flash("%s\n%s" % ["GOLDEN GOAL!" if half > 2 else "GOAL!", scorers.name], 3.5)
	opponent(scorers).gain(Supers.GAIN.conceded)
	play_sfx("roar")
	stadium.shake = 0.4
	event.emit("goal", scorers)
	var scorer := ball.last_touch
	if scorer and scorer.team == scorers:
		var options := CELEBRATIONS.filter(func(a): return Anims.has(a))
		scorer.perform(options[randi() % options.size()])
	var tween := create_tween()
	tween.tween_property(_crowd, "volume_db", 2.0, 0.3)
	tween.tween_interval(2.5)
	tween.tween_property(_crowd, "volume_db", -8.0, 1.0)


## The ball in the net, and `scorers`' supporters: now, and again when it's replayed.
func _net_and_cheer(scorers: Team) -> void:
	for f in [stadium.hit_net.bind(ball.position, ball.z, ball.velocity), stadium.cheer.bind(0 if scorers == home else 1)]:
		f.call()
		replay.note(f)


func _portrait(entry: Dictionary) -> Texture2D:
	var path := PORTRAITS + ("%d.png" % entry.id if entry.get("portrait", false) else "unknown.png")
	return load(path) if ResourceLoader.exists(path) else null


func play_sfx(key: String, volume_db := 0.0) -> void:
	if replay:
		replay.note(_sound_out.bind(key, volume_db))
	if not skimming():
		_sound_out(key, volume_db)
	if key.ends_with("whistle") and referee and not referee.busy():  # he's the one blowing it
		referee.perform("ref_whistle")
		if effects:
			effects.play("whistle_ring", referee.position, Pitch.m(1.7), 0.6)


func _sound_out(key: String, volume_db: float) -> void:
	var p := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	p.stream = _sound("res://assets/audio/sfx/%s.wav" % SFX[key], key)
	p.volume_db = volume_db
	p.bus = GameSettings.bus("Crowd" if key in CROWD_VOICES else "Effects")
	p.play()


## FIFA 96's sound at `original` when it's there, else our own `key`.
static func _sound(original: String, key: String) -> AudioStreamWAV:
	return load(original if ResourceLoader.exists(original) else OWN_SOUNDS + key + ".wav")


func _start_crowd() -> void:
	add_child(_crowd)
	var stream := _sound(CROWD_SOUND, "crowd")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_crowd.stream = stream
	_crowd.volume_db = -8.0
	_crowd.bus = GameSettings.bus("Crowd")
	_crowd.play()


func _add_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_dark.color = Color(0.0, 0.0, 0.03, 0.72)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	layer.add_child(_dark)
	if not dugouts.is_empty():
		_match_text = MatchText.new(self)
		layer.add_child(_match_text)
	_ticker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ticker.offset_left = -300.0  # clear of the score on the left: a long line wraps
	_ticker.offset_right = 300.0
	_ticker.offset_top = 12.0
	_ticker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ticker.add_theme_font_size_override("font_size", 18)
	_ticker.add_theme_color_override("font_outline_color", Color.BLACK)
	_ticker.add_theme_constant_override("outline_size", 5)
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0, 0, 0, 0.55)
	strip.set_content_margin_all(6)
	strip.content_margin_left = 14
	strip.content_margin_right = 14
	_ticker.add_theme_stylebox_override("normal", strip)
	_ticker.visible = false
	layer.add_child(_ticker)
	_scoreboard = Scoreboard.new(self)
	layer.add_child(_scoreboard)
	var ground := TextureRect.new()  # dark toward the bottom edge: the prompts are read over grass, boards and players
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.7)])
	shade.fill_to = Vector2(0, 1)
	ground.texture = shade
	ground.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	ground.offset_top = -96.0
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ground)
	var name_up := (114.0 if humans.size() == 2 else 80.0) if chaos else 40.0
	for h in humans:  # alone: centred; two players: player 1 left, player 2 right
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 22)
		label.add_theme_color_override("font_color", h.marker())
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 6)
		label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		label.position.y -= name_up  # over the specials and the prompts
		if humans.size() == 2:
			label.position.x += -300.0 if h.index == 0 else 300.0
		layer.add_child(label)
		_player_labels.append(label)
		var face := TextureRect.new()
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.size = Vector2(80, 80)
		face.position = Vector2(640.0 - 40.0 + (0.0 if humans.size() == 1 else (-300.0 if h.index == 0 else 300.0)), 720.0 - 120.0 - name_up)
		layer.add_child(face)
		_player_portraits.append(face)
		if chaos:
			var back := ColorRect.new()
			back.color = Color(0, 0, 0, 0.6)
			back.position = face.position + Vector2(0, 84)
			back.size = Vector2(80, 6)
			layer.add_child(back)
			var fill := ColorRect.new()  # in the back: shown and hidden with it
			fill.position = Vector2(1, 1)
			fill.size = Vector2(0, 4)
			back.add_child(fill)
			_discipline_bars.append(fill)
	control_hints = ControlHints.new(self)
	add_child(control_hints)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.add_theme_font_size_override("font_size", 64)
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 12)
	layer.add_child(_banner)
	_full_time_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_full_time_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_full_time_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.03, 0.06, 0.88)
	box.set_content_margin_all(24.0)
	_full_time_panel.add_theme_stylebox_override("panel", box)
	_full_time_panel.visible = false
	layer.add_child(_full_time_panel)
	if not dugouts.is_empty():
		manager_bar = ManagerBar.new(self)
		layer.add_child(manager_bar)
		layer.move_child(manager_bar, _banner.get_index())  # under the banner and the full-time screen


func _update_hud() -> void:
	var tactics := []
	for h in humans:
		tactics.append(("%s " % h.team.short if humans.size() > 1 else "") + Team.TACTICS[h.team.tactic])
	_scoreboard.tactics.text = "" if autoplay and dugouts.is_empty() else "     ".join(tactics)
	_dark.visible = dugouts.values().any(func(d): return d.running.has("lights"))
	_banner.visible = not in_text()
	for i in humans.size():
		var p := humans[i].controlled if state != State.FULL_TIME else null  # the full-time panel is over him
		_player_labels[i].text = p.display_name if p and not autoplay else ""
		_player_portraits[i].texture = p.portrait if p and not autoplay else null
		if i < _discipline_bars.size():
			_discipline_bars[i].get_parent().visible = p != null and not autoplay
			var d := p.discipline / DISCIPLINE_FULL if p and not autoplay else 0.0
			_discipline_bars[i].size.x = 78.0 * d
			_discipline_bars[i].color = Color(1.0, 0.85, 0.2).lerp(Color(1.0, 0.15, 0.1), d)



func _unhandled_input(event: InputEvent) -> void:
	if state == State.FULL_TIME and (event.is_action_pressed("shoot") or event.is_action_pressed("p2_shoot")):
		_leave_full_time()
	elif state == State.FULL_TIME and event.is_pressed() and (event is InputEventKey and event.physical_keycode == KEY_H
			or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y):
		var all := []
		for h in replay.highlights:
			all.append_array(h)
		_full_time_panel.visible = false  # the pitch, under it, is where they play
		replay.play_clip(all, 1.0, true, func(): _full_time_panel.visible = true, true)
	if event.is_action_pressed("anim_viewer") and competition == null:  # its way back is a new match: no second try
		get_tree().change_scene_to_file("res://scenes/anim_viewer.tscn")


## Shoot on the full-time screen: back to the title, or in a cup, the result goes back to it and
## the bracket shows.
func _leave_full_time() -> void:
	if competition:
		competition.finish(competition_fixture, competition_result(competition_fixture))
		get_tree().change_scene_to_file(competition_screen())
		return
	get_tree().change_scene_to_file("res://scenes/title.tscn")


## Out of the match before the bracket or table shows (the pause menu, the window closed): one not
## played to its end is lost 0-3, and saved. Its goals and ratings don't count; its cards and
## injuries do.
func leave() -> void:
	if competition == null or not competition_fixture.result.is_empty():
		return
	var r := competition_result(competition_fixture)
	if state != State.FULL_TIME:
		var mine := "away" if human_away else "home"
		var theirs := "home" if human_away else "away"
		r.merge({mine + "_goals": 0, theirs + "_goals": 3, "winner": r[theirs], "scorers": [], "pens": [], "ratings": []}, true)
	competition.finish(competition_fixture, r)
	SaveGame.save(SeasonScreen.slot if competition is Season else CupScreen.slot, competition)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave()


## The match options that are rules of play (not the player art or the replays), as they stand.
static func rules() -> Dictionary:
	return {"indoor": Pitch.indoor, "half_minutes": half_minutes, "offside": offside_on, "fouls": fouls_on,
		"cards": cards_on, "injuries": injuries_on, "knockout": knockout, "strictness": strictness,
		"modifiers": modifiers.duplicate()}


static func set_rules(r: Dictionary) -> void:
	Pitch.indoor = r.indoor
	half_minutes = r.half_minutes
	offside_on = r.offside
	fouls_on = r.fouls
	cards_on = r.cards
	injuries_on = r.injuries
	knockout = r.knockout
	strictness = r.strictness
	modifiers.assign(r.modifiers)


## The friendly's rules(): in a competition, the ones to put back after it.
static func friendly_rules() -> Dictionary:
	return rules() if competition == null else _rules_before


## The half length `step` places on from `minutes` in HALF_LENGTHS, round and round.
static func next_half_length(minutes: int, step: int) -> int:
	return HALF_LENGTHS[posmod(maxi(0, HALF_LENGTHS.find(minutes)) + step, HALF_LENGTHS.size())]


## `c` becomes the competition being played; the friendly's rules are kept to put back.
static func enter_competition(c: Competition) -> void:
	if competition == null:
		_rules_before = rules()
	competition = c


## The next match's screen, a competition's own: where its match and its line-up come back to.
static func competition_screen() -> String:
	return SeasonScreen.SCENE if competition is Season else CupScreen.SCENE


## Sets up fixture `f` of `c` for the human: at home or away as in the fixture, his club with its
## saved team sheet and formation, the CPU's with the default ones; NORMAL_RULES; `ko`: a knockout
## match (a cup tie).
static func play_fixture(c: Competition, f: Dictionary, ko: bool) -> void:
	var mine: String = f.home if f.home in c.humans else f.away
	enter_competition(c)
	competition_fixture = f
	players = 1
	human_away = mine == f.away
	home_club = f.home
	away_club = f.away
	home_formation = Team.DEFAULT_FORMATION
	away_formation = Team.DEFAULT_FORMATION
	home_sheet = {}
	away_sheet = {}
	var sheet := Lineup.load_saved(mine)
	var formation := Lineup.formation_of(sheet)
	if human_away:
		away_sheet = sheet
		away_formation = formation
	else:
		home_sheet = sheet
		home_formation = formation
	set_rules(NORMAL_RULES.merged({"half_minutes": c.half_minutes, "knockout": ko}))


## Out of the competition (to the title): the friendly's rules as they were, and player 1's club the
## home one again, as the menus have it.
static func leave_competition() -> void:
	if competition == null:
		return
	competition = null
	competition_fixture = {}
	set_rules(_rules_before)
	if human_away:
		human_away = false
		var mine := [away_club, away_formation, away_sheet]
		away_club = home_club
		away_formation = home_formation
		away_sheet = home_sheet
		home_club = mine[0]
		home_formation = mine[1]
		home_sheet = mine[2]


## This match as the Result of fixture `f` (ResultSim's shape), its home and away as in the fixture,
## whichever way round the clubs are on the pitch.
func competition_result(f: Dictionary) -> Dictionary:
	var side_of := func(t: Team) -> String: return "home" if t.name == f.home else "away"
	var r := {"home": f.home, "away": f.away, "home_goals": 0, "away_goals": 0, "scorers": [], "cards": [],
		"extra_time": half > 2, "pens": [], "winner": ""}
	for t in [home, away]:
		r[side_of.call(t) + "_goals"] = t.score
	for s in stats.scorers:
		var p: Footballer = s[0]
		var credited: Team = opponent(p.team) if s[2] else p.team
		r.scorers.append({"side": side_of.call(credited), "name": p.display_name, "minute": int(s[1]) + 1, "own_goal": s[2]})
	for c in stats.cards:
		r.cards.append({"side": side_of.call(c[0].team), "name": c[0].display_name, "colour": c[1], "minute": int(c[2]) + 1})
	if not shootout.is_empty():
		var by := {}
		for t in [home, away]:
			by[side_of.call(t)] = shootout.get(t, []).count(true)
		r.pens = [by.home, by.away]
	var w := match_winner()
	r.winner = w.name if w else ""
	r.injuries = []  # a knock is over by the next fixture; a bad one keeps him out 1-3
	for t in [home, away]:
		for p in t.players + t.subbed_off:
			if p.injury == 2:
				r.injuries.append({"side": side_of.call(t), "name": p.display_name, "fixtures": randi_range(1, 3)})
	r.ratings = []  # MatchStats.rating, everyone who played (a Season's best-rated table)
	for t in [home, away]:
		for p in t.players + t.subbed_off:
			r.ratings.append({"side": side_of.call(t), "name": p.display_name, "rating": snappedf(stats.rating(p), 0.1)})
	return r


## Tactic Slot `i` for `t` (keys 1-4): its instructions at once, its formation at the next stoppage
## (_stoppage_news). Not again for TACTIC_COOLDOWN. Whether it switched.
func switch_tactic(t: Team, i: int) -> bool:
	if i == t.tactic or t.tactic_left > 0.0 or i >= t.tactics.size():
		return false
	t.tactic = i
	t.tactic_left = TACTIC_COOLDOWN
	t.instruct(t.tactics[i].instructions)
	t.pending_formation = t.tactics[i].formation
	flash("%s  TACTIC: %s" % [t.short, Team.TACTICS[i]], 1.5)
	return true


## Each human's keys 1-4 (Human's tactic_1 ... tactic_4), and the sides' cooldowns.
func _tactic_keys(delta: float) -> void:
	for t in [home, away]:
		t.tactic_left = maxf(0.0, t.tactic_left - delta)
	if not dugouts.is_empty() and autoplay:  # the numbers are the bar's
		return
	for h in humans:
		for i in Team.TACTICS.size():
			if Input.is_action_just_pressed(h.action("tactic_%d" % (i + 1))):
				switch_tactic(h.team, i)


## A human's man hurt or worn out (WORN_OUT): "X MAY NEED SUBSTITUTING" on the banner when it's
## free, once per man.
func _sub_alerts() -> void:
	if _banner_left > 0.0 or (autoplay and dugouts.is_empty()):
		return
	for h in humans:
		for p in h.team.players:
			if not p.alerted and not p.sent_off and (p.injury > 0 or p.condition < WORN_OUT):
				p.alerted = true
				flash("%s\nMAY NEED SUBSTITUTING" % p.display_name, 2.5)
				return


## In a competition, the goals in the round's other fixtures (already simulated: Season) come in
## on the banner at their minutes, when it's free: "LATEST: X 1-0 Y".
func _latest_scores() -> void:
	if _latest == null:
		_latest = []
		var others: Array = competition.current().filter(func(f): return f != competition_fixture \
			and not f.result.is_empty()) if competition else []
		for f in others:
			var score := [0, 0]
			var goals: Array = f.result.scorers.duplicate()
			goals.sort_custom(func(a, b): return a.minute < b.minute)
			for g in goals:
				score[0 if g.side == "home" else 1] += 1
				_latest.append([float(g.minute), "LATEST\n%s %d-%d %s" % [f.home, score[0], score[1], f.away]])
		_latest.sort_custom(func(a, b): return a[0] < b[0])
	if not _latest.is_empty() and _banner_left <= 0.0 and minute() >= _latest[0][0]:
		flash(_latest.pop_front()[1], 2.5)


## The match clock in match minutes: 45 a half, extra time after 90.
func minute() -> float:
	return clock / half_seconds * 45.0


static func _bind_inputs() -> void:
	var keys := {"anim_viewer": [KEY_F1], "debug_overlay": [KEY_F3]}  # players' controls: Human.bind_inputs
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
