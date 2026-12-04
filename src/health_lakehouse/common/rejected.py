import json
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[3]
REJECTED_DIR = PROJECT_ROOT / "data" / "rejected"


def write_rejected(source_name, file_name, items):
    """Save rejected records as JSON lines in data/rejected/<source_name>/."""
    if not items:
        return None
    folder = REJECTED_DIR / source_name
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / f"{file_name}.jsonl"
    with open(target, "w", encoding="utf-8") as f:
        for item in items:
            f.write(json.dumps({"source_file": file_name, **item}, default=str) + "\n")
    return str(target)
