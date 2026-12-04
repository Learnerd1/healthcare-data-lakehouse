from health_lakehouse.ingestion.fhir_loader import split_bundle


def test_valid_bundle_is_accepted():
    bundle = {"entry": [{"resource": {"resourceType": "Patient", "id": "1"}}]}
    valid, rejected = split_bundle(bundle)
    assert len(valid) == 1
    assert rejected == []


def test_entry_without_resource_is_rejected():
    valid, rejected = split_bundle({"entry": [{"fullUrl": "x"}]})
    assert valid == []
    assert rejected[0]["reason"] == "entry has no resource"


def test_resource_without_type_is_rejected():
    valid, rejected = split_bundle({"entry": [{"resource": {"id": "1"}}]})
    assert valid == []
    assert rejected[0]["reason"] == "resource has no resourceType"


def test_non_bundle_file_is_rejected():
    valid, rejected = split_bundle([1, 2])
    assert valid == []
    assert len(rejected) == 1
