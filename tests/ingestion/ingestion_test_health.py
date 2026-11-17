import pytest

from src.ingestion.ingestion_health import parse_export

EXPORT_XML = """<?xml version="1.0" encoding="UTF-8"?>
<HealthData locale="en_US">
 <ExportDate value="2029-01-10 18:00:00 +0500"/>
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="Phone" unit="count"
         creationDate="2029-01-09 10:05:00 +0500" startDate="2029-01-09 10:00:00 +0500"
         endDate="2029-01-09 10:04:00 +0500" value="120"/>
 <Record type="HKQuantityTypeIdentifierBodyMass" sourceName="Scale" unit="kg"
         creationDate="2029-01-09 07:00:10 +0500" startDate="2029-01-09 07:00:00 +0500"
         endDate="2029-01-09 07:00:00 +0500" value="70.4"/>
 <Record type="HKQuantityTypeIdentifierHeartRate" sourceName="Phone" unit="count/min"
         creationDate="2029-01-09 10:05:00 +0500" startDate="2029-01-09 10:00:00 +0500"
         endDate="2029-01-09 10:00:00 +0500" value="80"/>
 <Workout workoutActivityType="HKWorkoutActivityTypeTraditionalStrengthTraining"
          duration="60" durationUnit="min" sourceName="Fitness"
          creationDate="2029-01-08 10:00:00 +0500" startDate="2029-01-08 09:00:00 +0500"
          endDate="2029-01-08 10:00:00 +0500">
  <MetadataEntry key="HKIndoorWorkout" value="1"/>
 </Workout>
</HealthData>
"""


def write(tmp_path, content):
    f = tmp_path / "export.xml"
    f.write_text(content)
    return str(f)


def test_keeps_only_step_and_body_mass_records(tmp_path):
    _, records, _ = parse_export(write(tmp_path, EXPORT_XML))
    assert sorted(records["record_type"]) == [
        "HKQuantityTypeIdentifierBodyMass",
        "HKQuantityTypeIdentifierStepCount",
    ]


def test_reads_export_date_and_values_as_written(tmp_path):
    export_date, records, _ = parse_export(write(tmp_path, EXPORT_XML))
    assert export_date == "2029-01-10 18:00:00 +0500"
    weight = records[records["record_type"] == "HKQuantityTypeIdentifierBodyMass"].iloc[0]
    assert weight["value"] == 70.4
    assert weight["start_date"] == "2029-01-09 07:00:00 +0500"


def test_keeps_workouts(tmp_path):
    _, _, workouts = parse_export(write(tmp_path, EXPORT_XML))
    assert len(workouts) == 1
    assert workouts.iloc[0]["activity_type"] == "HKWorkoutActivityTypeTraditionalStrengthTraining"
    assert workouts.iloc[0]["duration"] == 60


def test_rejects_export_without_export_date(tmp_path):
    content = EXPORT_XML.replace('<ExportDate value="2029-01-10 18:00:00 +0500"/>', "")
    with pytest.raises(ValueError, match="ExportDate not found"):
        parse_export(write(tmp_path, content))


def test_rejects_non_numeric_value(tmp_path):
    content = EXPORT_XML.replace('value="70.4"', 'value="abc"')
    with pytest.raises(ValueError, match="non-numeric"):
        parse_export(write(tmp_path, content))
