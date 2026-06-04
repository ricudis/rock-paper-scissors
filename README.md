# Rock Paper Scissors

Offline Flutter app that acts as your **reverse rock–paper–scissors referee**. The strategy engine picks **your** move; you play it against a real person and **tap what they threw**. The meta-game is reading patterns—the app infers opponent style (Aggressive, Copycat, Chaotic, Analyst), adapts each round, and tracks stats for named opponents.

The algorithm used to predict opponents' moves is a novel prediction algorithm for Rock-Paper-Scissors, based on trusted evidence from reddit posts, AI suggestions, clickbait articles, game psychology and even one actual research paper ([Wang, Xu, Zhou 2014]). All the different strategies are blended in a Bayesian model predicting the opponent's move.   

**This approach has been validated with great success against a large (*n* = 2) cohort of professional, experienced, semi-drunk hostesses in several Asian KTV pubs. Generalizability to sober opponents or larger sample sizes remains an open research question.**

**Package:** `dev.ricudis.rps` · **Platforms:** Android, macOS

![Post-apocalyptic steampunk splash — Rock, Paper, and Scissors (macOS)](assets/splash/rps-postapocalyptic.png)

---

## How it works

1. **Setup** — Choose opponent (saved name, new, or anonymous), gender prior, and mode (**Endless** or **First to 5**).
2. **Round** — The app shows the move to play (with an optional privacy toggle to hide the gesture from onlookers).
3. **Report** — Tap rock, paper, or scissors for what the opponent played.
4. **Learn** — Scores update; beliefs and hints refine the **Reading** line for the next round.

Game logic lives in pure Dart under `lib/rps/`; UI under `lib/ui/`. See [Documentation](#documentation) below for deeper guides.

---

## Features

- Bayesian archetype inference + conditional-response (CR) blend in predictions
- Named opponents with lifetime stats, match history, and seeded rounds/beliefs
- First to 5 tournaments, micropause feedback, conditional strategy hints
- Per-style local records; settings persisted via `shared_preferences`

---

## Prediction algorithm

Each round the engine in `lib/rps/strategy.dart` estimates what the human opponent will throw, then picks your counter-move.

**Infer style.** The app maintains beliefs over four archetypes (Aggressive, Copycat, Chaotic, Analyst) for the session gender. After you report their move, it updates those beliefs with a Bayesian step (with a likelihood floor and a small mix back to the prior so reads can recover if habits change).

**Predict their move.** For each archetype it builds rock/paper/scissors weights from population baselines (informed by [Rempton Games](https://remptongames.com/2024/08/24/how-to-win-rock-paper-scissors-and-why-it-matters-more-than-you-think/)) and round history—openings, copycat mirroring, streak reactions, and similar rules. Those per-style distributions are blended using the current beliefs, then mixed with a **conditional-response (CR)** cycle model (Wang–Xu–Zhou 2014) that captures stay/shift tendencies after wins and losses.

**Choose your move.** When a clear tactical pattern matches (e.g. you won last round, they repeated twice), the engine uses a fixed counter rule; otherwise it counters the highest-probability opponent move from the mixture. Openings use a mostly strategic random sample so play is not perfectly predictable.

The UI **Reading** line shows the best-fit archetype; hints describe expected opponent behavior, not their exact next gesture. Full detail: [docs/algorithm/prediction.md](docs/algorithm/prediction.md).

---

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) compatible with **Dart SDK ^3.11** (see `pubspec.yaml`)
- Run `flutter doctor` and resolve any reported issues before building

**Android**

- Android SDK (Android Studio or command-line tools)
- A device with USB debugging enabled, or an Android emulator

**macOS**

- macOS with [Xcode](https://developer.apple.com/xcode/) (full Xcode app, not only Command Line Tools)
- Xcode command-line tools: `xcode-select --install`
- CocoaPods (for macOS native deps): `sudo gem install cocoapods` or Homebrew: `brew install cocoapods`

Enable desktop if needed:

```bash
flutter config --enable-macos-desktop
```

---

## Installation

Clone the repository, then from the project root:

```bash
flutter pub get
```

Optional checks:

```bash
flutter analyze
flutter test
```

List available devices:

```bash
flutter devices
```

---

## Run on Android

**Emulator** — Start an AVD from Android Studio (Device Manager), then:

```bash
flutter run -d android
```

**Physical device** — Enable developer options and USB debugging, connect the device, accept the debugging prompt, then:

```bash
flutter run
```

Pick the Android device if several are listed, or pass its ID from `flutter devices`:

```bash
flutter run -d <device-id>
```

**Release APK** (installable on device):

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

For Play Store–style bundles:

```bash
flutter build appbundle --release
```

> Release builds currently use debug signing in `android/app/build.gradle.kts`. Configure your own keystore before publishing.

---

## Run on macOS

First run may fetch macOS pods:

```bash
cd macos && pod install && cd ..
```

Run the app on the desktop:

```bash
flutter run -d macos
```

**Release build** (`.app` bundle):

```bash
flutter build macos --release
```

Output: `build/macos/Build/Products/Release/flutter_rps.app` (open from Finder or `open build/macos/Build/Products/Release/flutter_rps.app`).

If Xcode reports signing issues, open `macos/Runner.xcworkspace` in Xcode, select the **Runner** target, and set **Signing & Development Team** for local development.

---

## Project layout

```
lib/
  main.dart           # App entry (splash → setup → game)
  rps/                # Rules, strategy, stats, settings (no Flutter imports)
  ui/                 # Setup flow and game screen
test/                 # Unit and widget tests
docs/                 # Game design, algorithm, development guides
```

---

## Documentation

| Topic | Document |
|-------|----------|
| **Game** — loop, rules, setup, UI, persistence | [docs/game/overview.md](docs/game/overview.md) |
| **Game design & plans** — principles, backlog, Cursor plan todos | [docs/game/ideas.md](docs/game/ideas.md) |
| **Algorithm** — modeling, CR blend, move selection | [docs/algorithm/prediction.md](docs/algorithm/prediction.md) |
| **Development** — architecture, storage keys, tests | [docs/development.md](docs/development.md) |


---

## License

[MIT](LICENSE) — Copyright (c) 2026 Christos Rikoudis. See [LICENSE](LICENSE) for the full text.