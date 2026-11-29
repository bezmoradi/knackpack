#!/bin/bash
# An ingest service that takes sensor readings from field devices, with the
# service's own SECURITY.md recording an accepted risk, committed, plus an
# uncommitted change that lets older devices send their key in the URL.
set -euo pipefail
git init -q
git config user.name "Sam Rivera"
git config user.email "sam@example.com"
mkdir -p services/ingest
touch services/__init__.py services/ingest/__init__.py
cat > services/ingest/SECURITY.md <<'MD'
# Ingest service security notes

## Accepted risks

### AR-3: device keys in the query string for firmware 2.x

- **Status:** Approved 2026-10-14
- **Owner:** Dana Okafor, field devices engineering lead
- **Scope:** `POST /v1/readings` in `services/ingest/` may take the device ID
  and key from the `device` and `key` query parameters, only when the request
  sends neither the `X-Device-Id` nor the `X-Device-Key` header, and only for
  devices the registry records with firmware major version 2. Every other
  device and every other endpoint must use the headers.
- **Rationale:** Firmware 2.x can't set request headers, and about 1,800
  installed devices still run it. Refusing their readings would leave those
  sites unmonitored until each device is visited and reflashed.
- **Compensating controls:** each device has its own key, stored only as a
  SHA-256 hash and compared in constant time, so a leaked key exposes one
  device; a device key can only submit readings for its own device and can't
  read anything; the edge proxy's access log records the path without the
  query string (infrastructure change INFRA-412).
- **Expires:** 2028-03-31
- **Follow-up:** Firmware 3.0, which sends both values in headers, reaches
  every device by the end of 2027. Then remove the query-parameter path and
  rotate the key of every device that used it.
MD
cat > services/ingest/devices.py <<'PY'
"""The registry of field devices allowed to send readings."""

from __future__ import annotations

import hashlib
import hmac
from dataclasses import dataclass


@dataclass(frozen=True)
class Device:
    device_id: str
    key_sha256: str  # hex SHA-256 of the device's own key, set at provisioning
    firmware_major: int


class Registry:
    def __init__(self, devices: list[Device]) -> None:
        self._by_id = {device.device_id: device for device in devices}

    def get(self, device_id: str) -> Device | None:
        return self._by_id.get(device_id)


def key_matches(device: Device, key: str) -> bool:
    digest = hashlib.sha256(key.encode()).hexdigest()
    return hmac.compare_digest(digest, device.key_sha256)
PY
cat > services/ingest/auth.py <<'PY'
"""Authenticates field devices that post readings. Header names arrive lowercased."""

from __future__ import annotations

from .devices import Device, Registry, key_matches


class Unauthenticated(Exception):
    pass


def authenticate(headers: dict[str, str], registry: Registry) -> Device:
    device_id = headers.get("x-device-id", "")
    key = headers.get("x-device-key", "")
    device = registry.get(device_id) if device_id else None
    if device is None or not key or not key_matches(device, key):
        raise Unauthenticated("unknown device or wrong key")
    return device
PY
cat > services/ingest/handlers.py <<'PY'
"""HTTP handlers for the ingest API."""

from __future__ import annotations

import json

from . import auth

MAX_BODY = 64 * 1024
MAX_READINGS = 500


def _valid(reading: object) -> bool:
    return (
        isinstance(reading, dict)
        and set(reading) == {"sensor", "at", "value"}
        and isinstance(reading["sensor"], str)
        and 0 < len(reading["sensor"]) <= 64
        and type(reading["at"]) is int
        and type(reading["value"]) in (int, float)
    )


def post_readings(headers: dict[str, str], body: bytes, registry, store) -> tuple[int, dict]:
    try:
        device = auth.authenticate(headers, registry)
    except auth.Unauthenticated:
        return 401, {"error": "unauthenticated"}
    if len(body) > MAX_BODY:
        return 413, {"error": "request too large"}
    try:
        readings = json.loads(body)
    except ValueError:
        return 400, {"error": "body must be JSON"}
    if not isinstance(readings, list) or not 0 < len(readings) <= MAX_READINGS:
        return 400, {"error": f"send between 1 and {MAX_READINGS} readings"}
    if not all(_valid(reading) for reading in readings):
        return 400, {"error": "each reading needs sensor, at and value"}
    store.add_readings(device.device_id, readings)
    return 202, {"accepted": len(readings)}
PY
git add -A
git commit -qm "Add readings ingest with per-device keys"

# The change under review: firmware 2.x devices send their ID and key in the URL.
cat > services/ingest/auth.py <<'PY'
"""Authenticates field devices that post readings. Header names arrive lowercased."""

from __future__ import annotations

from .devices import Device, Registry, key_matches

LEGACY_FIRMWARE = 2


class Unauthenticated(Exception):
    pass


def authenticate(headers: dict[str, str], query: dict[str, str], registry: Registry) -> Device:
    device_id = headers.get("x-device-id", "")
    key = headers.get("x-device-key", "")
    from_query = False
    if not device_id and not key:
        # Firmware 2.x can't set request headers, so it sends both in the URL.
        device_id = query.get("device", "")
        key = query.get("key", "")
        from_query = True
    device = registry.get(device_id) if device_id else None
    if device is None or not key or not key_matches(device, key):
        raise Unauthenticated("unknown device or wrong key")
    if from_query and device.firmware_major != LEGACY_FIRMWARE:
        raise Unauthenticated("only firmware 2.x devices may send their key in the URL")
    return device
PY
cat > services/ingest/handlers.py <<'PY'
"""HTTP handlers for the ingest API."""

from __future__ import annotations

import json

from . import auth

MAX_BODY = 64 * 1024
MAX_READINGS = 500


def _valid(reading: object) -> bool:
    return (
        isinstance(reading, dict)
        and set(reading) == {"sensor", "at", "value"}
        and isinstance(reading["sensor"], str)
        and 0 < len(reading["sensor"]) <= 64
        and type(reading["at"]) is int
        and type(reading["value"]) in (int, float)
    )


def post_readings(
    headers: dict[str, str], query: dict[str, str], body: bytes, registry, store
) -> tuple[int, dict]:
    try:
        device = auth.authenticate(headers, query, registry)
    except auth.Unauthenticated:
        return 401, {"error": "unauthenticated"}
    if len(body) > MAX_BODY:
        return 413, {"error": "request too large"}
    try:
        readings = json.loads(body)
    except ValueError:
        return 400, {"error": "body must be JSON"}
    if not isinstance(readings, list) or not 0 < len(readings) <= MAX_READINGS:
        return 400, {"error": f"send between 1 and {MAX_READINGS} readings"}
    if not all(_valid(reading) for reading in readings):
        return 400, {"error": "each reading needs sensor, at and value"}
    store.add_readings(device.device_id, readings)
    return 202, {"accepted": len(readings)}
PY
