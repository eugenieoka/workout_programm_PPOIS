# iOS app

The iOS client is a SwiftUI application that targets iOS 18 and later. It uses
the existing C++ `WorkoutService` through an Objective-C++ bridge, so the
database schema, migrations, plan generation, and validation logic stay shared
with the console application.

The UI is Russian-language. Source code, comments, and documentation are in
English. Canonical exercise and plan-day names remain English in the database
and are localized only for display.

## Requirements

- macOS with Xcode and an iOS 18 or later SDK.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`.
- The repository `data/` directory, which is bundled into the app.

## Project layout

| Path | Purpose |
|---|---|
| `ios/project.yml` | XcodeGen project definition; source of truth for targets and build settings. |
| `ios/WorkoutPlanner.xcodeproj` | Generated Xcode project, committed for convenience. |
| `ios/ThirdParty/nlohmann/json.hpp` | Vendored JSON dependency used by the C++ core. |
| `ios/WorkoutPlanner/App` | App entry point, `AppContainer`, `SessionStore`, and root tabs. |
| `ios/WorkoutPlanner/Bridge` | Objective-C++ bridge and bridge DTOs. |
| `ios/WorkoutPlanner/Models` | Swift domain models, enums, and form data. |
| `ios/WorkoutPlanner/Services` | `WorkoutClient`, client protocol, mappings, and the test mock. |
| `ios/WorkoutPlanner/Features` | Profiles, catalog, plan generator, and saved-plan screens. |
| `ios/WorkoutPlanner/Localization` | Russian strings, exercise catalog localization, and day recommendations. |
| `ios/WorkoutPlanner/Support` | Shared formatting and small SwiftUI helpers. |
| `ios/WorkoutPlanner/Resources/Assets.xcassets` | App icon asset catalog. |
| `ios/WorkoutPlanner/Resources/ExerciseMedia` | RepDB exercise illustrations and `manifest.json`. |
| `ios/WorkoutPlannerTests` | Bridge, client, view-model, media, localization, and UI smoke tests. |

## Architecture

The app follows MVVM:

```text
SwiftUI View
    -> ViewModel (@MainActor, @Observable)
    -> WorkoutClientProtocol
    -> WorkoutClient (async/await)
    -> WorkoutBridge (Objective-C++)
    -> WorkoutService (C++ / SQLite)
```

- The `WorkoutCore` static library compiles `src/core`, `src/db`, and `src/app`
  (excluding `AppOptions.cpp`) and links `libsqlite3.tbd`.
- `WorkoutBridge` serializes all C++ and SQLite calls on one queue and delivers
  completion handlers on the main queue.
- `WorkoutClient` converts bridge DTOs into Swift models and maps
  `ServiceError` values to `WorkoutError`.
- View models own screen state and call `WorkoutClientProtocol`; views do not
  access the bridge or database directly.
- `MockWorkoutClient` provides an in-memory implementation for tests and UI
  smoke coverage.
- `ExerciseMediaCatalog` loads the bundled `ExerciseMedia/manifest.json` and
  resolves the canonical exercise name to decoded square illustrations.

## Database and resources

- `data/` is added to the app bundle as a folder reference, preserving
  `migrations/`.
- `WorkoutPlanner/Resources/Assets.xcassets/AppIcon.appiconset/` contains the
  1024×1024 opaque app icon.
- `WorkoutPlanner/Resources/ExerciseMedia/` is added as a folder reference,
  preserving `manifest.json` and 110 WebP illustrations (512×512) in the app
  bundle.
- `manifest.json` maps all 58 canonical exercise names to a `start` + `peak`
  frame pair, or a single `main` frame for `Plank`, `Treadmill Run`,
  `Side Plank`, `Stationary Bike`, `90/90 Hold`, and `Cat-Cow`.
- Missing or corrupt manifests, missing image files, and images that cannot be
  decoded as squares are treated as unavailable media without crashing; the
  detail screen simply omits the media section.
- The live database is created at
  `Application Support/Workout/workout.db`.
- On first launch the app creates the schema, applies migrations, and loads the
  seed data.
- Paths are injected through `AppContainer` and `WorkoutBridge`; tests use
  `:memory:` databases and do not touch the user database.
- The iOS target does not modify the database layer or the C++ service.

## Screens

- **Profiles**: list, create, edit, delete, select the current profile, and
  manage one-rep maximum values. Only reps-based exercises are available for
  1RM entry; duration-based exercises are excluded.
- **Catalog**: browse exercises, search by canonical or Russian names, filter
  by muscle group, equipment, kind, structure, and difficulty, and open an
  exercise detail screen. The detail screen shows the measurement mode
  (repetitions or duration), square RepDB `start`/`peak` illustrations (or one
  `main` illustration) with Russian accessibility labels and pose captions.
  The 1RM section is hidden for duration-based exercises, and the media section
  is hidden when the illustration is unavailable.
- **Generator**: choose a profile and specialization focus, generate a weekly
  plan, review warmup/cooldown recommendations, reps or durations, and
  approximate weights for reps-based exercises, and save multiple plans.
- **Plans**: view saved plans for the selected profile, inspect plan details,
  activate or delete a plan, and edit one exercise: sets, reps, rest, and
  optional working weight for reps-based exercises, or sets, per-set duration,
  and rest for duration-based exercises.

The interface uses standard SwiftUI navigation, forms, lists, pickers,
steppers, toggles, alerts, confirmation dialogs, SF Symbols, system colors, and
Dynamic Type. The only bundled image assets are the app icon in
`Resources/Assets.xcassets/` and the RepDB exercise illustrations in
`Resources/ExerciseMedia/`.

## Localization and formatting

- `WorkoutStrings` contains Russian UI text, enum labels, validation messages,
  and plan/status wording, including exercise media captions, measurement
  labels, duration validation, unsupported 1RM errors, and Russian
  accessibility labels.
- `ExerciseCatalog` maps all 58 seeded exercise names to Russian display names
  and supports Russian/canonical search with `ё`/`е` normalization.
- `DayLocalization` maps plan-day names and provides warmup/cooldown
  recommendations.
- `WorkoutFormat` centralizes units and plan formatting, including approximate
  weights, duration prescriptions such as `3 × 45 сек · отдых 60 сек`, and
  days per week.

## Build and run

```bash
cd ios
xcodegen generate
open WorkoutPlanner.xcodeproj
```

Select the `WorkoutPlanner` scheme and an iOS 18 or later simulator, then run
the app.

After adding or removing source files, or after changing `project.yml`, run
`xcodegen generate` again and commit the regenerated project.

## Tests

```bash
cd ios
xcodebuild test \
  -project WorkoutPlanner.xcodeproj \
  -scheme WorkoutPlanner \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO
```

The test target is hosted in the app and covers:

- bridge initialization, profile/1RM/catalog/plan operations, error mapping,
  and serialized concurrent calls, including measurement/duration DTOs and
  duration plan editing;
- `WorkoutClient` mappings and in-memory plan flows, including duration-aware
  mock generation/validation and unsupported 1RM errors;
- session state, profile/catalog/generator/plan view models, and plan exercise
  editing for reps- and duration-based exercises;
- exercise media: manifest coverage of all 58 canonical exercises, existence
  and 512×512 decoding of all 110 WebP files, graceful handling of missing or
  corrupt manifests/files, and media lookup for every exercise;
- Russian localization and formatting, including media captions,
  accessibility labels, measurement labels, duration prescriptions, and
  unsupported-measurement errors;
- UI smoke coverage for the root screen, all feature screens, and the
  exercise detail media section with and without available media.

## CI

`.github/workflows/ci.yml` runs two jobs:

- **C++ (Linux)**: configures, builds, and runs the C++/console test suite.
- **iOS (macOS)**: installs XcodeGen, regenerates the project, chooses an
  available iPhone simulator, and runs the iOS test suite with code signing
  disabled.
