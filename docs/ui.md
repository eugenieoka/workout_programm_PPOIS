# Console UI

The console UI is a Russian-language presentation layer on top of the
UI-agnostic `WorkoutService`. It does not contain SQL, domain validation, or
database access.

All user-facing UI text is Russian. Canonical English exercise and plan-day
names remain in the domain model and database and are localized only for
display. Technical identifiers such as CLI flags, JSON fields, and database
values remain English.

## Architecture

- `include/ui/ConsoleUI.h` — public `ConsoleUI` interface.
- `src/ui/ConsoleUI.cpp` — menu state machine, Russian text, input helpers, and
  formatting. Console-specific code stays in this single translation unit.
- `src/main.cpp` — parses `AppOptions`, initializes the database, and passes
  `std::cin` / `std::cout` to `ConsoleUI`.
- `src/app/DatabaseInitializer.cpp` — creates the database parent directory,
  opens SQLite, and delegates schema migrations and seed loading to
  `infra::DatabaseInitializer`.

`WorkoutService` never reads stdin, writes stdout, or formats Russian text. A
future iOS client can reuse the same service and map `ServiceError::code()` to
localized messages.

## Build and run

```bash
cmake -S . -B build
cmake --build build -j
ctest --test-dir build --output-on-failure

./build/workout_cli
./build/workout_cli --help
```

Optional paths:

```bash
./build/workout_cli --db /tmp/workout.db --data-dir ./data
```

Environment variables `WORKOUT_DB` and `WORKOUT_DATA_DIR` are also supported.
The default database is `~/.workout/workout.db`; on startup the application
creates the database or migrates an older schema to the current version, then
loads the seed from the configured data directory.

## Menus

### Main menu

1. Profiles
2. Exercise catalog
3. Generate a plan
4. My plans
0. Exit

### Profiles

Create, select, edit, and delete profiles. Editing covers every profile field:
name, age, gender, height, weight, body fat, training age, level, goal,
training frequency, available equipment, health constraints, and the session
limit.

Profile creation uses sensible defaults when the user presses Enter: age 30,
male, 175 cm, 75 kg, novice, hypertrophy, three days per week, and all
equipment. Blank body-fat input means unknown. Blank session-limit input means
no limit.

One-rep maxes are managed from the profiles menu: list current values, set a
value by exercise number or by searching the catalog by name, and remove a
value. Before entering a new value the UI shows the current 1-RM, or that it
is not set. Replacing an existing value reports that it was updated; removing
an unset value reports that no 1-RM is set for that exercise. Duration-based
exercises do not support 1-RM values: attempting to set one reports that 1-RM
is not used for duration exercises, and service-level attempts fail with
`UNSUPPORTED_MEASUREMENT`.

### Exercise catalog

Browse all exercises, search by name, or open an exercise card by number.
Search matches canonical English names, localized Russian names, and common
Russian aliases. The card shows the localized exercise name, description,
muscles, equipment, difficulty, measurement mode (repetitions or duration),
instructions, and video URL. When a profile is selected and the exercise is
reps-based, the card also shows that profile's 1-RM for the exercise, or
`не задан` if no value is stored.

### Plan generation

The UI asks for an optional specialization focus before generation:

```text
Специализация (0 — без, 1 — грудь, 2 — спина, 3 — ноги, 4 — плечи, 5 — руки, 6 — пресс)
```

The selected focus is passed to `WorkoutService::generatePlan`. The UI then
shows the focus label, the generated days and exercises with localized
exercise and day names, and warns when any day is empty. The user can save the
plan with a name and optionally make it active. Saved plan views keep using
the localized names while the database retains the canonical English names.

For reps-based exercises with a stored 1RM, the generated preview displays
approximate working weights as `вес ≈ 85 кг`. Duration-based exercises are
shown with a per-set duration such as `3 × 45 с` and have no weight. When any
weight is present, the preview adds
`Вес рассчитан по 1ПМ и является примерным ориентиром. Придерживаться его не обязательно.`
Saved plans with any weight show
`Примечание: вес указан примерно. Придерживаться его не обязательно.`
These labels make clear that calculated weights are approximate and following
them is optional.

Every non-empty day also shows presentation-only recommendations:

```text
Разминка (рекомендация):
  - 5–10 минут лёгкого кардио.
  - Динамическая мобилизация: ...
  - 1–2 подхода первого упражнения с лёгкой нагрузкой.

Заминка (рекомендация):
  - 5–10 минут лёгкого кардио.
  - Статическая растяжка: ...
```

The recommendation text is selected from the canonical day name
(`Full Body`, `Upper`, `Lower`, `Push`, `Pull`, `Legs`) and falls back to a
general recommendation for unknown names. These blocks are not stored as plan
exercises and do not change plan JSON, the mapper, or the database. Saved plan
views and plan editing show the same recommendations.

When a non-default focus is chosen, the UI saves a note in the existing plan
`notes` column, for example `Специализация: грудь`. Saved plans can be edited
one exercise at a time from the plans menu.

### My plans

List, view, activate, delete, and edit saved plans.

Plan editing changes one exercise at a time:

1. Select the plan.
2. Select a day by its displayed number.
3. Select an exercise by its displayed number.
4. For a reps-based exercise, press Enter to keep the current sets, reps,
   rest, or weight; for a duration-based exercise, edit the sets, per-set
   duration (1–3600 seconds), or rest instead.
5. For weight, enter `-` to clear it.
6. Confirm the updated exercise parameters.

Duration-based exercises never prompt for reps or weight. Existing weights are
shown with `≈` as approximate guidance; manual changes and clearing remain
allowed.

The UI validates ranges before calling `WorkoutService::updatePlanExercise`
and keeps the existing database layer unchanged.

## Error handling

- Service failures are caught as `ServiceError` and mapped to Russian messages.
- Validation failures from setters and service calls are reported without
  terminating the UI.
- Unexpected exceptions and unknown service errors are reported with a generic
  Russian message; raw English exception text is not shown.
- EOF/closed input raises an internal `InputClosed`; `ConsoleUI::run` exits
  gracefully.

## Testing

`tests/ConsoleUITest.cpp` drives the UI with `std::istringstream` /
`std::ostringstream` against an in-memory database loaded from
`data/schema.sql` and `data/seed.sql`. It covers menu exit, EOF, invalid input,
profile creation and editing, one-rep max management, the exercise catalog,
localized Russian search, plan generation/saving with warmup and cooldown
recommendations, specialization notes, and saved-plan operations. One-rep max
validation, duration-based generation and plan validation, unsupported 1RM on
duration exercises, and edge cases are covered by model and service tests.
Exercise editing is covered by service tests; there is no dedicated UI test for
that flow.

See [plan-generation.md](plan-generation.md) for selection priority, split
rules, and specialization behavior.

Run the complete suite with:

```bash
ctest --test-dir build --output-on-failure
```
