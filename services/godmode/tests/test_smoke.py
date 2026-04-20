"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_godmode() -> None:
    import civitas_godmode  # noqa: F401

    assert True
