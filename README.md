# Pizza Shop: Cook, Prepare, Serve

An offline-first, landscape pizza restaurant game for iOS and Android, built with Flutter.

Guests order; you roll dough, cook sauces, grate, chop, build, bake, cut, box and serve. Stations keep working while you do something else.

- 100 story days, 12 special challenges, and Relaxed, Timed and Free Cooking modes
- 11 upgrades, a skippable five-day guide, and progress that survives the app being closed

## Run

```sh
flutter pub get
flutter run
```

`flutter run` works as is. Building for the simulator without running can fail on newer Xcode versions with
`does not contain architectures "arm64 x86_64"`. If that happens on an Apple silicon Mac:

```sh
FLUTTER_XCODE_ARCHS=arm64 FLUTTER_XCODE_ONLY_ACTIVE_ARCH=YES flutter build ios --simulator
```

If a build stops with `No space left on device`, free some disk space. Allow at least 10 GB.

## Test

```sh
flutter analyze
flutter test
flutter test integration_test/device_test.dart -d DEVICE   # real storage, sound and frame times
mkdir -p /tmp/shots && SHOTS=/tmp/shots flutter test --tags shots   # renders every screen to PNG; add LOOK=dark for night
```

## Release

```sh
flutter build apk --release        # or: appbundle, for Google Play
flutter build ipa --release        # needs your Apple signing identity
```

Android release builds read `android/key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`) and fail if that file is missing. Debug and profile builds do not need it. Do not commit `key.properties` or a keystore. Production uploads go through the manual **Production Deploy** GitHub Actions workflow.

### Requiring an update

The update screen is **off** until the build is told where to look. Host a JSON file over HTTPS:

```json
{
  "android": {"minVersion": "1.0.0", "storeUrl": "https://play.google.com/store/apps/details?id=com.the_lazy_bear_club.pizza_game"},
  "ios": {"minVersion": "1.0.0", "storeUrl": "https://apps.apple.com/app/idYOUR_APP_ID"}
}
```

and pass its address to every release build:

```sh
flutter build appbundle --release --dart-define=UPDATE_CONFIG_URL=https://YOUR_SITE/pizza_shop.json
```

Raise `minVersion` only once that version is live in the store: anyone older is stopped until they update.

## Where things are

- `lib/features/*/domain`: game rules, in plain Dart with no Flutter imports
- `lib/features/*/presentation`: screens and stations
- `assets/data`: ingredients, recipes, guests, days, challenges and upgrades
- `tool`: Python scripts that draw the art, synthesise the sound and generate the data
- [ARCHITECTURE.md](ARCHITECTURE.md), [docs/ASSETS.md](docs/ASSETS.md)
