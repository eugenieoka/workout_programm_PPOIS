# C++ workout programm

## Team #5
- Member 1 - German Kovalev (Itamit12) - database work, documentation
- Member 2 - Evgeny Belyuk (eugenieoka) - logic implementation, documentation
- Member 3 - Ilya Krasovsky (svechof) - testing, marketing, documentation

## Project description
An iOS application that automatically builds an individual training plan
from the user's parameters: experience level, goal, available time,
health constraints and available equipment.

## Build

```bash
cmake -S . -B build
cmake --build build -j
ctest --test-dir build --output-on-failure
```

## iOS app

The SwiftUI app is in `ios/` and targets iOS 18 or later. It reuses the C++
`WorkoutService` through an Objective-C++ bridge and bundles the shared
`data/` schema, migrations, and seed files.

Requirements: macOS with Xcode and an iOS 18 SDK, plus XcodeGen:

```bash
brew install xcodegen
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

The app stores its database at `Application Support/Workout/workout.db`.
See [docs/ios.md](docs/ios.md) for architecture, screens, project layout, and
CI details.

## Console UI

```bash
./build/workout_cli
./build/workout_cli --help
```

The console UI is Russian-language and uses the UI-agnostic `WorkoutService`.
See [docs/ui.md](docs/ui.md) for the menu map, architecture, and test coverage,
and [docs/plan-generation.md](docs/plan-generation.md) for plan selection
priority and specialization behavior.
The default database is `~/.workout/workout.db`; `--db`, `--data-dir`,
`WORKOUT_DB`, and `WORKOUT_DATA_DIR` are supported. Existing databases are
migrated to the current schema version automatically on startup.
