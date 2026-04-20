"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_composer() -> None:
    import civitas_composer  # noqa: F401

    assert True
