import sys
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT_ROOT / "src"))

from health_lakehouse.ingestion.reference_loader import load_reference_csv


def find_loinc_csv():
    folder = PROJECT_ROOT / "data" / "raw" / "loinc"
    files = list(folder.rglob("Loinc.csv"))
    if not files:
        raise FileNotFoundError("No Loinc.csv found under data/raw/loinc")
    preferred = [f for f in files if "LoincTable" in f.parts]
    return (preferred or files)[0]


def main():
    csv_path = find_loinc_csv()
    print(f"Using file: {csv_path}")
    result = load_reference_csv(csv_path, dataset_name="loinc", id_column="LOINC_NUM")
    print("LOINC BRONZE LOAD RESULT")
    for key, value in result.items():
        print(f"{key}: {value}")


if __name__ == "__main__":
    main()
