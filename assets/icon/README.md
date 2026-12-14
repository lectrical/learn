# App icon

A violet bolt inside a green answer ring, on the Aura near-black. Design:
`docs/superpowers/specs/2026-12-14-app-icon-design.md`.

| File | Used for |
|---|---|
| `icon.svg` | The whole icon, square: iOS, Windows and older Android phones |
| `foreground.svg` | Ring and bolt on transparent: the front layer of Android's adaptive icon (its back layer is the colour `#15141B`) |
| `monochrome.svg` | Ring and bolt in one colour: Android 13 themed icons |

The PNGs beside them are made from the SVGs. Nothing here goes into the app itself.

## Changing the icon

Edit the SVGs, then from the repo root (PowerShell):

```powershell
cd assets/icon; foreach ($f in 'icon','foreground','monochrome') { npx -y @resvg/resvg-js-cli@2.6.2-beta.1 --fit-width 1024 "$f.svg" "$f.png" }; cd ../..
dart run flutter_launcher_icons
dart run tool/windows_icon.dart
git checkout -- ios/Runner.xcodeproj/project.pbxproj
```

The last line undoes a change the tool makes to an unrelated iOS build setting
(`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`).

`flutter_launcher_icons` makes the Android and iOS icons. `tool/windows_icon.dart` makes the
Windows one, with a picture for each size Windows shows (16 to 256 px), because the tool only
writes a single 256 px picture. `test/core/app_icon_test.dart` checks those sizes are there.

The tool's settings are in `flutter_launcher_icons.yaml`. It already shrinks the Android front layer
into the safe area (a 16% inset), so draw `foreground.svg` and `monochrome.svg` full size.
