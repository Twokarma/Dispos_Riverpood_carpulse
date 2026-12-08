"""Fechas en UTC sin zona horaria. La base y las comparaciones usan siempre este formato."""

from __future__ import annotations

from datetime import datetime, timezone


# Qué hace: devuelve la hora actual en UTC, sin zona horaria.
# Devuelve: un datetime naive en UTC.
def utc_now() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


# Qué hace: convierte cualquier datetime a UTC sin zona horaria.
# Devuelve: un datetime naive en UTC. Un datetime sin zona se asume ya en UTC.
def to_naive_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value
    return value.astimezone(timezone.utc).replace(tzinfo=None)
