# Plan generation

`workout::core::PlanGenerator` builds a deterministic weekly plan from a user
profile and the exercise catalog. The same input always produces the same plan.

```cpp
workout::core::WorkoutPlan plan =
    workout::core::PlanGenerator::generate(user, catalog, focus);
```

`focus` is optional and defaults to `SpecializationFocus::None`.

## Inputs

- **Goal** sets sets, reps or duration, and rest.
- **Frequency** sets the day count and the split.
- **Constraints** filter exercises and may cap the session length.
- **Catalog** supplies eligible exercises; the stored
  `selection_priority` is used for ranking.
- **Estimated 1RM** values from the user profile provide approximate working
  weights for reps-based exercises when available. Duration-based exercises
  never receive weight or 1RM values.

The current split is:

| Frequency | Days |
|---|---|
| 2 | Full Body A/B |
| 3 | Full Body A/B/C |
| 4 | Upper A, Lower A, Upper B, Lower B |
| 5 | Push, Pull, Legs, Upper, Lower |
| 6 | Push A, Pull A, Legs A, Push B, Pull B, Legs B |

Each day has a list of target major muscle groups. Push targets Chest,
Shoulders and Arms; Pull targets Back and Arms; Lower targets Legs and Core.

## Eligibility

An exercise is eligible when:

- its id is positive;
- its kind is `Resistance` or `Olympic`;
- its purpose is not `Warmup`;
- it is compatible with the user constraints.

If no exercise is eligible, `generate` returns an empty plan.

## Exercise measurement and durations

A catalog exercise is either reps-based (`ExerciseMeasurement::Reps`) or
duration-based (`ExerciseMeasurement::Duration`):

- **Reps** exercises prescribe 1–100 repetitions per set and accept an optional
  finite non-negative working weight. Loadable bodyweight exercises such as
  pull-ups, chin-ups, and dips remain reps-based with optional weight/1RM.
- **Duration** exercises prescribe only `durationSec` in the range 1–3600 per
  set; reps, weight, and 1RM are not allowed. Plank, treadmill run, rowing
  machine, stationary bike, mobility drills, and similar timed movements use
  duration.

For duration-based exercises the generator writes
`exercise.getEstimatedSetDurationSec()` as the per-set duration and sets reps
to 0 and weight to unset. Kind filtering is unchanged: plan generation still
considers only `Resistance` and `Olympic` exercises and excludes `Warmup`, so
duration-based resistance exercises such as Plank and Side Plank participate,
while cardio and mobility exercises are not selected by the generator.

Plan JSON writes `Measurement` together with `Reps` or `DurationSec`.
`Measurement` is optional when reading: a plan without `Measurement` is
inferred as `Reps`, or as `Duration` when `DurationSec` is present. Conflicting
or incomplete fields are rejected: `Reps` together with `DurationSec`, an
explicit `Duration` exercise without `DurationSec`, or weight on a duration
exercise all fail validation.

`WorkoutService::updatePlanExercise` accepts nullable `reps` and `durationSec`
and validates them against the catalog exercise's measurement. Attempting to
set a 1RM on a duration exercise fails with `ServiceError` code
`UNSUPPORTED_MEASUREMENT`.

## Exercise ranking

Eligible exercises are sorted once, then reused for every day. The comparison
order is:

1. compound before isolation;
2. the user's unilateral preference (`unilateralPenalty`);
3. role: `Main` → `Accessory` → `Corrective` → `Conditioning`;
4. higher `selection_priority`;
5. lower difficulty;
6. lower id;
7. name (deterministic tie-break).

## Day composition

1. For each target group in order, pick the best remaining exercise for that
   group, unless the day or session limit is reached.
2. Fill the remaining slots with any exercise for the day's target groups.
3. A day never exceeds six exercises or the configured session limit.
   `maxSessionMinutes` defaults to 90.
4. An exercise is normally used at most once per week. A `Main` compound lift
   may repeat across days so full-body and upper/lower splits keep their
   primary movements.
5. A day does not repeat a movement pattern, except for `Other` and except for
   the specialization pick. This keeps the day varied.
6. Generated days use zero-based `dayIndex` values that match the database
   and service contracts.

## Specialization focus

`SpecializationFocus` supports:

```text
None, Chest, Back, Legs, Shoulders, Arms, Core
```

It maps directly to `MajorMuscleGroup`. Focus behaviour is deliberately light:

1. On days where the focus group is already in the day's targets, that group
   is evaluated first.
2. After normal selection, the generator adds one extra exercise for the focus
   group when the day and session limits allow it.
3. On a focus day, focus-group exercises are sorted before other exercises.
4. The extra pick may repeat a movement pattern already present in the day.

If the focus group is not part of a day's targets, that day is unchanged.
Specialization does not replace the goal-based split and is not stored
structurally in `WorkoutPlan`; it is an input to generation only.

The console UI passes a Russian note such as `Специализация: грудь` through
`WorkoutService::saveGeneratedPlan` to `PlanMapper::fromGeneratedPlan`, which
persists it in the existing `workout_plans.notes` column.

## Working weight from 1RM

When the user profile contains a positive estimated 1RM for a selected
reps-based exercise, the generator calculates an approximate working weight for
the prescribed repetition count:

```text
weightKg = round((1RM / (1 + reps / 30)) / 2.5) * 2.5
```

- The result is rounded to the nearest 2.5 kg.
- Exercises without a 1RM value leave `weightKg` unset.
- Duration-based exercises never receive a weight and cannot have a 1RM.
- If rounding produces 0, `weightKg` is left unset.
- Calculated weights are approximate guidelines only. Adherence is optional
  and is not enforced by the generator or service.
- Intensity/RPE fields are not part of this stage.

`PlannedExercise::weightKg` is optional and is persisted through
`PlanMapper` into `plan_exercises.weight_kg`. Duration-based plan entries use
`plan_exercises.duration_sec` instead of `reps`; see [db.md](db.md) for the
version 3 schema and migration.

## Warmup and cooldown presentation

The generator still selects only main workout exercises. The console UI adds
non-persisted warmup and cooldown recommendation blocks to each non-empty day.
They are derived from the canonical day name (`Full Body`, `Upper`, `Lower`,
`Push`, `Pull`, `Legs`) and contain light cardio, dynamic mobility, light
ramp-up sets, and static stretching recommendations.

These blocks are presentation-only: they do not change `WorkoutPlan`, plan
JSON, `PlanMapper`, or the database. Following them is optional.
