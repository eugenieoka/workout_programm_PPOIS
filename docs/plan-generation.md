# Plan generation

`workout::core::PlanGenerator` builds a deterministic weekly plan from a user
profile and the exercise catalog. The same input always produces the same plan.

```cpp
workout::core::WorkoutPlan plan =
    workout::core::PlanGenerator::generate(user, catalog, focus);
```

`focus` is optional and defaults to `SpecializationFocus::None`.

## Inputs

- **Goal** sets sets, reps and rest.
- **Frequency** sets the day count and the split.
- **Constraints** filter exercises and may cap the session length.
- **Catalog** supplies eligible exercises; the stored
  `selection_priority` is used for ranking.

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
Specialization does not replace the goal-based split and is not stored in
`WorkoutPlan`; it is an input to generation only.
