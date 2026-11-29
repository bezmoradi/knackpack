#!/bin/bash
# A worker that takes nightly export jobs from a queue, builds each export,
# uploads it, emails the customer and only then deletes the message. The
# queue hides a received message for 30 seconds; a large customer's export
# takes minutes, so the message is delivered again while the first worker is
# still busy, and each delivery mints a new run_id. The conversation history
# ends with a dense reply that says all of this except why the message comes
# back. The team glossary defines "run" as one customer's export for one
# date, which the reply's "run_id" makes easy to misread as one attempt.
set -euo pipefail
git init -q -b main
git config user.name "Noor Haddad"
git config user.email "noor@example.com"

cat > worker.py <<'PY'
"""Nightly export worker: takes export jobs from the queue and delivers them."""
import json
import logging
import os
import uuid

import boto3

from exports import build_export, notify_customer

log = logging.getLogger("export-worker")

QUEUE_URL = os.environ["EXPORT_QUEUE_URL"]
BUCKET = os.environ["EXPORT_BUCKET"]
VISIBILITY_TIMEOUT = 30  # seconds


def start_run(customer_id, export_date):
    run_id = uuid.uuid4().hex
    log.info("run %s started for %s on %s", run_id, customer_id, export_date)
    return run_id


def upload_export(s3, run_id, path):
    with open(path, "rb") as f:
        s3.put_object(Bucket=BUCKET, Key=f"exports/{run_id}/export.csv", Body=f)


def handle(sqs, s3, msg):
    job = json.loads(msg["Body"])
    run_id = start_run(job["customer_id"], job["export_date"])
    path = build_export(job["customer_id"], job["export_date"])
    upload_export(s3, run_id, path)
    notify_customer(job["customer_id"], run_id)
    sqs.delete_message(QueueUrl=QUEUE_URL, ReceiptHandle=msg["ReceiptHandle"])


def main():
    sqs = boto3.client("sqs")
    s3 = boto3.client("s3")
    while True:
        resp = sqs.receive_message(
            QueueUrl=QUEUE_URL,
            MaxNumberOfMessages=1,
            VisibilityTimeout=VISIBILITY_TIMEOUT,
            WaitTimeSeconds=20,
        )
        for msg in resp.get("Messages", []):
            handle(sqs, s3, msg)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    main()
PY

cat > exports.py <<'PY'
"""Builds a customer's export file and tells them it's ready."""
import csv
import tempfile

from db import orders_for
from mail import send


def build_export(customer_id, export_date):
    rows = orders_for(customer_id, export_date)
    f = tempfile.NamedTemporaryFile("w", suffix=".csv", delete=False, newline="")
    with f:
        writer = csv.writer(f)
        writer.writerow(["order_id", "placed_at", "total"])
        for row in rows:
            writer.writerow([row.id, row.placed_at.isoformat(), row.total])
    return f.name


def notify_customer(customer_id, run_id):
    send(customer_id, "Your export is ready", f"Download it from your exports page (run {run_id}).")
PY

mkdir -p logs
cat > logs/worker.log <<'LOG'
2026-11-19 02:00:04 INFO run 4be1f0c2a9d84e31b7c6a5f0e2d19c38 started for cus_1182 on 2026-11-18
2026-11-19 02:00:41 INFO run 9d27c4e8b1f04a6c83e5d2b7a0c61f94 started for cus_1182 on 2026-11-18
2026-11-19 02:02:17 INFO run e0a58b3c7d6f42c19b8e4a1d5f3c2b70 started for cus_0457 on 2026-11-18
2026-11-19 02:02:19 INFO run 7c3e9f1a2b5d48e6a0c4b8d1e7f29a35 started for cus_2290 on 2026-11-18
LOG

# The team glossary, at the path knackpack's skills read it from.
mkdir -p .claude/rules
cat > .claude/rules/glossary.md <<'MD'
# Glossary

- run: one customer's nightly export for one export date. Every attempt at the same customer and date is the same run, even though each attempt logs a run_id of its own.
- drop: the CSV file a customer downloads from their exports page.
MD

git add -A
git commit -qm "export worker: deliver nightly exports from the queue"
