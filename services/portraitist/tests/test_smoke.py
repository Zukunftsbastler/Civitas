"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_portraitist() -> None:
    import civitas_portraitist  # noqa: F401

    assert True
