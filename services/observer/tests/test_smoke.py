"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_observer() -> None:
    import civitas_observer  # noqa: F401

    assert True
