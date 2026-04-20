"""Datenmodelle und Lader für Welt-Seed-Dateien.

Seed-Dateien liegen unter data/seeds/<stadtname>/ und beschreiben
die Ausgangssituation der Simulation: Stadt, Bezirke, Orte, Bewohner.
"""

from __future__ import annotations

from pathlib import Path
from typing import Annotated, Literal

import yaml
from pydantic import BaseModel, Field


# ── Persönlichkeit & LLM-Hints ───────────────────────────────────────


class PersonalityProfile(BaseModel):
    traits: list[str]
    communication_style: str
    values: list[str] = Field(default_factory=list)


class LLMHints(BaseModel):
    thought_style: str
    voice_style: str
    portrait_keywords: str


class GoalsProfile(BaseModel):
    primary: str
    secondary: str = ""
    personal: str = ""


# ── Bewohner-Seed ────────────────────────────────────────────────────


class ResidentSeed(BaseModel):
    id: str
    name: str
    display_name: str | None = None
    age: int = Field(..., ge=16, le=100)
    role: str
    institution: str | None = None
    archetype: str
    is_public_figure: bool = False
    source_notice: str | None = None

    personality: PersonalityProfile
    goals: GoalsProfile
    fears: list[str] = Field(default_factory=list)
    biography_public: str

    llm_hints: LLMHints
    home_district: str
    typical_locations: list[str] = Field(default_factory=list)


# ── Orte ─────────────────────────────────────────────────────────────

LocationType = Literal[
    "public", "commercial", "residential", "nature",
    "institution", "harbour", "religious", "cultural",
]


class LocationSeed(BaseModel):
    id: str
    name: str
    district: str
    type: LocationType
    description: str
    is_landmark: bool = False


# ── Bezirke ──────────────────────────────────────────────────────────

TileType = Literal[
    "altstadt", "wohngebiet", "hafen", "industrie",
    "natur", "campus", "gewerbe", "grenz",
]

PopulationDensity = Literal["niedrig", "mittel", "hoch", "sehr_hoch"]


class DistrictSeed(BaseModel):
    id: str
    name: str
    tile_type: TileType
    population_density: PopulationDensity
    character: str
    description: str
    is_danish_influence: bool = False


# ── Stadtmetadaten ───────────────────────────────────────────────────


class CitySeed(BaseModel):
    name: str
    country: str
    state: str
    population: int
    founded: int
    coordinates: Annotated[tuple[float, float], Field(min_length=2, max_length=2)]
    languages: list[str]
    special_features: list[str]
    current_tensions: list[str]
    economy_pillars: list[str]
    start_season: Literal["Frühling", "Sommer", "Herbst", "Winter"]
    start_year: int


# ── Archetypen für generierte Bewohner ───────────────────────────────


class ArchetypeSeed(BaseModel):
    """Vorlage für generierte (nicht-reale) Bewohner."""

    id: str
    name_de: str
    description: str
    typical_age_range: Annotated[tuple[int, int], Field(min_length=2, max_length=2)]
    typical_traits: list[str]
    typical_locations: list[str]
    typical_districts: list[str]
    thought_style_hint: str
    portrait_keywords: str
    flensburg_specific: bool = True


# ── Top-Level-Seed ────────────────────────────────────────────────────


class WorldSeed(BaseModel):
    city: CitySeed
    districts: list[DistrictSeed]
    locations: list[LocationSeed]
    public_figures: list[ResidentSeed]
    archetypes: list[ArchetypeSeed]


# ── Lader ─────────────────────────────────────────────────────────────


def _load_yaml(path: Path) -> object:
    with path.open(encoding="utf-8") as f:
        return yaml.safe_load(f)


def load_flensburg_seed(seeds_root: Path | None = None) -> WorldSeed:
    """Lädt alle Flensburg-Seed-Dateien und gibt ein WorldSeed zurück."""
    if seeds_root is None:
        seeds_root = Path(__file__).resolve().parents[3] / "data" / "seeds" / "flensburg"

    city_data = _load_yaml(seeds_root / "city.yaml")
    assert isinstance(city_data, dict)

    districts_data = _load_yaml(seeds_root / "districts.yaml")
    assert isinstance(districts_data, dict)

    locations_data = _load_yaml(seeds_root / "locations.yaml")
    assert isinstance(locations_data, dict)

    figures_data = _load_yaml(seeds_root / "public_figures.yaml")
    assert isinstance(figures_data, dict)

    archetypes_data = _load_yaml(seeds_root / "archetypes.yaml")
    assert isinstance(archetypes_data, dict)

    return WorldSeed(
        city=CitySeed(**city_data["city"]),
        districts=[DistrictSeed(**d) for d in districts_data["districts"]],
        locations=[LocationSeed(**loc) for loc in locations_data["locations"]],
        public_figures=[ResidentSeed(**r) for r in figures_data["figures"]],
        archetypes=[ArchetypeSeed(**a) for a in archetypes_data["archetypes"]],
    )
