"""Configuración de la aplicación desde variables de entorno."""
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Base de datos
    database_url: str = "postgresql+asyncpg://recomendador:recomendador_dev@localhost:5432/recomendador_pelis"
    database_url_sync: str | None = None  # Para scripts ETL/migraciones síncronos

    # APIs externas
    tmdb_api_key: str = ""
    openai_api_key: str = ""

    @property
    def database_url_sync_resolved(self) -> str:
        """URL síncrona: explícita o derivada de database_url (cambiar driver)."""
        if self.database_url_sync:
            return self.database_url_sync
        return self.database_url.replace("postgresql+asyncpg://", "postgresql://", 1)


settings = Settings()
