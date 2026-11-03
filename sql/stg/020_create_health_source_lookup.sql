-- Which Health sources count, per metric, and from which date.
-- source_type = Health record type (steps, weight) or workout activity type (gym).
-- Every (source_type, source_name) found in RAW must be listed here, used or not:
-- an unknown one rejects the whole export, so a new device or app can never be
-- counted (twice) by accident. To accept it, add a row here.
-- tracked_from: first date that counts. NULL = from the first record.
CREATE TABLE IF NOT EXISTS stg.health_source_lookup (
    source_type  TEXT    NOT NULL,
    source_name  TEXT    NOT NULL,
    metric       TEXT    NOT NULL CHECK (metric IN ('steps', 'weight', 'gym')),
    is_used      BOOLEAN NOT NULL,
    tracked_from DATE,
    PRIMARY KEY (source_type, source_name)
);

-- Upsert: rerunning updates rows edited here; rows removed from this file stay in the table.
INSERT INTO stg.health_source_lookup (source_type, source_name, metric, is_used, tracked_from) VALUES
    -- Steps: iPhone only. HUAWEI overlapped with the iPhone in 2020 (double counting).
    ('HKQuantityTypeIdentifierStepCount', 'Konrev v.4',      'steps',  TRUE,  NULL),
    ('HKQuantityTypeIdentifierStepCount', 'HUAWEI Здоровье', 'steps',  FALSE, NULL),
    -- Weight: the PICOOC scale only, so every value comes from the same device.
    ('HKQuantityTypeIdentifierBodyMass',  'PICOOC',          'weight', TRUE,  NULL),
    ('HKQuantityTypeIdentifierBodyMass',  'Goodvibes',       'weight', FALSE, NULL),
    ('HKQuantityTypeIdentifierBodyMass',  'HUAWEI Здоровье', 'weight', FALSE, NULL),
    ('HKQuantityTypeIdentifierBodyMass',  'Health',          'weight', FALSE, NULL),
    ('HKQuantityTypeIdentifierBodyMass',  'Konrev v.4',      'weight', FALSE, NULL),
    -- Gym: strength training only. Sessions are complete from March 2026.
    ('HKWorkoutActivityTypeTraditionalStrengthTraining', 'Fitness', 'gym', TRUE, '2026-03-01')
ON CONFLICT (source_type, source_name) DO UPDATE SET
    metric       = EXCLUDED.metric,
    is_used      = EXCLUDED.is_used,
    tracked_from = EXCLUDED.tracked_from;
