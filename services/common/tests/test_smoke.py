"""Smoke-Tests für civitas_common."""

from __future__ import annotations

from uuid import uuid4

from civitas_common.events import (
    DisasterStarted,
    ThoughtGenerated,
    subject_for,
)


def test_can_import_common() -> None:
    """Common-Package importiert sauber."""
    from civitas_common import events, logging  # noqa: F401

    assert True


def test_thought_generated_subject() -> None:
    evt = ThoughtGenerated(
        resident_id=uuid4(),
        text="Der Wind kommt aus Nordost.",
        stakes_tier="fast",
        model_used="qwen3-4b",
        latency_ms=42,
    )
    assert subject_for(evt) == "civitas.simworld.thought_generated"


def test_disaster_started_subject() -> None:
    evt = DisasterStarted(
        disaster_id=uuid4(),
        kind="drought",
        duration_ticks=30,
        intensity=0.7,
    )
    assert subject_for(evt) == "civitas.godmode.disaster_started"


def test_event_is_frozen() -> None:
    evt = ThoughtGenerated(
        resident_id=uuid4(),
        text="Hmm.",
        stakes_tier="fast",
        model_used="qwen3-4b",
        latency_ms=10,
    )
    import pytest
    from pydantic import ValidationError

    with pytest.raises(ValidationError):
        evt.text = "modified"  # type: ignore[misc]