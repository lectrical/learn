# App icon

## Why

The app still has Flutter's stock icon on Android, iOS and Windows. It needs its own, so it
looks like a finished app and is easy to spot on the home screen.

## The icon

A violet lightning bolt inside a green answer ring, on the Aura near-black.

- Background `#15141B` (Aura's background).
- Ring drawn as the app draws `AnswerRing`: a thin track (`#29263C`), and a thick green arc
  (`#61FFCA`) about three-quarters round from the top, with square ends.
- Bolt `#A277FF` (Aura's primary) in the middle.

Goals: one simple shape that still reads at home-screen size. Non-goals: the app's name, the
launch screen, anything inside the app.

## Approaches

1. **Master SVG, rendered to PNG, then `flutter_launcher_icons`** (chosen). The drawing lives
   in `assets/icon/`; PNGs are rendered with `resvg` through `npx` (nothing added to the
   project); `flutter_launcher_icons`, a dev dependency, writes every platform's files from
   them. Changing the icon later is: edit the SVG, render, run the tool again.
2. **Place every file by hand**: Android vector drawables, iOS PNGs, a Windows `.ico`. No new
   dev dependency, but the `.ico` needs a tool anyway and redoing it is fiddly.

## Files

- `assets/icon/icon.svg`: the full icon (iOS, Windows, older Android).
- `assets/icon/foreground.svg`: ring and bolt on transparent, inside Android's 66% safe area,
  for the adaptive icon; its background is the plain colour `#15141B`.
- `assets/icon/monochrome.svg`: one colour, for Android 13 themed icons.
- `assets/icon/README.md`: how to render and regenerate.

## Left to the builder

The exact bolt shape and ring size, as long as it matches the chosen sketch.
