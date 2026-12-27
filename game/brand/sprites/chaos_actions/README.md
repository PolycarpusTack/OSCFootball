# OSCF Chaos-action animation art (C.8) — prompts

Fourteen Chaos actions still borrow a FIFA 96 animation (`anim` in `MOVES`,
`scripts/chaos_actions.gd`). This folder holds the generation prompts for their own
art. **No sheets have been generated yet**; each `<move>_prompt.txt` is ready to run.

The prompts follow the line-action recipe (`../line_actions/`): six full-body poses
in a 3 × 2 grid on a 1536×1024 transparent RGBA canvas, 512×512 cells, standing feet
at local y=455, a right-facing three-quarter view (mirrored for the left), the OSCF
outfield kit (white shirt with red collar, royal-blue shorts, white socks) or the
green/black keeper kit. They describe body mechanics only: no external character,
game or move names.

## Lineup and contact markers

Human frame numbers are 1-based; JSON indices are 0-based. Windows are the move's
current `wind` / `active` / `recovery` seconds. With the six frames spread evenly over
`wind + active + recovery`, each contact frame falls inside the active window, which
starts `wind / (wind + active + recovery)` of the way through the strip.

| Priority | Move | Borrows | Windows (s) | Frame | JSON index | Event | Active frames |
| --- | --- | --- | --- | ---: | ---: | --- | --- |
| 1 | magnet_sole | `mark` | 0.18 / 0.35 / 0.2 | 2 | 1 | ball_pull | 2, 3, 4 |
| 1 | phalanx_wall | `mark` | 0.28 / 0.8 / 0.3 | 3 | 2 | wall_planted | 2, 3, 4, 5 |
| 1 | captain | `mark` | 0.3 / 0.1 / 0.3 | 3 | 2 | calm_referee | 3, 4 |
| 1 | bribe | `mark` | 0.4 / 0.1 / 0.3 | 4 | 3 | envelope_handed | 3, 4 |
| 1 | bass_drop | `gpound` | 0.45 / 0.1 / 0.4 | 4 | 3 | shock_pulse | 4 |
| 2 | ghost_step | `nutmeg` | 0.12 / 0.22 / 0.25 | 2 | 1 | ball_push | 2, 3 |
| 2 | pinball_pass | `kick` | 0.22 / 0.1 / 0.3 | 3 | 2 | ball_pass | 3 |
| 2 | stego_sweep | `tackle` | 0.25 / 0.12 / 0.4 | 3 | 2 | sweep_contact | 3 |
| 2 | spring_header | `header` | 0.2 / 0.35 / 0.3 | 4 | 3 | ball_header | 3, 4 |
| 2 | boomerang_cross | `vollkck` | 0.28 / 0.1 / 0.35 | 3 | 2 | ball_cross | 3 |
| 2 | rocket_throw | `glwthrw` | 0.45 / 0.1 / 0.35 | 4 | 3 | ball_release | 4 |
| 2 | palm_barrage | `gpunchu` | 0.12 / 0.7 / 0.4 | 2 | 1 | parry_window | 2, 3, 4, 5 |
| 2 | cyclone_scissor | `bicycle` | 0.25 / 0.4 / 0.45 | 4 | 3 | ball_kick | 3, 4 |
| 2 | dive | `fall` | 0.1 / 0.1 / 0.7 | 2 | 1 | dive_judged | 2, 3 |

Priority 1 are the moves that borrow a pose with nothing to do with the action
(`mark` is a standing marking pose; `gpound` is a keeper's ground save). Priority 2
borrow a FIFA 96 action that already roughly fits.

Notes per move:

- **phalanx_wall** draws only the acting player, with empty space on his left where
  the teammate stands; the teammate plays the same strip, positioned by the game.
  Frames 3 and 4 are a near-identical hold for the 0.8 s window.
- **captain** wears a yellow armband on the left upper arm and talks to an off-sprite
  referee. Yellow is outside the kit shader's recolour ranges, so it stays yellow.
- **bribe** is the one sheet with a hand-held prop: a manila envelope in frames 2–4,
  drawn as part of the hand. It is tan rather than white so `own_art` mode doesn't
  recolour it as shirt.
- **bass_drop** draws no shockwave; the game already plays the orange ring and dust
  from the effects sheet at the stomp.
- **palm_barrage** frames 2–5 are alternating jabs meant to loop over the 0.7 s
  window; frame 6 is the recovery.
- **dive** ends on the appeal pose; its 0.7 s recovery is the time on the ground.

## Generating

Use one existing sheet as the style reference: `../line_actions/grapple_tackle.png`
for outfield moves and `../line_actions/rising_fist.png` for the two keeper moves
(the OSCF starter footballer in `assets/sprites/oscf_starter/` also works for face
and proportions). Run each prompt as written and save the result next to it as
`<move>.png`. Check the sheet before packing: six poses, nothing crossing a cell
edge, real transparency (not a painted checkerboard), no ball, no text.

## Packing (not built yet)

The sheets would go through the same path as the line actions:

1. Measure each pose's bounds and add an entry per move to a `manifest.json` here
   (source rectangles, root adjustment, jump offsets, frame-duration weights, and
   the `contact_frame` index above).
2. Pack them with a tool like `tools/pack_oscf_line_actions.gd` into
   `<move>_192.png` strips of six 192×192 cells, sprite offset (-96, -168).
3. Point the moves' `anim` in `MOVES` at the new names and have `Anims` load them
   the way it loads the line actions, played through `Team.own_art_material` so the
   kit takes the team's colours.
4. Time each strip to its move's wind + active + recovery so the contact frame
   lands in the active window, and check it in the move-list preview and a match.
