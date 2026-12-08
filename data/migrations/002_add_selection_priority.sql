-- Migration 002: add selection_priority to the exercise catalog.
--
-- Applied only when the database is at user_version = 1. Fresh databases get
-- the column from data/schema.sql directly.

ALTER TABLE exercises
    ADD COLUMN selection_priority INTEGER NOT NULL DEFAULT 50
        CHECK (selection_priority BETWEEN 0 AND 100);

-- Values for the base catalog (specification, section 6.4). Accessory,
-- corrective and conditioning exercises that are not listed explicitly keep
-- the lowest priority. Rows outside 1..27 (user-defined exercises) are not
-- touched and keep the default of 50.
UPDATE exercises
SET selection_priority = CASE id
    WHEN 1  THEN 100  -- Barbell Back Squat
    WHEN 2  THEN 100  -- Overhead Press
    WHEN 3  THEN 100  -- Bench Press
    WHEN 4  THEN 90   -- Pull-up
    WHEN 5  THEN 100  -- Deadlift
    WHEN 6  THEN 90   -- Romanian Deadlift
    WHEN 7  THEN 90   -- Front Squat
    WHEN 8  THEN 20   -- Bulgarian Split Squat
    WHEN 9  THEN 20   -- Walking Lunge
    WHEN 10 THEN 80   -- Leg Press
    WHEN 11 THEN 60   -- Leg Curl
    WHEN 12 THEN 60   -- Leg Extension
    WHEN 13 THEN 60   -- Standing Calf Raise
    WHEN 14 THEN 90   -- Barbell Row
    WHEN 15 THEN 20   -- Dumbbell Row
    WHEN 16 THEN 80   -- Lat Pulldown
    WHEN 17 THEN 80   -- Seated Cable Row
    WHEN 18 THEN 80   -- Dips
    WHEN 19 THEN 40   -- Push-up
    WHEN 20 THEN 40   -- Plank
    WHEN 21 THEN 20   -- Hanging Leg Raise
    WHEN 22 THEN 40   -- Face Pull
    WHEN 23 THEN 40   -- Lateral Raise
    WHEN 24 THEN 20   -- Dumbbell Bicep Curl
    WHEN 25 THEN 20   -- Triceps Pushdown
    WHEN 26 THEN 20   -- Treadmill Run
    WHEN 27 THEN 20   -- Rowing Machine
END
WHERE id BETWEEN 1 AND 27;

PRAGMA user_version = 2;
