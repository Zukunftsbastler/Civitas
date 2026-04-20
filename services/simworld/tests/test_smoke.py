"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_simworld() -> None:
    import civitas_simworld  # noqa: F401

    assert True
