# Mithu Dash

An original endless runner made with Flutter. Mithu, a little orange fox-cat with a green scarf,
runs through a sunset meadow full of flowers, butterflies, fireflies, grazing deer and a sleepy
village. Jump over sleeping hedgehogs and crates, slide under lantern gates, and collect glowing
mangoes. The game gets faster the longer you run.

All art is drawn in code (Flutter `CustomPainter`), so there are no image files to license.
The only bundled asset is the Baloo 2 font (SIL Open Font License, see `assets/fonts/OFL.txt`).

## Controls

| Action | Phone | Keyboard |
| --- | --- | --- |
| Jump (tap again in the air for a double jump with a flip) | Tap, or swipe up | Space, Up, W |
| Slide (in the air: drop fast) | Swipe down | Down, S |
| Pause | Pause button | P, Esc |

The game pauses by itself when the app goes to the background. Score = distance + 10 per mango.
The best score is saved on the phone.

## Project layout

```
lib/main.dart                 app setup: landscape only, full screen, font
lib/game/world.dart           game rules: physics, speed, obstacles, mangoes, collisions, score
lib/game/game_screen.dart     game loop, touch and keyboard input, menu/HUD/pause/game over screens
lib/game/game_painter.dart    draws one frame, layer by layer
lib/game/art/hero_art.dart    Mithu the runner
lib/game/art/scene_art.dart   sky, sun, clouds, hills, village, deer, meadow, flowers, obstacles, mangoes
lib/game/score_store.dart     saves the best score (shared_preferences)
test/                         rule tests and a widget test
tool/                         store screenshot generator and the 512 px store icon
```

## Run it

You need Flutter 3.50 or newer (the project uses the `material_ui` package that replaced
`package:flutter/material.dart`).

```
flutter pub get
flutter run                 # on a connected Android phone or emulator
flutter run -d chrome       # in a desktop browser
flutter analyze
flutter test
```

Store screenshots (writes `tool/screenshots/*.png`):

```
flutter test tool/store_screenshots_test.dart --update-goldens
```

## Before your first Play Store upload

1. **Pick your own package name.** Change `applicationId` in `android/app/build.gradle.kts`
   from `com.mithudash.mithu_dash` to something you own, for example `com.yourname.mithudash`.
   It can never change after the first upload.
2. **Version.** Set `version: 1.0.0+1` in `pubspec.yaml`. Raise the number after `+` on every upload.
3. **Create your upload key** (once, keep it forever):

   ```
   keytool -genkey -v -keystore ~/mithu-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

   Then create `android/key.properties` (it is in `.gitignore`, never commit or share it):

   ```
   storePassword=your-store-password
   keyPassword=your-key-password
   keyAlias=upload
   storeFile=/home/you/mithu-upload.jks
   ```

   Back up the `.jks` file and the passwords somewhere safe. With Play App Signing, Google holds
   the real app key and you can reset a lost upload key, but it takes time.
4. **Build the app bundle** that Play Console wants:

   ```
   flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
   ```

   The file is `build/app/outputs/bundle/release/app-release.aab`. Keep `build/symbols` so crash
   reports can be read later. For a test APK to install on your own phone:
   `flutter build apk --release`.

## Security and privacy built in

- **No secrets in the code.** No API keys, no passwords, no server addresses. The signing key is
  read from `android/key.properties`, which git ignores, together with `*.jks` and `*.keystore`.
- **No permissions in the release app.** The main `AndroidManifest.xml` asks for nothing. Flutter
  adds `INTERNET` only in the debug and profile builds (needed for hot reload).
- **No internet traffic.** The game works fully offline and sends no data anywhere, so the
  Data safety form can honestly say "no data collected or shared" (until you add ads or analytics).
- **No backup of app data** (`allowBackup="false"`) and **no plain HTTP** (`usesCleartextTraffic="false"`).
- **Code shrinking.** Release builds use R8 (`isMinifyEnabled`, `isShrinkResources`), and the
  build command above obfuscates the Dart code.
- **Best score is checked when loaded** (must be a whole number between 0 and 100,000,000) and a
  broken value is ignored. It lives only on the phone. If you later add online leaderboards, check
  scores on a server, never trust a number sent by the app.
- **Immersive full screen and landscape only**, so no accidental rotations mid-run.

## Adding ads or purchases later

Both change the security and privacy picture, so do them deliberately:

- **Ads:** use the `google_mobile_ads` package. Good places: a rewarded ad on the game over card
  ("watch an ad to keep running once"), or an interstitial every few runs, never during a run.
  Ads need the `INTERNET` permission and the advertising ID (`com.google.android.gms.permission.AD_ID`),
  a privacy policy URL, an updated Data safety form and, in many countries, a consent screen.
  Keep the AdMob app ID in the manifest as the docs say; it is not a secret, but your AdMob account is.
- **In-app purchases:** use the `in_app_purchase` package, for example a "remove ads" item or new
  outfits for Mithu. Verify purchases on a server you control before unlocking anything valuable.

## Changing the art

Every picture is a plain Dart function, so you can restyle or replace any of them:

- `paintHero` in `lib/game/art/hero_art.dart` draws Mithu. Change `HeroColors` for a new colour
  scheme, or replace the function with sprite frames (`canvas.drawImageRect`) from an artist.
- `lib/game/art/scene_art.dart` has one function per layer (`paintSky`, `paintHills`,
  `paintMeadowFront`, `paintObstacle`, `paintMango`...). The `Palette` class at the top sets all
  the scene colours. Replace any layer with an image and keep the others.
- Hit boxes live in `world.dart` (`runnerBox`, `obstacleBox`), so new art does not change the rules.

## What has and has not been tested

- `flutter analyze` is clean and `flutter test` passes (jump height, double jump, sliding under
  lanterns, crashing, speed cap, and an automatic player that survives 60 seconds on five layouts).
- The screens were rendered to images and checked by eye.
- Not yet tested: a real Android phone, an emulator, and the Android release build itself
  (no Android SDK was available where this was made). Run `flutter run` and
  `flutter build appbundle` on your computer first, and fix anything Gradle reports.
