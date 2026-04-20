"""Smoke-Test — stellt sicher, dass das Paket importierbar ist."""

from __future__ import annotations


def test_can_import_chronicler() -> None:
    import civitas_chronicler  # noqa: F401

    assert True
