"""
Runner script for all Stack Overflow analysis queries.
Usage:
    python run_queries.py              # Run all queries
    python run_queries.py 1            # Run only Question 1
    python run_queries.py 2 3          # Run Questions 2 and 3
"""
import sys
import os
from google.cloud import bigquery

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))

QUERIES = {
    "1": {
        "file": "question_1_tags.sql",
        "title": "Question 1: Tag Analysis",
    },
    "2": {
        "file": "question_2_YoY_change.sql",
        "title": "Question 2: Python vs dbt YoY Trends",
    },
    "3": {
        "file": "question_3_Qualities_Correlation.sql",
        "title": "Question 3: Post Qualities Correlation",
    },
}


def run_query(client, key):
    config = QUERIES[key]
    file_path = os.path.join(SCRIPT_DIR, config["file"])

    with open(file_path, "r") as f:
        query = f.read()

    print(f"\n{'='*60}")
    print(f"  {config['title']}")
    print(f"  File: {config['file']}")
    print(f"{'='*60}\n")

    job = client.query(query)
    rows = list(job.result())

    if not rows:
        print("No results returned.")
        return

    # Print header from column names
    columns = [field.name for field in job.schema]
    header = " | ".join(f"{col:<20}" for col in columns)
    print(header)
    print("-" * len(header))

    # Print rows with type-aware formatting
    for row in rows:
        values = []
        for col in columns:
            val = row[col]
            if val is None:
                values.append(f"{'N/A':<20}")
            elif isinstance(val, float):
                values.append(f"{val:<20.4f}")
            else:
                values.append(f"{str(val):<20}")
        print(" | ".join(values))

    print(f"\n({len(rows)} rows returned)")


def main():
    client = bigquery.Client()

    # Determine which queries to run
    if len(sys.argv) > 1:
        keys = [k for k in sys.argv[1:] if k in QUERIES]
        if not keys:
            print(f"Invalid question number(s). Valid options: {', '.join(QUERIES.keys())}")
            sys.exit(1)
    else:
        keys = sorted(QUERIES.keys())

    for key in keys:
        run_query(client, key)


if __name__ == "__main__":
    main()
