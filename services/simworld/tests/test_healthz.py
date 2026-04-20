"""Tests für Simworld-Healthz und Ping."""

from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from civitas_simworld.app import app


@pytest.fixture()
def client() -> TestClient:
    return TestClient(app)


def test_healthz(client: TestClient) -> None:
    resp = client.get("/healthz")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok", "service": "simworld"}


def test_ping(client: TestClient) -> None:
    resp = client.get("/ping")
    assert resp.status_code == 200
    assert resp.json() == "pong"
