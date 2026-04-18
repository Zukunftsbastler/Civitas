"""Gemeinsame Basis-Konfiguration für alle Civitas-Services.

Jeder Service erbt von `BaseServiceSettings` und fügt seine eigenen
Felder hinzu. Werte werden aus der `.env`-Datei oder aus echten
Environment-Variablen gelesen.
"""

from __future__ import annotations

from pathlib import Path
from typing import Literal

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


# Root der Repo-Struktur — .env liegt dort.
_PROJECT_ROOT = Path(__file__).resolve().parents[4]


class BaseServiceSettings(BaseSettings):
    """Basisfelder, die jeder Service kennt.

    Services erweitern diese Klasse in ihrer eigenen `config.py`.
    """

    model_config = SettingsConfigDict(
        env_file=_PROJECT_ROOT / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )

    civitas_log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR"] = "INFO"
    civitas_log_format: Literal["console", "json"] = "console"

    # Infrastruktur
    postgres_host: str = "localhost"
    postgres_port: int = 5432
    postgres_user: str = "civitas"
    postgres_password: str = Field(..., min_length=1)
    postgres_db: str = "civitas"

    redis_host: str = "localhost"
    redis_port: int = 6379

    qdrant_host: str = "localhost"
    qdrant_http_port: int = 6333
    qdrant_grpc_port: int = 6334

    nats_url: str = "nats://localhost:4222"

    @property
    def postgres_dsn(self) -> str:
        return (
            f"postgresql+asyncpg://{self.postgres_user}:{self.postgres_password}"
            f"@{self.postgres_host}:{self.postgres_port}/{self.postgres_db}"
        )

    @property
    def qdrant_url(self) -> str:
        return f"http://{self.qdrant_host}:{self.qdrant_http_port}"