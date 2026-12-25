# Fonts

All under the SIL Open Font License 1.1; each licence is next to its font. All were downloaded from
the Google Fonts repository (github.com/google/fonts, `ofl/`) on 2026-10-26.

| File | Font | Use | Changes |
|---|---|---|---|
| `PixelifySans.ttf` | Pixelify Sans (variable), © 2021 The Pixelify Sans Project Authors | Pixel edition: headings (28 px and up) | none |
| `OSCFJersey.ttf` | Jersey 10, © 2023 The Soft Type Project Authors | Pixel edition: all other text | unitsPerEm 1400 → 1085 (drawn 1.29× larger, so its capitals match Exo 2's at the same size); renamed "OSCF Jersey". Licence: `Jersey10-OFL.txt` |
| `Antonio.ttf` | Antonio (variable), © 2013 The Antonio Project Authors | The menus, and the match in Rendered and 3D: weight 700. Stands in for Tungsten Semibold | none. Downloaded 2026-12-25 |
| `Exo2-Italic.ttf` | Exo 2 Italic (variable), © 2013 The Exo 2 Project Authors | The names on the advertising boards (`tools/make_boards.py`) | none |

Set in `scripts/ui_text.gd` (`UiText.apply_font`).

`Tungsten-Semibold.otf` or `.ttf` (Hoefler&Co, commercial) is used in Antonio's place when it's here. It
needs a licence of your own that covers use in a game, and it never goes into git (`.gitignore`).
