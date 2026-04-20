"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_voicewright() -> None:
    import civitas_voicewright  # noqa: F401

    assert True
