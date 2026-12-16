# Plan generation

`core::PlanGenerator` builds a deterministic weekly plan from a user profile
and an exercise catalog. Generation is database-free: it consumes the catalog
already loaded by the service layer and does not read files or SQL.

## Inputs and split

The generator uses:

- training goal for sets, reps, and rest;
- training frequency for the day count and split;
- user constraints for compatibility filtering;
- optional `SpecializationFocus` for extra focus volume;
- estimated 1RM values from the user profile for approximate working weights.

The current split is:

| Frequency | Days |
|-----------|------|
| 2 | Full Body A/B |
| 3 | Full Body A/B/C |
| 4 | Upper A, Lower A, Upper B, Lower B |
| 5 | Push, Pull, Legs, Upper, Lower |
| 6 | Push A, Pull A, Legs A, Push B, Pull B, Legs B |

Each day has a target major-muscle-group list. For example, Push targets
Chest, Shoulders, and Arms; Lower targets Legs and Core.

## Exercise eligibility

An exercise is eligible when:

- its ID is positive;
- its kind is Resistance or Olympic;
- it is not a Warmup exercise;
- it satisfies the user's equipment and health constraints.

## Selection priority bridge

Every `ExerciseData` may contain an optional `selectionPriority` in the range
0–100. This is a bridge for a future database column:

- when a stored priority is present, it wins;
- otherwise the generator computes a deterministic fallback.

The fallback is:

```text
priority =
    purpose base
    + 30 if structure is Compound
    + 20 if isPowerliftingLift
    - 5 * difficulty
```

Purpose base values:

| Purpose | Base |
|---------|------|
| Main | 100 |
| Accessory | 60 |
| Corrective | 20 |
| Conditioning | 0 |
| Warmup | -100 |

The computed value is clamped to 0–100. Examples:

- Main + Compound + powerlifting + difficulty 3 → 100
- Accessory + Isolation + difficulty 3 → 45
- Warmup + Compound + difficulty 1 → 0

The JSON representation includes `SelectionPriority` as a number or `null`.
No schema, seed, or repository changes are required for this stage.

## Ordering rules

Candidate exercises are ordered by:

1. effective selection priority, descending;
2. structure, Compound before Isolation;
3. non-preferred unilateral penalty, ascending;
4. purpose rank, Main → Accessory → Corrective → Conditioning → Warmup;
5. difficulty, ascending;
6. exercise ID, then name, for deterministic ties.

## Week and day policies

- Main Compound lifts may repeat across days. This keeps primary movements in
  full-body splits instead of replacing them with bodyweight fallbacks too
  early.
- Other exercises are preferred fresh during normal selection; if the catalog
  has no fresh eligible option, the generator may fall back to a previously
  used exercise.
- Within one day, the same non-`Other` movement pattern is not repeated.
  `MovementPattern::Other` is exempt because it groups unrelated isolation
  exercises.
- A day never exceeds six exercises or the configured session limit.

## Specialization focus

`SpecializationFocus` supports:

```text
None, Chest, Back, Legs, Shoulders, Arms, Core
```

It maps directly to `MajorMuscleGroup`. Focus behavior is intentionally light:

1. On days where the focus group is already in `targetsFor(dayType)`, that
   target is evaluated first.
2. After normal target selection, the generator adds one extra exercise for the
   focus group when the day and session limits allow it.
3. On a focus day, focus-group exercises are sorted before non-focus
   exercises.
4. The extra pick may repeat a movement pattern already present in the day.

If the focus group is not part of a day's target list, that day is unchanged.
Specialization does not replace the goal-based split.

Specialization is not stored structurally in `WorkoutPlan`. The console UI
passes a Russian note such as `Специализация: грудь` through
`WorkoutService::saveGeneratedPlan` to `PlanMapper::fromGeneratedPlan`, which
persists it in the existing `workout_plans.notes` column.

## Working weight from 1RM

When the user profile contains a positive estimated 1RM for a selected
exercise, the generator calculates an approximate working weight for the
prescribed repetition count:

```text
weightKg = round((1RM / (1 + reps / 30)) / 2.5) * 2.5
```

- The result is rounded to the nearest 2.5 kg.
- Exercises without a 1RM value leave `weightKg` unset.
- If rounding produces 0, `weightKg` is left unset.
- Calculated weights are approximate guidelines only. Adherence is optional
  and is not enforced by the generator or service.
- Intensity/RPE fields are not part of this stage.

`PlannedExercise::weightKg` is optional and is persisted through
`PlanMapper` into the existing `plan_exercises.weight_kg` column. In plan JSON,
`WeightKg` is written only when set; an absent field or `null` is read as
unset, keeping older plan JSON compatible. No schema, seed, or repository
changes are required.

## Warmup and cooldown presentation

The generator still selects only main workout exercises. The console UI adds
non-persisted warmup and cooldown recommendation blocks to each non-empty day.
They are derived from the canonical day name (`Full Body`, `Upper`, `Lower`,
`Push`, `Pull`, `Legs`) and contain light cardio, dynamic mobility, light
ramp-up sets, and static stretching recommendations.

These blocks are presentation-only: they do not change `WorkoutPlan`, plan
JSON, `PlanMapper`, or the database. Following them is optional.

## Future database work

The database owner can later add a `selection_priority` column, migration,
repository mapping, and seed values without changing the generator API. Once
the repository fills `ExerciseData::selectionPriority`, stored values replace
the computed fallback automatically.
