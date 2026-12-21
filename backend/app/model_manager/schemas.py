from pydantic import BaseModel, ConfigDict, Field


class ModelCatalogEntry(BaseModel):
    model_config = ConfigDict(extra="forbid")

    model_id: str
    name: str
    family: str
    publisher: str
    source: str
    parameter_count: str | None = None
    supported_runtimes: list[str]
    supported_formats: list[str]
    license_status: str = "verify_before_use"
    download_size_bytes: int | None = None
    description: str


class RuntimeProvider(BaseModel):
    provider_id: str
    name: str
    kind: str
    configured: bool
    available: bool
    capabilities: list[str]
    status_message: str


class ModelProfileCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=2, max_length=80)
    model_id: str = Field(min_length=3, max_length=200)
    runtime_provider_id: str = Field(min_length=2, max_length=80)
    revision: str = Field(default="main", min_length=1, max_length=100)
    quantization: str | None = Field(default=None, max_length=40)
    context_length: int | None = Field(default=None, ge=256, le=1_000_000)
    notes: str | None = Field(default=None, max_length=1000)


class ModelProfile(ModelProfileCreate):
    profile_id: str
    created_at: str
    updated_at: str
    status: str = "configured"


class ModelProfileUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str | None = Field(default=None, min_length=2, max_length=80)
    runtime_provider_id: str | None = Field(default=None, min_length=2, max_length=80)
    revision: str | None = Field(default=None, min_length=1, max_length=100)
    quantization: str | None = Field(default=None, max_length=40)
    context_length: int | None = Field(default=None, ge=256, le=1_000_000)
    notes: str | None = Field(default=None, max_length=1000)
