-- Migration 003: add exercise measurement and duration-based plan entries.
--
-- Applied only when the database is at user_version = 2. Fresh databases get
-- the new columns and constraints from data/schema.sql directly.

ALTER TABLE exercises
    ADD COLUMN measurement INTEGER NOT NULL DEFAULT 0
        CHECK (measurement IN (0, 1));

-- Timed base exercises and all cardio/mobility movements use duration.
UPDATE exercises
SET measurement = 1
WHERE kind IN (2, 3)
   OR id IN (20, 26, 27)
   OR name IN ('Plank', 'Treadmill Run', 'Rowing Machine');

-- Duration-based exercises do not support a one-rep max.
DELETE FROM user_estimated_1rm
WHERE exercise_id IN (
    SELECT id FROM exercises WHERE measurement = 1
);

-- Rebuild plan_exercises so it stores either reps or duration_sec.
CREATE TABLE plan_exercises_new (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    plan_day_id INTEGER NOT NULL,
    exercise_id INTEGER NOT NULL,
    position INTEGER NOT NULL CHECK (position >= 0),
    sets INTEGER NOT NULL CHECK (sets > 0),
    reps INTEGER CHECK (reps IS NULL OR reps > 0),
    duration_sec INTEGER CHECK (duration_sec IS NULL OR duration_sec > 0),
    rest_sec INTEGER NOT NULL DEFAULT 60 CHECK (rest_sec >= 0),
    weight_kg REAL CHECK (weight_kg IS NULL OR weight_kg >= 0.0),
    notes TEXT NOT NULL DEFAULT '',
    CHECK ((reps IS NOT NULL AND duration_sec IS NULL) OR
           (reps IS NULL AND duration_sec IS NOT NULL)),
    CHECK (weight_kg IS NULL OR reps IS NOT NULL),
    UNIQUE (plan_day_id, position),
    FOREIGN KEY (plan_day_id) REFERENCES plan_days(id) ON DELETE CASCADE,
    FOREIGN KEY (exercise_id) REFERENCES exercises(id) ON DELETE RESTRICT
);

INSERT INTO plan_exercises_new (
    id, plan_day_id, exercise_id, position, sets, reps, duration_sec,
    rest_sec, weight_kg, notes
)
SELECT
    pe.id,
    pe.plan_day_id,
    pe.exercise_id,
    pe.position,
    pe.sets,
    CASE WHEN e.measurement = 1 THEN NULL ELSE pe.reps END,
    CASE WHEN e.measurement = 1 THEN e.estimated_set_duration_sec ELSE NULL END,
    pe.rest_sec,
    CASE WHEN e.measurement = 1 THEN NULL ELSE pe.weight_kg END,
    pe.notes
FROM plan_exercises pe
JOIN exercises e ON e.id = pe.exercise_id;

DROP TABLE plan_exercises;
ALTER TABLE plan_exercises_new RENAME TO plan_exercises;

CREATE INDEX idx_plan_exercises_day ON plan_exercises(plan_day_id);
CREATE INDEX idx_plan_exercises_exercise ON plan_exercises(exercise_id);

PRAGMA user_version = 3;
