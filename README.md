# Workout Planner

<p align="center">
  <img src="ios/WorkoutPlanner/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="160" alt="Workout Planner app icon">
</p>

Workout Planner is a training-plan application built around a shared C++ core.
It automatically builds an individual training plan from a user's experience
level, goal, available time, health constraints, and available equipment. The
core is exposed through a Russian-language console UI and an iOS SwiftUI app.

## Team #5

- Member 1 - German Kovalev (Itamit12) - database work; documentation
- Member 2 - Evgeny Belyuk (eugenieoka) - logic, console UI, IOS UI implementation; documentation
- Member 3 - Ilya Krasovsky (svechof) - marketing, IOS assets implementation; documentation

## Features

- User profiles with training experience, goals, schedule limits, health
  constraints, and available equipment.
- One-rep maximum tracking and approximate working-weight calculation.
- Catalog of 58 exercises with search, filters, Russian localization, and
  illustrations in the iOS app. Loadable exercises support reps with optional
  weight/1RM, while timed, cardio, and mobility exercises use duration only.
- Weekly plan generation with specialization focus, warmup and cooldown
  recommendations, and day composition.
- Saved plans with review, editing, activation, and deletion.
- Shared C++ service layer used by both the console and iOS interfaces.

## Requirements

### C++ core and console

- CMake 3.16 or newer.
- A C++17 compiler.
- SQLite3 development libraries.

CMake fetches `nlohmann/json` and GoogleTest during configuration, so the first
configure requires network access.

### iOS app

- macOS with Xcode and an iOS 18 or newer SDK.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen):
  `brew install xcodegen`.

## Build and test

### C++ core and console

From the repository root:

```bash
cmake -S . -B build
cmake --build build -j
ctest --test-dir build --output-on-failure
```

Run the console application:

```bash
./build/workout_cli
./build/workout_cli --help
```

### iOS app

```bash
cd ios
xcodegen generate
open WorkoutPlanner.xcodeproj
```

Run the iOS tests from `ios/`:

```bash
xcodebuild test \
  -project WorkoutPlanner.xcodeproj \
  -scheme WorkoutPlanner \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO
```

The iOS app stores its database at
`Application Support/Workout/workout.db`. See [docs/ios.md](docs/ios.md) for
architecture, screens, project layout, and CI details.

## Demo

https://github.com/user-attachments/assets/343a3e3b-8ab5-4aab-8e8d-681f78dead08

## Console UI

The console UI is Russian-language and uses the UI-agnostic `WorkoutService`.
The default database is `~/.workout/workout.db`; `--db`, `--data-dir`,
`WORKOUT_DB`, and `WORKOUT_DATA_DIR` are supported. Existing databases are
migrated to the current schema version automatically on startup.

See [docs/ui.md](docs/ui.md) for the menu map, architecture, and test coverage,
and [docs/plan-generation.md](docs/plan-generation.md) for plan selection
priority and specialization behavior.

## Exercise media

Exercise illustrations in the iOS app are 110 static 512×512 WebP images from
the free tier of the [RepDB exercise dataset](https://github.com/RepDB/exercise-dataset).
Most exercises show start and peak positions side by side; six use a single
main frame: `Plank`, `Treadmill Run`, `Side Plank`, `Stationary Bike`,
`90/90 Hold`, and `Cat-Cow`. Images are mapped by canonical exercise name in
`ios/WorkoutPlanner/Resources/ExerciseMedia/manifest.json`.

[Exercise data by RepDB (repdb.co)](https://repdb.co)

Use of the illustrations is governed by the
[RepDB Free Tier License v1.0](https://github.com/RepDB/exercise-dataset/blob/main/LICENSE-DATA.md).
Only the images required by the app are bundled.

## Project structure

| Path | Purpose |
|---|---|
| `include/` | Public headers for core, database, service, and console layers. |
| `src/core/` | Users, exercises, workout plans, specialization, and plan generation. |
| `src/db/` | SQLite repositories, schema initialization, and migrations. |
| `src/app/` | `WorkoutService`, filtering, plan mapping, and application options. |
| `src/ui/` | Console UI implementation. |
| `src/main.cpp` | Console application entry point. |
| `data/` | Schema, migrations, and seed data shared by console and iOS. |
| `tests/` | C++ unit and integration tests. |
| `ios/` | iOS SwiftUI app, XcodeGen project definition, and XCTest suite. |
| `docs/` | Architecture, database, UI, iOS, and plan-generation documentation. |

## Documentation

- [iOS app](docs/ios.md)
- [Console UI](docs/ui.md)
- [Plan generation](docs/plan-generation.md)
- [Database layer](docs/db.md)

## CI

GitHub Actions runs two jobs:

- **C++ (Linux)**: configures, builds, and runs the C++ test suite.
- **iOS (macOS)**: installs XcodeGen, regenerates the Xcode project, and runs
  the iOS tests on an available iPhone simulator.
