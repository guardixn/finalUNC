# finalUNC logo: One Line

## Colors

| Name | Hex | Use |
| --- | --- | --- |
| Window blue | `#2F6FEB` | Round icons. The same blue as the buttons in the window |
| Night | `#16306B` | Large surfaces: banners, social picture, Roblox icon |
| Night line | `#1B3A7E` | The quiet line pattern on Night, nothing else |
| Graphite | `#17181A` | Letters on light backgrounds. The window background |
| White | `#FFFFFF` | Letters on dark backgrounds |
| Amber | `#FFB224` | The full stop, on dark backgrounds |
| Amber light | `#FFCB4D` | The full stop on Window blue only |
| Amber deep | `#F09A00` | The full stop on white only |
| Ice | `#C3D0EA` | Small text on Night |
| Teal | `#0C6163` | Spare icon color. Close to debUNC, so not the first choice |

Letters are one color. Amber is only for the full stop. The one exception is the amber icon, where letters and stop are both Graphite.

## Space and size

- Clear space: two full stops wide on every side.
- `mark-*.svg`: from 48 px wide.
- `icon-*.svg` (round pictures): from 40 px. Its gaps are wider, so it stays sharp when small.
- `mark-small-32.svg`: exactly 32 px. `mark-small-16.svg`: exactly 16 px.
- `wordmark-*.svg`: from 90 px wide.

## Do not

- Do not remove the full stop, move it or make it another color.
- Do not close the gap between N and C.
- Do not put "final" as normal text next to the mark. Use the wordmark file.
- Do not add outlines, shadows, gradients or a tilt.
- Do not stretch it, and do not put it on a busy picture without a dark layer under it.

In normal text the name is always written finalUNC, without the full stop.

## Fonts

The letters are drawn by hand. The line "the final UNC test" is set in Outfit (SIL Open Font License) and saved as shapes. Builder Sans is not used: its license allows only Roblox brand material.

## Files

Each picture is alone in its file. Every PNG has a vector version with the same name in `svg`.

| Folder | What is in it |
| --- | --- |
| `icon-square` | The mark on a full color, 4096x4096, for profile pictures |
| `icon-round` | The same as a circle with a transparent outside |
| `wordmark` | The name on each color, and with a transparent background |
| `mark` | Only the mark, transparent |
| `banners` | Discord server banner and invite, GitHub social preview, README header |
| `roblox` | Game icon and thumbnail |
| `favicon` | Small sizes and `.ico` |

`for-dark` has light letters for dark backgrounds. `for-light` has dark letters for light backgrounds.
