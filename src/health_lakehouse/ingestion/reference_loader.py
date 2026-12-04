import json
import uuid
from pathlib import Path

import pandas as pd
from sqlalchemy import text

from health_lakehouse.common.rejected import write_rejected
from health_lakehouse.database.connection import get_engine

INSERT_ROW = text("""
    INSERT INTO bronze.reference_records
        (batch_id, dataset_name, source_record_id, record_json)
    VALUES
        (:batch_id, :dataset_name, :source_record_id, CAST(:record_json AS JSONB))
""")


def load_reference_csv(csv_path, dataset_name, id_column, chunk_size=5000):
    """Load a CSV file into bronze.reference_records, one JSON record per row."""
    csv_path = Path(csv_path)
    engine = get_engine()
    batch_id = str(uuid.uuid4())

    with engine.begin() as conn:
        already = conn.execute(
            text("""
                SELECT COUNT(*) FROM bronze.ingestion_batches
                WHERE source_name = :s AND source_file LIKE :f
                  AND ingestion_status = 'COMPLETED' AND records_loaded > 0
            """),
            {"s": dataset_name, "f": "%" + csv_path.name},
        ).scalar()
        if already:
            return {"status": "SKIPPED", "reason": "this file was already loaded"}

        conn.execute(
            text("""
                INSERT INTO bronze.ingestion_batches
                    (batch_id, source_name, source_type, source_file)
                VALUES (:b, :s, 'CSV', :f)
            """),
            {"b": batch_id, "s": dataset_name, "f": str(csv_path)},
        )

    received = loaded = rejected = 0
    rejected_rows = []
    error_message = None

    try:
        reader = pd.read_csv(
            csv_path,
            dtype=str,
            keep_default_na=False,
            chunksize=chunk_size,
            encoding="utf-8-sig",
        )
        for chunk in reader:
            rows = []
            for record in chunk.to_dict(orient="records"):
                received += 1
                record_id = record.get(id_column)
                if not record_id:
                    rejected += 1
                    rejected_rows.append(
                        {"reason": f"missing value in {id_column}", "record": record}
                    )
                    continue
                rows.append({
                    "batch_id": batch_id,
                    "dataset_name": dataset_name,
                    "source_record_id": record_id,
                    "record_json": json.dumps(record),
                })
            if rows:
                with engine.begin() as conn:
                    conn.execute(INSERT_ROW, rows)
                loaded += len(rows)
            print(f"loaded {loaded} so far", flush=True)
        write_rejected(dataset_name, csv_path.name, rejected_rows)
        status = "COMPLETED"
    except Exception as error:
        status = "FAILED"
        error_message = str(error)

    with engine.begin() as conn:
        conn.execute(
            text("""
                UPDATE bronze.ingestion_batches
                SET ingestion_status = :st, records_received = :r,
                    records_loaded = :l, records_rejected = :j,
                    completed_at = CURRENT_TIMESTAMP, error_message = :e
                WHERE batch_id = :b
            """),
            {"st": status, "r": received, "l": loaded, "j": rejected,
             "e": error_message, "b": batch_id},
        )

    return {
        "batch_id": batch_id,
        "status": status,
        "received": received,
        "loaded": loaded,
        "rejected": rejected,
        "error": error_message,
    }
