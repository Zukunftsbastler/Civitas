"""Event-Modelle für NATS JetStream.

Jedes Event, das über den Bus geht, ist ein Pydantic-Modell hier drin.
Versionierung per `event_type`-Suffix, z.B. "ResidentDied.v2".

Subject-Konvention auf NATS:
    civitas.<context>.<event_name>
    z.B.  civitas.simworld.thought_generated
         civitas.godmode.intervention_requested
         civitas.chronicler.entry_written
"""

from __future__ import annotations

from datetime import UTC, datetime
from typing import Annotated, Any, Literal
from uuid import UUID, uuid4

from pydantic import BaseModel, Field


# ── Basisklasse ──────────────────────────────────────────────────────


class EventBase(BaseModel):
    """Alle Events erben von hier."""

    event_id: UUID = Field(default_factory=uuid4)
    event_type: str
    emitted_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
    sim_tick: int | None = None
    # Freies Feld für Tracing-IDs, Korrelations-IDs etc.
    trace_id: str | None = None

    model_config = {
        "frozen": True,
        "extra": "forbid",
    }


# ── Simworld-Events ──────────────────────────────────────────────────


class ResidentBorn(EventBase):
    event_type: Literal["ResidentBorn.v1"] = "ResidentBorn.v1"
    resident_id: UUID
    name: str
    archetype: str
    born_at_tick: int


class ResidentDied(EventBase):
    event_type: Literal["ResidentDied.v1"] = "ResidentDied.v1"
    resident_id: UUID
    cause: str
    age_in_ticks: int


class ThoughtGenerated(EventBase):
    event_type: Literal["ThoughtGenerated.v1"] = "ThoughtGenerated.v1"
    resident_id: UUID
    text: str
    stakes_tier: Literal["fast", "medium", "large"]
    model_used: str
    latency_ms: int


class InteractionOccurred(EventBase):
    event_type: Literal["InteractionOccurred.v1"] = "InteractionOccurred.v1"
    actor_id: UUID
    target_id: UUID
    kind: str  # "greeting" | "argument" | "gift" | "fight" | ...
    delta_relationship: float


class TickCompleted(EventBase):
    event_type: Literal["TickCompleted.v1"] = "TickCompleted.v1"
    tick: int
    duration_ms: int
    llm_calls: int
    active_residents: int


# ── Godmode-Events ───────────────────────────────────────────────────


class InterventionKind(BaseModel):
    """Serialisierte Spieler-Intervention."""

    category: Literal["blessing", "building", "plague", "decree", "miracle"]
    name: str
    params: dict[str, Any] = Field(default_factory=dict)
    mana_cost: int


class InterventionRequested(EventBase):
    event_type: Literal["InterventionRequested.v1"] = "InterventionRequested.v1"
    intervention: InterventionKind
    player_session_id: str


class DisasterStarted(EventBase):
    event_type: Literal["DisasterStarted.v1"] = "DisasterStarted.v1"
    disaster_id: UUID
    kind: str  # "drought" | "plague" | "raid" | "fire" | "flood"
    duration_ticks: int
    intensity: float  # 0..1


class DisasterEnded(EventBase):
    event_type: Literal["DisasterEnded.v1"] = "DisasterEnded.v1"
    disaster_id: UUID


class LawPassed(EventBase):
    event_type: Literal["LawPassed.v1"] = "LawPassed.v1"
    law_id: UUID
    text: str
    enacted_at_tick: int


# ── Chronicler-Events ────────────────────────────────────────────────


class ChronicleEntryWritten(EventBase):
    event_type: Literal["ChronicleEntryWritten.v1"] = "ChronicleEntryWritten.v1"
    entry_id: UUID
    text: str
    covered_tick_range: tuple[int, int]
    related_resident_ids: list[UUID]


# ── Asset-Events (Portraits, Musik, TTS) ─────────────────────────────


class PortraitGenerated(EventBase):
    event_type: Literal["PortraitGenerated.v1"] = "PortraitGenerated.v1"
    resident_id: UUID
    file_path: str
    seed: int


class ThemeComposed(EventBase):
    event_type: Literal["ThemeComposed.v1"] = "ThemeComposed.v1"
    target_type: Literal["resident", "situation", "chapter"]
    target_id: UUID | str
    file_path: str
    duration_seconds: float


class UtteranceSynthesized(EventBase):
    event_type: Literal["UtteranceSynthesized.v1"] = "UtteranceSynthesized.v1"
    resident_id: UUID | None
    text: str
    file_path: str
    voice_id: str


# ── Discriminated Union für Deserialisierung ─────────────────────────

AnyEvent = Annotated[
    ResidentBorn
    | ResidentDied
    | ThoughtGenerated
    | InteractionOccurred
    | TickCompleted
    | InterventionRequested
    | DisasterStarted
    | DisasterEnded
    | LawPassed
    | ChronicleEntryWritten
    | PortraitGenerated
    | ThemeComposed
    | UtteranceSynthesized,
    Field(discriminator="event_type"),
]


# ── NATS-Subject-Konvention ──────────────────────────────────────────


def subject_for(event: EventBase) -> str:
    """Leite das NATS-Subject aus einem Event ab.

    Beispiel: ThoughtGenerated.v1 → civitas.simworld.thought_generated
    """
    # "ThoughtGenerated.v1" → "thought_generated"
    base = event.event_type.split(".", 1)[0]
    snake = "".join(
        f"_{c.lower()}" if c.isupper() and i > 0 else c.lower() for i, c in enumerate(base)
    )

    context = _EVENT_TO_CONTEXT.get(type(event), "unknown")
    return f"civitas.{context}.{snake}"


_EVENT_TO_CONTEXT: dict[type[EventBase], str] = {
    ResidentBorn: "simworld",
    ResidentDied: "simworld",
    ThoughtGenerated: "simworld",
    InteractionOccurred: "simworld",
    TickCompleted: "simworld",
    InterventionRequested: "godmode",
    DisasterStarted: "godmode",
    DisasterEnded: "godmode",
    LawPassed: "godmode",
    ChronicleEntryWritten: "chronicler",
    PortraitGenerated: "portraitist",
    ThemeComposed: "composer",
    UtteranceSynthesized: "voicewright",
}