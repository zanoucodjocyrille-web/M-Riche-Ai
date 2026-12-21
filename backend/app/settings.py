from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "M'RICHE AI"
    app_env: str = "development"
    api_v1_prefix: str = "/api/v1"
    host: str = "127.0.0.1"
    port: int = Field(default=8000, ge=1, le=65535)
    log_level: str = "INFO"
    model_gateway_url: str | None = None
    model_gateway_timeout_seconds: int = Field(default=60, ge=1, le=600)
    model_manager_db_path: str = "./data/model_manager.sqlite3"
    model_manager_admin_token: str | None = None
    model_manager_storage_dir: str = "./model-storage"
    model_manager_min_free_bytes: int = Field(default=2_000_000_000, ge=0)
    model_manager_dependency_timeout_seconds: int = Field(default=1800, ge=60, le=7200)
    huggingface_token: str | None = Field(default=None, validation_alias="HF_TOKEN")
    cors_allowed_origins: list[str] = Field(default_factory=list)

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
